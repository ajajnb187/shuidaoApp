package org.example.ai.service.rag;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;
import org.springframework.ai.document.Document;
import org.springframework.ai.document.DocumentReader;
import org.springframework.core.io.Resource;

import lombok.extern.slf4j.Slf4j;

/**
 * PDF文档读取器
 * 使用Apache PDFBox库解析PDF文档内容
 */
@Slf4j
public class PdfDocumentReader implements DocumentReader {

    private final Resource resource;
    private final Map<String, Object> customMetadata;

    public PdfDocumentReader(Resource resource) {
        this(resource, new HashMap<>());
    }

    public PdfDocumentReader(Resource resource, Map<String, Object> customMetadata) {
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

            log.info("开始读取PDF文档: {}", filename);
            
            String content = extractTextFromPdf(resource);

            if (content == null || content.trim().isEmpty()) {
                log.warn("PDF文档内容为空: {}", filename);
                return documents;
            }

            // 创建文档对象
            Map<String, Object> metadata = new HashMap<>(customMetadata);
            metadata.put("source", filename);
            metadata.put("charset", "UTF-8");
            
            Document document = new Document(content, metadata);
            documents.add(document);
            
            log.info("成功读取PDF文档: {}, 内容长度: {} 字符", filename, content.length());
            
        } catch (Exception e) {
            log.error("读取PDF文档失败: {}", resource.getFilename(), e);
            throw new RuntimeException("PDF文档读取失败: " + e.getMessage(), e);
        }
        
        return documents;
    }

    /**
     * 从PDF文档中提取文本
     */
    private String extractTextFromPdf(Resource resource) throws IOException {
        try (InputStream is = resource.getInputStream();
             PDDocument document = PDDocument.load(is)) {
            
            // 检查PDF是否加密
            if (document.isEncrypted()) {
                log.warn("PDF文档已加密，尝试使用空密码解密");
                // PDFBox会自动尝试空密码
            }
            
            // 提取文本
            PDFTextStripper stripper = new PDFTextStripper();
            String text = stripper.getText(document);
            
            int pageCount = document.getNumberOfPages();
            log.debug("读取PDF文档成功，页数: {}, 提取文本长度: {}", pageCount, text.length());
            
            return text;
        }
    }
}
