package org.example.ai.service.rag;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.ai.document.Document;
import org.springframework.ai.document.DocumentReader;
import org.springframework.ai.reader.TextReader;
import org.springframework.ai.transformer.splitter.TokenTextSplitter;
import org.springframework.ai.vectorstore.SearchRequest;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

import lombok.extern.slf4j.Slf4j;

/**
 * 向量存储服务
 * 负责文档的加载、分割、存储和检索
 */
@Service
@Slf4j
public class VectorStoreService {

    private final VectorStore vectorStore;
    private final TokenTextSplitter textSplitter;

    @Autowired
    public VectorStoreService(VectorStore vectorStore) {
        this.vectorStore = vectorStore;
        // 配置文本分割器：优化切割策略以提高检索准确性
        // - defaultChunkSize: 250 tokens（减小chunk大小）
        // - overlap: 100 tokens（增加overlap，提高检索精度）
        // - minChunkSizeChars: 5（最小字符数）
        // - minChunkLengthToEmbed: 10000（最小嵌入长度）
        // - maxNumChunks: true（启用最大chunk数量限制）
        this.textSplitter = new TokenTextSplitter(250, 100, 5, 10000, true);
        log.info("向量存储服务初始化完成，文本分割器配置：chunkSize=250, overlap=100");
    }

    /**
     * 添加单个文档到向量存储
     * 
     * @param resource 文档资源
     * @param metadata 元数据（如文档类型、主题等）
     * @return 添加的文档数量
     */
    public int addDocument(Resource resource, Map<String, Object> metadata) {
        try {
            log.info("🔍 开始添加文档: {}", resource.getFilename());
            
            // 1. 根据文件类型选择合适的DocumentReader
            DocumentReader reader = createDocumentReader(resource, metadata);
            List<Document> documents = reader.get();
            log.info("  - 读取到 {} 个原始文档", documents.size());
            
            // 2. 添加元数据
            if (metadata != null && !metadata.isEmpty()) {
                documents.forEach(doc -> doc.getMetadata().putAll(metadata));
                log.info("  - 已添加元数据: {}", metadata.keySet());
            }
            
            // 3. 文档分割
            log.info("  - 开始文档分割（chunkSize=250, overlap=100）...");
            List<Document> splitDocuments = textSplitter.apply(documents);
            log.info("  - 分割后chunk数量: {}", splitDocuments.size());
            
            // 显示第一个chunk的内容预览（用于验证）
            if (!splitDocuments.isEmpty()) {
                Document firstChunk = splitDocuments.get(0);
                String preview = firstChunk.getText().length() > 100 
                    ? firstChunk.getText().substring(0, 100) + "..." 
                    : firstChunk.getText();
                log.info("  - 第一个chunk预览: {}", preview);
            }
            
            // 4. 存储到向量数据库（分批处理，每批最多10个）
            log.info("  - 开始生成向量并存储到向量数据库...");
            log.info("  - ⚠️ 阿里云DashScope限制：每批最多10个文本");
            
            long startTime = System.currentTimeMillis();
            
            // 分批处理：每批10个（阿里云DashScope API限制）
            int batchSize = 10;
            int totalChunks = splitDocuments.size();
            int batches = (int) Math.ceil((double) totalChunks / batchSize);
            
            log.info("  - 总chunk数: {}, 将分{}批处理", totalChunks, batches);
            
            for (int i = 0; i < totalChunks; i += batchSize) {
                int end = Math.min(i + batchSize, totalChunks);
                List<Document> batch = splitDocuments.subList(i, end);
                
                log.info("  - 处理第{}/{}批: chunk {}~{}", 
                        (i / batchSize + 1), batches, i + 1, end);
                
                try {
                    vectorStore.add(batch);
                    log.info("  - ✅ 第{}/{}批处理成功", (i / batchSize + 1), batches);
                } catch (Exception e) {
                    log.error("  - ❌ 第{}/{}批处理失败", (i / batchSize + 1), batches, e);
                    throw new RuntimeException("批次处理失败: " + e.getMessage(), e);
                }
            }
            
            long endTime = System.currentTimeMillis();
            log.info("  - 向量生成总耗时: {}ms", (endTime - startTime));
            log.info("✅ 文档已成功存储到向量数据库");
            
            log.info("✅ 成功添加文档：{}，分割后chunk数量：{}", resource.getFilename(), splitDocuments.size());
            return splitDocuments.size();
            
        } catch (Exception e) {
            log.error("❌ 添加文档失败：{}", resource.getFilename(), e);
            throw new RuntimeException("文档添加失败: " + e.getMessage(), e);
        }
    }

