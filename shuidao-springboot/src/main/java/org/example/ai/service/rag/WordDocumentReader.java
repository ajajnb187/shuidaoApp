package org.example.ai.service.rag;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.apache.poi.hwpf.HWPFDocument;
import org.apache.poi.hwpf.extractor.WordExtractor;
import org.apache.poi.xwpf.extractor.XWPFWordExtractor;
import org.apache.poi.xwpf.usermodel.XWPFDocument;
import org.springframework.ai.document.Document;
import org.springframework.ai.document.DocumentReader;
import org.springframework.core.io.Resource;

import lombok.extern.slf4j.Slf4j;

/**
 * Word文档读取器
 * 支持.doc和.docx格式的Word文档
 * 使用Apache POI库解析文档内容
 */
@Slf4j
public class WordDocumentReader implements DocumentReader {

    private final Resource resource;
    private final Map<String, Object> customMetadata;

    public WordDocumentReader(Resource resource) {
        this(resource, new HashMap<>());
    }

    public WordDocumentReader(Resource resource, Map<String, Object> customMetadata) {
        this.resource = resource;
        this.customMetadata = customMetadata != null ? customMetadata : new HashMap<>();
    }

    @Override
    public List<Document> get() {
        List<Document> documents = new ArrayList<>();
        
        try {
            String filename = resource.getFilename();
            if (filename == null) {
                throw new IllegalArgumentException("文件名为空");
            }

            log.info("开始读取Word文档: {}", filename);
            
            String content;
            try {
                if (filename.toLowerCase().endsWith(".docx")) {
                    content = readDocx(resource);
                } else if (filename.toLowerCase().endsWith(".doc")) {
                    content = readDoc(resource);
                } else {
                    throw new IllegalArgumentException("不支持的文件格式: " + filename);
                }
            } catch (IOException e) {
                // 如果是已知的无法读取错误，提供更友好的错误信息
                log.error("Word文档读取失败: {}, 原因: {}", filename, e.getMessage());
                throw new RuntimeException(
                    "Word文档读取失败：" + filename + 
                    "。可能原因：1) 文件已损坏；2) 文件格式不标准；3) 文件受密码保护。" +
                    "建议：尝试用Microsoft Word打开并另存为新文件后重试。", e);
            }

            if (content == null || content.trim().isEmpty()) {
                log.warn("文档内容为空: {}", filename);
                return documents;
            }

            // 创建文档对象
            Map<String, Object> metadata = new HashMap<>(customMetadata);
            metadata.put("source", filename);
            metadata.put("charset", "UTF-8");
            
            Document document = new Document(content, metadata);
            documents.add(document);
            
            log.info("✅ 成功读取Word文档: {}, 内容长度: {} 字符", filename, content.length());
            
        } catch (RuntimeException e) {
            // 直接重新抛出RuntimeException
            throw e;
        } catch (Exception e) {
            log.error("读取Word文档时发生未预期的错误: {}", resource.getFilename(), e);
            throw new RuntimeException("Word文档读取失败: " + e.getMessage(), e);
        }
        
        return documents;
    }

    /**
     * 读取.docx格式文档
     */
    private String readDocx(Resource resource) throws IOException {
        try (InputStream is = resource.getInputStream();
             XWPFDocument document = new XWPFDocument(is);
             XWPFWordExtractor extractor = new XWPFWordExtractor(document)) {
            
            String text = extractor.getText();
            log.debug("读取.docx文档成功，提取文本长度: {}", text.length());
            return text;
        }
    }

    /**
     * 读取.doc格式文档
     * 使用POIFSFileSystem构造HWPFDocument更稳健，避免ListTables相关的NullPointerException
     */
    private String readDoc(Resource resource) throws IOException {
        try (InputStream is = resource.getInputStream();
             org.apache.poi.poifs.filesystem.POIFSFileSystem fs = 
                 new org.apache.poi.poifs.filesystem.POIFSFileSystem(is);
             HWPFDocument document = new HWPFDocument(fs)) {
            
            // 优先使用Range.text()方法（更底层，不依赖ListTables等高级结构）
            // 这避免了访问可能为null的ListTables导致的NullPointerException
            try {
                String text = document.getRange().text();
                log.debug("读取.doc文档成功（Range方法），提取文本长度: {}", text.length());
                return text;
            } catch (Exception e) {
                log.warn("Range方法失败，尝试WordExtractor: {}", e.getMessage());
                
                // 如果Range方法失败，尝试WordExtractor（可能会访问ListTables）
                try (WordExtractor extractor = new WordExtractor(document)) {
                    String text = extractor.getText();
                    log.debug("读取.doc文档成功（WordExtractor），提取文本长度: {}", text.length());
                    return text;
                } catch (Exception ex) {
                    log.error("WordExtractor也失败: {}", ex.getMessage());
                    throw new IOException("无法提取.doc文档内容：" + ex.getMessage(), ex);
                }
            }
            
        } catch (org.apache.poi.poifs.filesystem.NotOLE2FileException e) {
            throw new IOException("不是有效的.doc文件格式（可能是.docx文件被重命名为.doc）", e);
        } catch (IOException e) {
            throw new IOException("读取.doc文档失败：" + e.getMessage(), e);
        }
    }
}
