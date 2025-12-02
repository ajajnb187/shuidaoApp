package org.example.ai.controller;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.example.ai.dto.ApiResponse;
import org.example.ai.entity.DocumentMetadata;
import org.example.ai.mapper.DocumentMetadataMapper;
import org.example.ai.service.MinioService;
import org.example.ai.service.rag.DocumentManagerService;
import org.example.ai.service.rag.ManualRAGService;
import org.example.ai.service.rag.VectorStoreService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;

import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;

/**
 * 文档管理控制器
 * 提供知识库文档的上传、管理和搜索功能
 * 文档存储在MinIO，可选择性导入到向量数据库
 */
@Tag(name = "文档管理", description = "RAG知识库文档的上传、导入、删除和查询接口")
@RestController
@RequestMapping("/api/documents")
@Slf4j
public class DocumentController {

    @Autowired
    private DocumentManagerService documentManagerService;
    
    @Autowired
    private VectorStoreService vectorStoreService;
    
    @Autowired
    private ManualRAGService manualRAGService;
    
    @Autowired
    private MinioService minioService;
    
    @Autowired
    private DocumentMetadataMapper documentMetadataMapper;

    /**
     * 上传文档到MinIO（不立即导入向量库）
     */
    @Operation(summary = "上传文档",
               description = "上传文档到MinIO存储，支持txt、md、doc、docx格式，上传后可选择导入到向量库，需要认证")
    @PostMapping("/upload")
    public ResponseEntity<ApiResponse<Map<String, Object>>> uploadDocument(
            @Parameter(description = "文档文件", required = true) @RequestParam("file") MultipartFile file,
            @Parameter(description = "文档分类", example = "通用知识") @RequestParam(value = "category", defaultValue = "通用知识") String category,
            @Parameter(description = "文档主题", example = "农业") @RequestParam(value = "subject", defaultValue = "农业") String subject,
            @Parameter(description = "文档标签，多个标签用逗号分隔", example = "水稻,病虫害") @RequestParam(value = "tags", required = false) String tags) {
        
        log.info("收到文档上传请求：文件={}, 类别={}, 主题={}", file.getOriginalFilename(), category, subject);
        
        try {
            if (file.isEmpty()) {
                return ResponseEntity.badRequest()
                    .body(ApiResponse.error("文件不能为空"));
            }
            
            if (!isValidFileType(file.getOriginalFilename())) {
                return ResponseEntity.badRequest()
                    .body(ApiResponse.error("不支持的文件类型，仅支持：.txt, .md, .doc, .docx, .pdf"));
            }
            
            String originalFilename = file.getOriginalFilename();
            
            // 1. 上传到MinIO
            String objectName = minioService.uploadFile(file, originalFilename);
            log.info("✅ 文件已上传到MinIO：{}", objectName);
            
            // 2. 保存文档元数据到数据库
            DocumentMetadata metadata = new DocumentMetadata();
            metadata.setDocumentName(originalFilename);
            metadata.setObjectName(objectName);
            metadata.setCategory(category);
            metadata.setSubject(subject);
            metadata.setTags(tags);
            metadata.setFileSize(file.getSize());
            metadata.setContentType(file.getContentType());
            metadata.setImportedToVector(false);
            
            try {
                Long userId = StpUtil.getLoginIdAsLong();
                metadata.setUploadUserId(userId);
            } catch (Exception e) {
                log.warn("未登录用户上传文档");
            }
            
            documentMetadataMapper.insert(metadata);
            log.info("✅ 文档元数据已保存，ID={}", metadata.getId());
            
            Map<String, Object> result = new HashMap<>();
            result.put("id", metadata.getId());
            result.put("filename", originalFilename);
            result.put("category", category);
            result.put("subject", subject);
            result.put("fileSize", file.getSize());
            result.put("importedToVector", false);
            
            return ResponseEntity.ok(ApiResponse.success("文档上传成功，可在列表中选择导入向量库", result));
            
        } catch (Exception e) {
            log.error("❌ 文档上传失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("文档上传失败：" + e.getMessage()));
        }
    }

    /**
     * 将MinIO中的文档导入到向量库
     */
    @Operation(summary = "导入文档到向量库",
               description = "将已上传到MinIO的文档导入到向量数据库，用于RAG知识检索，需要认证")
    @PostMapping("/{documentId}/import-to-vector")
    public ResponseEntity<ApiResponse<Map<String, Object>>> importToVector(
            @Parameter(description = "文档ID", example = "1") @PathVariable Long documentId) {
        log.info("收到导入向量库请求：documentId={}", documentId);
        
        try {
            // 1. 查询文档元数据
            DocumentMetadata metadata = documentMetadataMapper.selectById(documentId);
            if (metadata == null) {
                return ResponseEntity.badRequest()
                    .body(ApiResponse.error("文档不存在"));
            }
            
            if (Boolean.TRUE.equals(metadata.getImportedToVector())) {
                return ResponseEntity.badRequest()
                    .body(ApiResponse.error("文档已导入向量库"));
            }
            
            // 2. 从MinIO获取文件
            byte[] fileBytes = minioService.getFileBytes(metadata.getObjectName());
            
            // 3. 创建Resource并导入向量库
            ByteArrayResource resource = new ByteArrayResource(fileBytes) {
                @Override
                public String getFilename() {
                    return metadata.getDocumentName();
                }
            };
            
            List<String> tagList = null;
            if (metadata.getTags() != null && !metadata.getTags().trim().isEmpty()) {
                tagList = Arrays.asList(metadata.getTags().split(","));
            }
            
            int chunks = documentManagerService.addAgriculturalDocument(
                resource, 
                metadata.getCategory(), 
                metadata.getSubject(), 
                tagList
            );
            
            // 4. 更新元数据状态
            metadata.setImportedToVector(true);
            metadata.setVectorImportTime(LocalDateTime.now());
            metadata.setVectorCount(chunks);
            metadata.setUpdateTime(LocalDateTime.now());
            documentMetadataMapper.updateById(metadata);
            
            log.info("✅ 文档已导入向量库：documentId={}, chunks={}", documentId, chunks);
            
            Map<String, Object> result = new HashMap<>();
            result.put("documentId", documentId);
            result.put("filename", metadata.getDocumentName());
            result.put("vectorCount", chunks);
            result.put("importTime", metadata.getVectorImportTime());
            
            return ResponseEntity.ok(ApiResponse.success("文档已成功导入向量库", result));
            
        } catch (Exception e) {
            log.error("❌ 导入向量库失败：documentId={}", documentId, e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("导入向量库失败：" + e.getMessage()));
        }
    }

    /**
     * 从向量库移除文档
     */
    @Operation(summary = "从向量库移除文档",
               description = "将文档从向量数据库中移除，但保留MinIO中的原文件，需要认证")
    @PostMapping("/{documentId}/remove-from-vector")
    public ResponseEntity<ApiResponse<String>> removeFromVector(
            @Parameter(description = "文档ID", example = "1") @PathVariable Long documentId) {
        log.info("收到从向量库移除请求：documentId={}", documentId);
        
        try {
            DocumentMetadata metadata = documentMetadataMapper.selectById(documentId);
            if (metadata == null) {
                return ResponseEntity.badRequest()
                    .body(ApiResponse.error("文档不存在"));
            }
            
            if (Boolean.FALSE.equals(metadata.getImportedToVector())) {
                return ResponseEntity.badRequest()
                    .body(ApiResponse.error("文档未导入向量库"));
            }
            
            // 1. 先通过source元数据搜索获取文档ID列表
            List<String> documentIds = vectorStoreService.getDocumentIdsBySource(metadata.getDocumentName());
            
            if (!documentIds.isEmpty()) {
                // 2. 按ID批量删除
                vectorStoreService.deleteByIds(documentIds);
                log.info("✅ 从向量库删除了 {} 个文档片段", documentIds.size());
            } else {
                log.warn("未找到匹配的向量文档：{}", metadata.getDocumentName());
            }
            
            // 3. 更新元数据状态
            metadata.setImportedToVector(false);
            metadata.setVectorImportTime(null);
            metadata.setVectorCount(null);
            metadata.setUpdateTime(LocalDateTime.now());
            documentMetadataMapper.updateById(metadata);
            
            log.info("✅ 文档已从向量库移除：documentId={}", documentId);
            
            return ResponseEntity.ok(ApiResponse.success("文档已从向量库移除", metadata.getDocumentName()));
            
        } catch (Exception e) {
            log.error("❌ 从向量库移除失败：documentId={}", documentId, e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("从向量库移除失败：" + e.getMessage()));
        }
    }

    /**
     * 获取文档列表
     */
    @Operation(summary = "获取文档列表",
               description = "获取所有已上传文档的列表，包括文档名称、大小、分类、是否已导入向量库等信息，需要认证")
    @GetMapping("/list")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> getDocumentList() {
        try {
            List<DocumentMetadata> metadataList = documentMetadataMapper.selectList(
                new LambdaQueryWrapper<DocumentMetadata>()
                    .orderByDesc(DocumentMetadata::getCreateTime)
            );
            
            List<Map<String, Object>> documents = new ArrayList<>();
            for (DocumentMetadata metadata : metadataList) {
                Map<String, Object> doc = new HashMap<>();
                doc.put("id", metadata.getId());
                doc.put("name", metadata.getDocumentName());
                doc.put("category", metadata.getCategory());
                doc.put("subject", metadata.getSubject());
                doc.put("tags", metadata.getTags());
                doc.put("size", metadata.getFileSize());
                doc.put("uploadTime", metadata.getCreateTime());
                doc.put("importedToVector", metadata.getImportedToVector());
                doc.put("vectorCount", metadata.getVectorCount());
                doc.put("vectorImportTime", metadata.getVectorImportTime());
                documents.add(doc);
            }
            
            log.info("获取到 {} 个文档", documents.size());
            return ResponseEntity.ok(ApiResponse.success("文档列表获取成功", documents));
            
        } catch (Exception e) {
            log.error("获取文档列表失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("获取文档列表失败：" + e.getMessage()));
        }
    }

    /**
     * 获取统计信息
     */
    @Operation(summary = "获取文档统计",
               description = "获取知识库统计信息，包括总文档数、已导入向量库文档数、总存储大小等，需要认证")
    @GetMapping("/stats")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getStats() {
        try {
            // 总文档数
            long totalDocs = documentMetadataMapper.selectCount(null);
            
            // 已导入向量库的文档数
            long importedDocs = documentMetadataMapper.selectCount(
                new LambdaQueryWrapper<DocumentMetadata>()
                    .eq(DocumentMetadata::getImportedToVector, true)
            );
            
            // 总存储大小（所有文档的文件大小之和）
            List<DocumentMetadata> allDocs = documentMetadataMapper.selectList(null);
            long totalSize = allDocs.stream()
                .mapToLong(m -> m.getFileSize() != null ? m.getFileSize() : 0L)
                .sum();
            
            Map<String, Object> stats = new HashMap<>();
            stats.put("totalDocuments", totalDocs);
            stats.put("importedDocuments", importedDocs);
            stats.put("totalSize", totalSize);
            stats.put("status", "运行中");
            
            return ResponseEntity.ok(ApiResponse.success("统计信息获取成功", stats));
            
        } catch (Exception e) {
            log.error("获取统计信息失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("获取统计信息失败：" + e.getMessage()));
        }
    }

    /**
     * 删除文档（同时删除MinIO文件和向量库数据）
     */
    @Operation(summary = "删除文档",
               description = "彻底删除文档，包括MinIO存储文件、向量库数据和元数据记录，需要认证")
    @DeleteMapping("/{documentId}")
    public ResponseEntity<ApiResponse<String>> deleteDocument(
            @Parameter(description = "文档ID", example = "1") @PathVariable Long documentId) {
        log.info("收到删除文档请求：documentId={}", documentId);
        
        try {
            DocumentMetadata metadata = documentMetadataMapper.selectById(documentId);
            if (metadata == null) {
                return ResponseEntity.badRequest()
                    .body(ApiResponse.error("文档不存在"));
            }
            
            // 1. 如果已导入向量库，先从向量库删除
            if (Boolean.TRUE.equals(metadata.getImportedToVector())) {
                try {
                    // 先搜索获取文档ID列表，再按ID删除
                    List<String> documentIds = vectorStoreService.getDocumentIdsBySource(metadata.getDocumentName());
                    if (!documentIds.isEmpty()) {
                        vectorStoreService.deleteByIds(documentIds);
                        log.info("✅ 已从向量库删除 {} 个文档片段", documentIds.size());
                    }
                } catch (Exception e) {
                    log.warn("从向量库删除失败，继续删除MinIO文件", e);
                }
            }
            
            // 2. 从MinIO删除文件
            try {
                minioService.deleteFile(metadata.getObjectName());
                log.info("✅ 已从MinIO删除文件：{}", metadata.getObjectName());
            } catch (Exception e) {
                log.warn("从MinIO删除失败，继续删除元数据", e);
            }
            
            // 3. 删除元数据
            documentMetadataMapper.deleteById(documentId);
            log.info("✅ 文档删除完成：{}", metadata.getDocumentName());
            
            return ResponseEntity.ok(ApiResponse.success("文档删除成功", metadata.getDocumentName()));
            
        } catch (Exception e) {
            log.error("❌ 删除文档失败：documentId={}", documentId, e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("删除文档失败：" + e.getMessage()));
        }
    }

    /**
     * 清空向量库（危险操作！）
     */
    @Operation(summary = "清空向量库",
               description = "⚠️ 危险操作：清空所有向量数据，但保留数据库中的文档元数据记录，需要认证")
    @DeleteMapping("/clear-vector-store")
    public ResponseEntity<ApiResponse<Map<String, Object>>> clearVectorStore() {
        log.warn("⚠️ 收到清空向量库请求");
        
        try {
            int deletedCount = vectorStoreService.deleteAll();
            
            // 更新所有文档的向量导入状态
            List<DocumentMetadata> allDocs = documentMetadataMapper.selectList(null);
            for (DocumentMetadata doc : allDocs) {
                if (Boolean.TRUE.equals(doc.getImportedToVector())) {
                    doc.setImportedToVector(false);
                    doc.setVectorImportTime(null);
                    doc.setVectorCount(null);
                    doc.setUpdateTime(LocalDateTime.now());
                    documentMetadataMapper.updateById(doc);
                }
            }
            
            Map<String, Object> result = new HashMap<>();
            result.put("deletedVectorCount", deletedCount);
            result.put("updatedMetadataCount", allDocs.size());
            result.put("message", "向量库已清空，文档元数据已更新为未导入状态");
            
            log.warn("✅ 向量库清空完成：删除 {} 个向量文档，更新 {} 条元数据", deletedCount, allDocs.size());
            
            return ResponseEntity.ok(ApiResponse.success("向量库清空成功", result));
            
        } catch (Exception e) {
            log.error("❌ 清空向量库失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("清空向量库失败：" + e.getMessage()));
        }
    }

    /**
     * 搜索向量库内容
     */
    @Operation(summary = "搜索知识库",
               description = "在向量数据库中搜索相关知识，支持按分类和主题过滤，返回最相关的topK条结果，需要认证")
    @GetMapping("/search")
    public ResponseEntity<ApiResponse<Map<String, Object>>> searchKnowledge(
            @Parameter(description = "搜索关键词", example = "水稻病虫害防治") @RequestParam("query") String query,
            @Parameter(description = "文档分类过滤", example = "病虫害知识") @RequestParam(value = "category", required = false) String category,
            @Parameter(description = "文档主题过滤", example = "水稻") @RequestParam(value = "subject", required = false) String subject,
            @Parameter(description = "返回结果数量", example = "5") @RequestParam(value = "topK", defaultValue = "5") int topK) {
        
        log.info("收到知识库搜索请求：查询={}, 类别={}, 主题={}, topK={}", 
                query, category, subject, topK);
        
        try {
            List<String> results = documentManagerService.searchAgriculturalKnowledge(
                query, category, subject, topK);
            
            Map<String, Object> response = new HashMap<>();
            response.put("query", query);
            response.put("category", category);
            response.put("subject", subject);
            response.put("resultCount", results.size());
            response.put("results", results);
            
            return ResponseEntity.ok(ApiResponse.success("搜索完成", response));
            
        } catch (Exception e) {
            log.error("知识库搜索失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("搜索失败：" + e.getMessage()));
        }
    }

    /**
     * 测试向量库检索（调试用）- 批量测试模式
     */
    @Operation(summary = "测试向量库检索（批量模式）",
               description = "使用多种topK和threshold组合自动测试向量库检索效果，用于快速对比不同参数的检索结果")
    @GetMapping("/test-search")
    public ResponseEntity<ApiResponse<Map<String, Object>>> testSearch(
            @Parameter(description = "查询关键词", example = "东格鲁病")
            @RequestParam(defaultValue = "东格鲁病") String query) {
        try {
            log.info("测试向量库检索（批量模式），查询：{}", query);
            
            Map<String, Object> result = new HashMap<>();
            
            // 使用不同的topK和threshold测试
            int[] topKValues = {5, 10, 20, 50};
            double[] thresholds = {0.0, 0.3, 0.5, 0.7};
            
            for (int topK : topKValues) {
                for (double threshold : thresholds) {
                    String key = String.format("topK=%d_threshold=%.1f", topK, threshold);
                    
                    List<org.springframework.ai.document.Document> docs = 
                        vectorStoreService.searchSimilar(query, topK, threshold);
                    
                    Map<String, Object> searchResult = new HashMap<>();
                    searchResult.put("count", docs.size());
                    searchResult.put("documents", docs.stream().limit(3).map(doc -> {
                        Map<String, Object> docInfo = new HashMap<>();
                        docInfo.put("id", doc.getId());
                        docInfo.put("source", doc.getMetadata().get("source"));
                        docInfo.put("category", doc.getMetadata().get("category"));
                        // 兼容Float和Double类型
                        Object distanceObj = doc.getMetadata().get("distance");
                        docInfo.put("distance", distanceObj != null ? ((Number) distanceObj).doubleValue() : null);
                        docInfo.put("content_preview", doc.getText().substring(0, Math.min(100, doc.getText().length())));
                        return docInfo;
                    }).toList());
                    
                    result.put(key, searchResult);
                }
            }
            
            return ResponseEntity.ok(ApiResponse.success("向量库检索测试完成", result));
            
        } catch (Exception e) {
            log.error("向量库检索测试失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("测试失败：" + e.getMessage()));
        }
    }

    /**
     * 测试向量库检索（调试用）- 自定义参数模式
     */
    @Operation(summary = "测试向量库检索（自定义模式）",
               description = "使用自定义的topK和threshold参数测试向量库检索，可精确调节参数观察检索效果")
    @GetMapping("/test-search-custom")
    public ResponseEntity<ApiResponse<Map<String, Object>>> testSearchCustom(
            @Parameter(description = "查询关键词", example = "东格鲁病")
            @RequestParam(defaultValue = "东格鲁病") String query,
            @Parameter(description = "返回结果数量TopK", example = "10")
            @RequestParam(defaultValue = "10") int topK,
            @Parameter(description = "相似度阈值（0.0-1.0，0.0表示不限制）", example = "0.0")
            @RequestParam(defaultValue = "0.0") double threshold,
            @Parameter(description = "是否显示完整文档内容", example = "false")
            @RequestParam(defaultValue = "false") boolean fullContent) {
        try {
            log.info("测试向量库检索（自定义模式），查询：{}，topK={}，threshold={}", query, topK, threshold);
            
            Map<String, Object> result = new HashMap<>();
            result.put("查询关键词", query);
            result.put("topK配置", topK);
            result.put("threshold配置", threshold);
            
            // 执行检索
            List<org.springframework.ai.document.Document> docs = 
                vectorStoreService.searchSimilar(query, topK, threshold);
            
            result.put("检索到的文档数", docs.size());
            
            // 构建文档列表
            List<Map<String, Object>> docList = new ArrayList<>();
            for (int i = 0; i < docs.size(); i++) {
                org.springframework.ai.document.Document doc = docs.get(i);
                Map<String, Object> docInfo = new HashMap<>();
                docInfo.put("序号", i + 1);
                docInfo.put("id", doc.getId());
                docInfo.put("source", doc.getMetadata().get("source"));
                docInfo.put("category", doc.getMetadata().get("category"));
                // 兼容Float和Double类型
                Object distanceObj = doc.getMetadata().get("distance");
                docInfo.put("distance", distanceObj != null ? ((Number) distanceObj).doubleValue() : null);
                docInfo.put("content_length", doc.getText().length());
                
                if (fullContent) {
                    docInfo.put("full_content", doc.getText());
                } else {
                    docInfo.put("content_preview", doc.getText().substring(0, Math.min(200, doc.getText().length())));
                }
                
                docList.add(docInfo);
            }
            
            result.put("文档列表", docList);
            
            // 统计相似度分布
            if (!docs.isEmpty()) {
                Map<String, Integer> distanceStats = new HashMap<>();
                distanceStats.put("极高相似(0.0-0.3)", 0);
                distanceStats.put("高相似(0.3-0.5)", 0);
                distanceStats.put("中等相似(0.5-0.7)", 0);
                distanceStats.put("低相似(0.7-0.9)", 0);
                distanceStats.put("极低相似(0.9-1.0)", 0);
                
                double minDistance = Double.MAX_VALUE;
                double maxDistance = Double.MIN_VALUE;
                
                for (org.springframework.ai.document.Document doc : docs) {
                    // 兼容Float和Double类型
                    Object distanceObj = doc.getMetadata().get("distance");
                    Double distance = distanceObj != null ? ((Number) distanceObj).doubleValue() : null;
                    if (distance != null) {
                        minDistance = Math.min(minDistance, distance);
                        maxDistance = Math.max(maxDistance, distance);
                        
                        if (distance < 0.3) distanceStats.put("极高相似(0.0-0.3)", distanceStats.get("极高相似(0.0-0.3)") + 1);
                        else if (distance < 0.5) distanceStats.put("高相似(0.3-0.5)", distanceStats.get("高相似(0.3-0.5)") + 1);
                        else if (distance < 0.7) distanceStats.put("中等相似(0.5-0.7)", distanceStats.get("中等相似(0.5-0.7)") + 1);
                        else if (distance < 0.9) distanceStats.put("低相似(0.7-0.9)", distanceStats.get("低相似(0.7-0.9)") + 1);
                        else distanceStats.put("极低相似(0.9-1.0)", distanceStats.get("极低相似(0.9-1.0)") + 1);
                    }
                }
                
                result.put("相似度分布", distanceStats);
                result.put("最小距离值", minDistance);
                result.put("最大距离值", maxDistance);
                
                // 提供调优建议
                List<String> suggestions = new ArrayList<>();
                if (minDistance > 0.7) {
                    suggestions.add("⚠️ 所有文档相似度较低(>0.7)，建议增加知识库文档或优化查询词");
                }
                if (docs.size() < topK / 2 && threshold > 0.0) {
                    suggestions.add("💡 实际返回文档数远小于topK，可能threshold设置过高，建议降低");
                }
                if (docs.size() == topK && threshold == 0.0) {
                    suggestions.add("✅ 检索正常，返回了topK个结果");
                }
                
                result.put("调优建议", suggestions);
            }
            
            return ResponseEntity.ok(ApiResponse.success("向量库检索测试完成", result));
            
        } catch (Exception e) {
            log.error("向量库检索测试失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("测试失败：" + e.getMessage()));
        }
    }

    /**
     * 测试AI RAG增强功能（调试用）- 简化版
     */
    @Operation(summary = "测试AI RAG增强（简化版）",
               description = "测试AI诊断使用的RAG增强功能，查看实际检索到的知识库内容，支持自定义topK和threshold参数")
    @GetMapping("/test-ai-rag")
    public ResponseEntity<ApiResponse<Map<String, Object>>> testAiRag(
            @Parameter(description = "病虫害诊断消息", example = "检测到稻瘟病，叶片有褐色斑点")
            @RequestParam(defaultValue = "检测到稻瘟病，叶片有褐色斑点") String message,
            @Parameter(description = "返回结果数量TopK", example = "20")
            @RequestParam(defaultValue = "20") int topK,
            @Parameter(description = "相似度阈值（0.0-1.0，0.0表示不限制）", example = "0.0")
            @RequestParam(defaultValue = "0.0") double threshold) {
        try {
            log.info("测试AI RAG增强功能，原始消息：{}，topK={}，threshold={}", message, topK, threshold);
            
            Map<String, Object> result = new HashMap<>();
            
            // 1. 清理查询文本（模拟RAG服务的处理）
            String cleanQuery = message.replaceAll("\\[.*?\\]", "").replaceAll("\\s+", " ").trim();
            result.put("原始消息", message);
            result.put("清理后查询", cleanQuery);
            
            // 2. 显示当前使用的检索配置
            Map<String, Object> currentConfig = new HashMap<>();
            currentConfig.put("topK", topK);
            currentConfig.put("threshold", threshold);
            result.put("当前检索配置", currentConfig);
            
            // 默认的诊断和聊天模式配置（仅供参考）
            Map<String, Object> diagnosisConfig = new HashMap<>();
            diagnosisConfig.put("topK", 20);
            diagnosisConfig.put("threshold", 0.0);
            
            Map<String, Object> chatConfig = new HashMap<>();
            chatConfig.put("topK", 15);
            chatConfig.put("threshold", 0.0);
            
            result.put("默认诊断模式配置", diagnosisConfig);
            result.put("默认聊天模式配置", chatConfig);
            
            // 3. 执行实际的RAG检索（使用自定义参数）
            List<org.springframework.ai.document.Document> docs = 
                vectorStoreService.searchSimilar(cleanQuery, topK, threshold);
            
            List<Map<String, Object>> retrievedDocs = new ArrayList<>();
            for (org.springframework.ai.document.Document doc : docs) {
                Map<String, Object> docInfo = new HashMap<>();
                docInfo.put("id", doc.getId());
                docInfo.put("source", doc.getMetadata().get("source"));
                docInfo.put("category", doc.getMetadata().get("category"));
                // 兼容Float和Double类型
                Object distanceObj = doc.getMetadata().get("distance");
                docInfo.put("distance", distanceObj != null ? ((Number) distanceObj).doubleValue() : null);
                docInfo.put("content_length", doc.getText().length());
                docInfo.put("content_preview", doc.getText().substring(0, Math.min(200, doc.getText().length())));
                retrievedDocs.add(docInfo);
            }
            
            result.put("检索到的文档数", docs.size());
            result.put("文档列表", retrievedDocs);
            
            // 4. 测试实际的RAG增强（如果有文档）
            if (!docs.isEmpty()) {
                result.put("RAG增强状态", "✅ 成功检索到相关文档");
                result.put("增强说明", "AI诊断将获得" + docs.size() + "个文档的上下文支持");
                
                // 统计相似度分布
                Map<String, Integer> distanceDistribution = new HashMap<>();
                distanceDistribution.put("极高相似(0.0-0.3)", 0);
                distanceDistribution.put("高相似(0.3-0.5)", 0);
                distanceDistribution.put("中等相似(0.5-0.7)", 0);
                distanceDistribution.put("低相似(0.7-0.9)", 0);
                distanceDistribution.put("极低相似(0.9-1.0)", 0);
                
                for (org.springframework.ai.document.Document doc : docs) {
                    // 兼容Float和Double类型
                    Object distanceObj = doc.getMetadata().get("distance");
                    Double distance = distanceObj != null ? ((Number) distanceObj).doubleValue() : null;
                    if (distance != null) {
                        if (distance < 0.3) distanceDistribution.put("极高相似(0.0-0.3)", distanceDistribution.get("极高相似(0.0-0.3)") + 1);
                        else if (distance < 0.5) distanceDistribution.put("高相似(0.3-0.5)", distanceDistribution.get("高相似(0.3-0.5)") + 1);
                        else if (distance < 0.7) distanceDistribution.put("中等相似(0.5-0.7)", distanceDistribution.get("中等相似(0.5-0.7)") + 1);
                        else if (distance < 0.9) distanceDistribution.put("低相似(0.7-0.9)", distanceDistribution.get("低相似(0.7-0.9)") + 1);
                        else distanceDistribution.put("极低相似(0.9-1.0)", distanceDistribution.get("极低相似(0.9-1.0)") + 1);
                    }
                }
                result.put("相似度分布", distanceDistribution);
                
            } else {
                result.put("RAG增强状态", "⚠️ 未检索到相关文档");
                result.put("增强说明", "AI诊断将仅使用模型自身知识");
                result.put("调优建议", "尝试降低threshold阈值或增加topK值");
            }
            
            return ResponseEntity.ok(ApiResponse.success("AI RAG测试完成", result));
            
        } catch (Exception e) {
            log.error("AI RAG测试失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("测试失败：" + e.getMessage()));
        }
    }

    /**
     * 测试完整的AI RAG增强流程（调试用）- 完整版
     */
    @Operation(summary = "测试AI RAG增强（完整版）",
               description = "测试完整的AI RAG增强流程，包括增强后的完整消息内容，用于验证AI诊断实际接收的prompt，注意：此接口使用实际的RAG服务配置")
    @GetMapping("/test-ai-rag-full")
    public ResponseEntity<ApiResponse<Map<String, Object>>> testAiRagFull(
            @Parameter(description = "病虫害诊断消息", example = "检测到稻瘟病，叶片有褐色斑点")
            @RequestParam(defaultValue = "检测到稻瘟病，叶片有褐色斑点") String message,
            @Parameter(description = "测试模式：diagnosis=诊断模式，chat=聊天模式", example = "diagnosis")
            @RequestParam(defaultValue = "diagnosis") String mode) {
        try {
            log.info("测试完整AI RAG增强流程，原始消息：{}，模式：{}", message, mode);
            
            Map<String, Object> result = new HashMap<>();
            result.put("原始消息", message);
            result.put("测试模式", mode);
            
            // 调用实际的RAG增强服务（使用服务中配置的参数）
            String enhancedMessage;
            if ("chat".equals(mode)) {
                enhancedMessage = manualRAGService.enhanceChatMessageWithRAG(message);
                result.put("RAG配置说明", "聊天模式 - 使用ManualRAGService配置：topK=15, threshold=0.0");
            } else {
                enhancedMessage = manualRAGService.enhanceDiagnosisMessageWithRAG(message);
                result.put("RAG配置说明", "诊断模式 - 使用ManualRAGService配置：topK=20, threshold=0.0");
            }
            
            // 返回增强后的完整消息
            result.put("增强后消息长度", enhancedMessage.length());
            result.put("增强后完整消息", enhancedMessage);
            
            // 统计消息结构
            Map<String, Object> messageStructure = new HashMap<>();
            messageStructure.put("是否包含知识库参考", enhancedMessage.contains("【知识库参考资料】"));
            messageStructure.put("是否包含检测结果", enhancedMessage.contains("【检测结果】"));
            messageStructure.put("是否包含分析要求", enhancedMessage.contains("【分析要求】"));
            messageStructure.put("是否包含重要提示", enhancedMessage.contains("【重要提示】"));
            
            // 简单统计参考资料数量
            int refCount = 0;
            int index = 0;
            while ((index = enhancedMessage.indexOf("参考资料", index)) != -1) {
                refCount++;
                index += 4;
            }
            messageStructure.put("参考资料数量", refCount);
            
            result.put("消息结构分析", messageStructure);
            
            // 提供使用建议
            if (refCount > 0) {
                result.put("RAG状态", "✅ 成功获取知识库支持");
                result.put("效果说明", "AI诊断将基于" + refCount + "条参考资料提供专业建议");
            } else {
                result.put("RAG状态", "⚠️ 未获取到知识库参考");
                result.put("效果说明", "AI将仅使用模型自身知识进行诊断");
                result.put("调优建议", "请检查向量库是否有相关文档，或调整检索参数");
            }
            
            return ResponseEntity.ok(ApiResponse.success("完整AI RAG测试完成", result));
            
        } catch (Exception e) {
            log.error("完整AI RAG测试失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("测试失败：" + e.getMessage()));
        }
    }

    /**
     * 查询向量数据库数据
     */
    @Operation(summary = "查询向量库数据",
               description = "查询向量数据库中的所有文档数据和统计信息，支持分页")
    @GetMapping("/vector-store/list")
    public ResponseEntity<ApiResponse<Map<String, Object>>> listVectorStoreData(
            @Parameter(description = "查询文本（用于检索，为空时使用默认查询）", example = "水稻") 
            @RequestParam(name = "query", required = false) String query,
            @Parameter(description = "返回数量", example = "50") 
            @RequestParam(defaultValue = "50") int limit) {
        
        // 如果query为空，使用默认的通用查询词来获取所有数据
        if (query == null || query.trim().isEmpty()) {
            query = "水稻病虫害知识";  // 使用默认查询词
            log.info("📊 查询向量库数据（使用默认查询词），limit={}", limit);
        } else {
            log.info("📊 查询向量库数据，query={}, limit={}", query, limit);
        }
        
        try {
            // 1. 使用通用查询获取向量库中的文档
            List<org.springframework.ai.document.Document> documents = 
                vectorStoreService.searchSimilar(query, limit, 0.0);
            
            // 2. 构建返回数据
            List<Map<String, Object>> documentList = new ArrayList<>();
            for (org.springframework.ai.document.Document doc : documents) {
                Map<String, Object> docInfo = new HashMap<>();
                docInfo.put("id", doc.getId());
                String content = doc.getText();
                docInfo.put("content", content.length() > 200 
                    ? content.substring(0, 200) + "..." 
                    : content);
                docInfo.put("contentLength", content.length());
                docInfo.put("metadata", doc.getMetadata());
                documentList.add(docInfo);
            }
            
            // 3. 统计信息
            Map<String, Object> result = new HashMap<>();
            result.put("totalCount", documents.size());
            result.put("query", query);
            result.put("limit", limit);
            result.put("documents", documentList);
            
            // 4. 按来源统计
            Map<String, Integer> sourceCount = new HashMap<>();
            for (org.springframework.ai.document.Document doc : documents) {
                String source = (String) doc.getMetadata().get("source");
                if (source != null) {
                    sourceCount.put(source, sourceCount.getOrDefault(source, 0) + 1);
                }
            }
            result.put("sourceStatistics", sourceCount);
            
            log.info("✅ 向量库数据查询完成：共 {} 个文档片段", documents.size());
            
            return ResponseEntity.ok(ApiResponse.success("查询成功", result));
            
        } catch (Exception e) {
            log.error("❌ 查询向量库数据失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("查询失败：" + e.getMessage()));
        }
    }

    /**
     * 查询向量库统计信息
     */
    @Operation(summary = "向量库统计信息",
               description = "获取向量数据库的统计信息，包括文档数量、来源分布等")
    @GetMapping("/vector-store/stats")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getVectorStoreStats() {
        log.info("📊 获取向量库统计信息");
        
        try {
            // 使用多个查询词来统计向量库数据
            String[] queries = {"水稻", "病", "防治", "知识", "农业"};
            Map<String, Integer> queryResults = new HashMap<>();
            int maxCount = 0;
            
            for (String query : queries) {
                List<org.springframework.ai.document.Document> docs = 
                    vectorStoreService.searchSimilar(query, 1000, 0.0);
                int count = docs.size();
                queryResults.put(query, count);
                maxCount = Math.max(maxCount, count);
            }
            
            Map<String, Object> result = new HashMap<>();
            result.put("estimatedTotalDocuments", maxCount);
            result.put("queryResults", queryResults);
            result.put("description", "使用不同查询词统计的文档数量，最大值为估计的总文档数");
            
            log.info("✅ 向量库统计完成：估计文档数 {}", maxCount);
            
            return ResponseEntity.ok(ApiResponse.success("统计成功", result));
            
        } catch (Exception e) {
            log.error("❌ 获取向量库统计信息失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("统计失败：" + e.getMessage()));
        }
    }

    /**
     * 清空知识库（危险操作）
     */
    @Operation(summary = "清空知识库",
               description = "删除向量数据库中的所有文档数据，危险操作，仅用于测试和重置，需要认证")
    @DeleteMapping("/clear")
    public ResponseEntity<ApiResponse<String>> clearKnowledgeBase() {
        log.warn("收到清空知识库请求");
        
        try {
            documentManagerService.clearKnowledgeBase();
            return ResponseEntity.ok(ApiResponse.success("清空完成", "知识库已清空"));
            
        } catch (Exception e) {
            log.error("清空知识库失败", e);
            return ResponseEntity.internalServerError()
                .body(ApiResponse.error("清空失败：" + e.getMessage()));
        }
    }

    /**
     * 验证文件类型
     */
    private boolean isValidFileType(String filename) {
        if (filename == null) return false;
        
        String lowerName = filename.toLowerCase();
        return lowerName.endsWith(".txt") || 
               lowerName.endsWith(".md") || 
               lowerName.endsWith(".doc") || 
               lowerName.endsWith(".docx") ||
               lowerName.endsWith(".pdf");
    }
}