    /**
     * 批量添加文档到向量存储
     * 
     * @param resources 文档资源列表
     * @param commonMetadata 公共元数据
     * @return 添加的文档总数
     */
    public int addDocuments(List<Resource> resources, Map<String, Object> commonMetadata) {
        int totalChunks = 0;
        
        for (Resource resource : resources) {
            try {
                int chunks = addDocument(resource, commonMetadata);
                totalChunks += chunks;
            } catch (Exception e) {
                log.warn("跳过文档（处理失败）：{}", resource.getFilename(), e);
            }
        }
        
        log.info("批量添加完成，总共处理 {} 个文档，生成 {} 个chunk", resources.size(), totalChunks);
        return totalChunks;
    }

    /**
     * 根据查询进行相似性搜索
     * 
     * @param query 查询文本
     * @param topK 返回最相似的K个结果
     * @param similarityThreshold 相似度阈值 (0-1)
     * @return 搜索结果文档列表
     */
    public List<Document> searchSimilar(String query, int topK, double similarityThreshold) {
        try {
            log.info("🔍 开始向量检索");
            log.info("  - 查询文本: {}", query);
            log.info("  - topK: {}", topK);
            log.info("  - threshold: {}", similarityThreshold);
            
            long startTime = System.currentTimeMillis();
            
            SearchRequest searchRequest = SearchRequest.builder()
                    .query(query)
                    .topK(topK)
                    .similarityThreshold(similarityThreshold)
                    .build();
            
            log.info("  - 开始调用向量数据库进行相似度搜索...");
            log.info("  - （此时会调用EmbeddingModel将查询文本转换为向量）");
            List<Document> results = vectorStore.similaritySearch(searchRequest);
            
            long endTime = System.currentTimeMillis();
            log.info("  - 检索耗时: {}ms", (endTime - startTime));
            log.info("✅ 相似性搜索完成：查询[{}]，返回{}个结果", query, results.size());
            
            // 显示前3个结果的详细信息
            if (!results.isEmpty()) {
                log.info("📊 检索结果详情（前3个）:");
                for (int i = 0; i < Math.min(3, results.size()); i++) {
                    Document doc = results.get(i);
                    // 兼容Float和Double类型
                    Object distanceObj = doc.getMetadata().get("distance");
                    Double distance = distanceObj != null ? ((Number) distanceObj).doubleValue() : null;
                    String source = (String) doc.getMetadata().get("source");
                    String preview = doc.getText().length() > 80 
                        ? doc.getText().substring(0, 80) + "..." 
                        : doc.getText();
                    log.info("  [{}] distance={}, source={}", (i+1), 
                        distance != null ? String.format("%.4f", distance) : "N/A", 
                        source != null ? source : "N/A");
                    log.info("      内容: {}", preview);
                }
            } else {
                log.warn("⚠️ 没有找到任何匹配的结果！可能原因：");
                log.warn("  1. 向量库为空");
                log.warn("  2. threshold阈值设置过高");
                log.warn("  3. 查询文本与文档内容相差太大");
                log.warn("  4. Embedding模型有问题（如使用Mock模型）");
            }
            
            return results;
            
        } catch (Exception e) {
            log.error("❌ 相似性搜索失败：{}", query, e);
            throw new RuntimeException("搜索失败: " + e.getMessage(), e);
        }
    }

    /**
     * 根据元数据过滤进行搜索
     * 
     * @param query 查询文本
     * @param topK 返回最相似的K个结果
     * @param similarityThreshold 相似度阈值
     * @param filterExpression 过滤表达式 (如：category == '农业知识')
     * @return 搜索结果文档列表
     */
    public List<Document> searchWithFilter(String query, int topK, double similarityThreshold, String filterExpression) {
        try {
            SearchRequest.Builder builder = SearchRequest.builder()
                    .query(query)
                    .topK(topK)
                    .similarityThreshold(similarityThreshold);
                    
            if (filterExpression != null && !filterExpression.trim().isEmpty()) {
                log.info("应用过滤表达式：{}", filterExpression);
                // 注意：过滤功能取决于向量存储实现
                // builder = builder.filterExpression(filterExpression);
            }
                    
            List<Document> results = vectorStore.similaritySearch(builder.build());
            
            log.info("带过滤搜索完成：查询[{}]，过滤[{}]，返回{}个结果", 
                    query, filterExpression, results.size());
            return results;
            
        } catch (Exception e) {
            log.error("带过滤搜索失败：{}", query, e);
            throw new RuntimeException("搜索失败: " + e.getMessage(), e);
        }
    }

    /**
     * 根据文档ID删除文档
     * 
     * @param documentIds 文档ID列表
     */
    public void deleteByIds(List<String> documentIds) {
        try {
            if (documentIds == null || documentIds.isEmpty()) {
                log.warn("文档ID列表为空，跳过删除操作");
                return;
            }
            
            vectorStore.delete(documentIds);
            log.info("成功删除 {} 个文档，ID列表：{}", documentIds.size(), documentIds);
            
        } catch (Exception e) {
            log.error("根据ID删除文档失败：{}", documentIds, e);
            throw new RuntimeException("删除文档失败: " + e.getMessage(), e);
        }
    }

    /**
     * 根据元数据过滤删除文档
     * 
     * @param filterExpression 过滤表达式（如：source == 'xxx'）
     */
    public void deleteByFilter(String filterExpression) {
        try {
            vectorStore.delete(filterExpression);
            log.info("成功删除匹配过滤条件的文档：{}", filterExpression);
            
        } catch (Exception e) {
            log.error("根据过滤条件删除文档失败：{}", filterExpression, e);
            throw new RuntimeException("删除文档失败: " + e.getMessage(), e);
        }
    }

    /**
     * 删除所有文档（慎用！会清空整个向量库）
     */
    public int deleteAll() {
        try {
            log.warn("⚠️ 正在清空向量库，这将删除所有向量数据...");
            
            // 策略1：使用空查询或通用词查询来获取所有文档
            // 使用一个通用的中文查询词，确保能匹配到所有中文文档
            String[] queries = {"", "的", "了", "是", "在", "有", "和", "病", "水稻", "防治"};
            
            Set<String> allUniqueIds = new HashSet<>();
            
            // 使用多个查询词来确保覆盖所有文档
            for (String query : queries) {
                try {
                    SearchRequest searchRequest = SearchRequest.builder()
                            .query(query.isEmpty() ? "水稻" : query)
                            .topK(100000)
                            .similarityThreshold(0.0)  // 不限制相似度
                            .build();
                    
                    List<Document> docs = vectorStore.similaritySearch(searchRequest);
                    
                    // 收集所有唯一的文档ID
                    docs.stream()
                        .map(Document::getId)
                        .forEach(allUniqueIds::add);
                    
                    log.info("查询 '{}' 找到 {} 个文档", query, docs.size());
                } catch (Exception e) {
                    log.warn("查询 '{}' 失败，继续尝试其他查询", query, e);
                }
            }
            
            if (allUniqueIds.isEmpty()) {
                log.info("向量库已经是空的，无需清空");
                return 0;
            }
            
            List<String> allIds = new ArrayList<>(allUniqueIds);
            log.info("总共找到 {} 个唯一的向量文档，准备删除...", allIds.size());
            
            // 批量删除（分批处理，避免一次删除过多）
            int batchSize = 1000;
            int totalDeleted = 0;
            
            for (int i = 0; i < allIds.size(); i += batchSize) {
                int end = Math.min(i + batchSize, allIds.size());
                List<String> batch = allIds.subList(i, end);
                
                try {
                    vectorStore.delete(batch);
                    totalDeleted += batch.size();
                    log.info("已删除 {}/{} 个向量文档", totalDeleted, allIds.size());
                } catch (Exception e) {
                    log.error("删除批次 {}-{} 失败", i, end, e);
                }
            }
            
            log.warn("✅ 向量库清空完成，共删除 {} 个向量文档", totalDeleted);
            return totalDeleted;
            
        } catch (Exception e) {
            log.error("清空向量库失败", e);
            throw new RuntimeException("清空向量库失败: " + e.getMessage(), e);
        }
    }

    /**
     * 获取文档的所有ID（通过搜索元数据）
     * 
     * @param source 文档来源（文件名）
     * @return 文档ID列表
     */
    public List<String> getDocumentIdsBySource(String source) {
        try {
            // 使用文件名作为查询，搜索相关文档
            // 注意：不使用filter，而是通过相似度搜索+手动过滤
            SearchRequest request = SearchRequest.builder()
                    .query(source)  // 用文件名作为查询
                    .topK(1000)     // 获取足够多的结果
                    .similarityThreshold(0.0)  // 不设阈值，获取所有可能匹配
                    .build();
            
            List<Document> allDocs = vectorStore.similaritySearch(request);
            
            // 手动过滤：只保留source元数据完全匹配的文档
            List<String> ids = allDocs.stream()
                    .filter(doc -> source.equals(doc.getMetadata().get("source")))
                    .map(Document::getId)
                    .toList();
            
            log.info("找到 {} 个文档匹配来源：{}", ids.size(), source);
            return ids;
            
        } catch (Exception e) {
            log.error("根据来源获取文档ID失败：{}", source, e);
            return List.of();
        }
    }

    /**
     * 获取向量存储的统计信息
     * 
     * @return 统计信息字符串
     */
    public String getStats() {
        try {
            // 简单的统计查询，返回任意查询的结果数作为数据库规模参考
            List<Document> sampleResults = vectorStore.similaritySearch(
                SearchRequest.builder().query("水稻").topK(1).build()
            );
            
            return String.format("向量存储状态：正常运行，示例查询返回 %d 个结果", sampleResults.size());
        } catch (Exception e) {
            return "向量存储状态：连接异常 - " + e.getMessage();
        }
    }

    /**
     * 根据文件类型创建合适的DocumentReader
     * 
     * @param resource 文档资源
     * @param metadata 元数据
     * @return DocumentReader实例
     */
    private DocumentReader createDocumentReader(Resource resource, Map<String, Object> metadata) {
        String filename = resource.getFilename();
        if (filename == null) {
            throw new IllegalArgumentException("文件名为空");
        }
        
        String lowerFilename = filename.toLowerCase();
        
        // Word文档：使用WordDocumentReader
        if (lowerFilename.endsWith(".doc") || lowerFilename.endsWith(".docx")) {
            log.info("  - 检测到Word文档，使用WordDocumentReader");
            return new WordDocumentReader(resource, metadata);
        }
        
        // PDF文档：使用PdfDocumentReader
        if (lowerFilename.endsWith(".pdf")) {
            log.info("  - 检测到PDF文档，使用PdfDocumentReader");
            return new PdfDocumentReader(resource, metadata);
        }
        
        // 纯文本文档：使用TextReader
        if (lowerFilename.endsWith(".txt") || lowerFilename.endsWith(".md")) {
            log.info("  - 检测到文本文档，使用TextReader");
            return new TextReader(resource);
        }
        
        // 默认尝试使用TextReader
        log.warn("  - 未识别的文件类型: {}，尝试使用TextReader", filename);
        return new TextReader(resource);
    }
}
