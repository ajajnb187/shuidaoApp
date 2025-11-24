package org.example.ai.service.rag;

import java.util.List;

import org.springframework.ai.document.Document;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import lombok.extern.slf4j.Slf4j;

/**
 * 手动RAG服务
 * 由于版本兼容性问题，暂时使用手动实现RAG功能
 */
@Service
@Slf4j
public class ManualRAGService {

    private final VectorStoreService vectorStoreService;

    @Autowired
    public ManualRAGService(VectorStoreService vectorStoreService) {
        this.vectorStoreService = vectorStoreService;
    }

    /**
     * 为诊断消息添加RAG上下文
     * 
     * @param originalMessage 原始诊断消息
     * @param topK 检索文档数量
     * @param threshold 相似度阈值
     * @return 增强后的消息（包含相关知识上下文）
     */
    public String enhanceMessageWithRAG(String originalMessage, int topK, double threshold) {
        try {
            // 清理查询文本，移除可能影响embedding的标记
            String cleanQuery = cleanQueryText(originalMessage);
            log.info("开始RAG增强，原始查询：{}，清理后：{}，topK：{}，阈值：{}", 
                     originalMessage, cleanQuery, topK, threshold);
            
            // 1. 从向量存储中检索相关文档（使用清理后的查询）
            List<Document> relevantDocs = vectorStoreService.searchSimilar(cleanQuery, topK, threshold);
            
            // 输出检索结果的相似度分数（调试用）
            if (!relevantDocs.isEmpty()) {
                log.info("检索到 {} 个文档，相似度分数：", relevantDocs.size());
                for (int i = 0; i < Math.min(5, relevantDocs.size()); i++) {
                    Document doc = relevantDocs.get(i);
                    // 兼容Float和Double类型
                    Object scoreObj = doc.getMetadata().get("distance");
                    Double score = scoreObj != null ? ((Number) scoreObj).doubleValue() : null;
                    String source = (String) doc.getMetadata().get("source");
                    log.info("  [{}] 来源: {}, 相似度距离: {}", i+1, source, score);
                }
            }
            
            if (relevantDocs.isEmpty()) {
                log.info("未找到相关文档，使用AI自有知识");
                // 即使没有找到文档，也要添加明确的指导
                return originalMessage + "\n\n" +
                       "【重要提示】\n" +
                       "1. 请严格基于上述检测结果中提到的具体病虫害名称进行分析，不要改变或替换检测到的病害名称。\n" +
                       "2. 如果检测结果中明确提到了病虫害名称（如纹枯病、叶斑病等），必须针对该病害进行诊断和防治方案建议。\n" +
                       "3. 知识库中暂无相关文档，请基于你的专业知识提供准确、实用的诊断建议和防治方案。";
            }
            
            // 2. 构建上下文信息
            StringBuilder contextBuilder = new StringBuilder();
            contextBuilder.append("【知识库参考资料】\n\n");
            
            for (int i = 0; i < relevantDocs.size(); i++) {
                Document doc = relevantDocs.get(i);
                String source = (String) doc.getMetadata().get("source");
                String category = (String) doc.getMetadata().get("category");
                
                contextBuilder.append(String.format("参考资料%d", i + 1));
                if (source != null) {
                    contextBuilder.append(" - 来源：").append(source);
                }
                if (category != null) {
                    contextBuilder.append(" | 类别：").append(category);
                }
                contextBuilder.append("\n");
                contextBuilder.append(doc.getText());
                contextBuilder.append("\n\n");
            }
            
            // 3. 组合原始消息和上下文，添加明确的分析要求
            String enhancedMessage = contextBuilder.toString() + 
                "---\n\n" +
                "【检测结果】\n" + originalMessage + "\n\n" +
                "【分析要求】\n" +
                "1. ⚠️ 必须严格基于上述【检测结果】中提到的具体病虫害名称进行分析，绝对不要改变或替换检测到的病害名称！\n" +
                "2. 如果检测结果明确提到了病害名称（如纹枯病、稻瘟病、叶斑病等），你的所有分析和建议都必须针对该病害。\n" +
                "3. 【知识库参考资料】仅作为补充信息，用于丰富防治方案的细节，但不能改变检测结果中的病害诊断。\n" +
                "4. 如果参考资料中的病害与检测结果不一致，请忽略参考资料，以检测结果为准。\n" +
                "5. 请结合参考资料和你的专业知识，针对检测到的病害提供准确、实用、详细的防治方案。";
            
            log.info("RAG增强完成，添加了{}个参考文档，增强消息长度：{}", relevantDocs.size(), enhancedMessage.length());
            return enhancedMessage;
            
        } catch (Exception e) {
            log.warn("RAG增强失败，使用原始消息：{}", e.getMessage());
            // 失败时也添加基本指导
            return originalMessage + "\n\n请严格基于上述检测结果进行分析，提供准确的诊断和防治建议。";
        }
    }

    /**
     * 清理查询文本，移除可能影响embedding的标记
     */
    private String cleanQueryText(String query) {
        if (query == null) return "";
        
        return query
            // 移除方括号标记如[后续提问]、[初始诊断]等
            .replaceAll("\\[.*?\\]", "")
            // 移除多余空格
            .replaceAll("\\s+", " ")
            .trim();
    }
    
    /**
     * 为对话消息添加RAG上下文（针对聊天场景优化）
     * 
     * @param originalMessage 原始聊天消息
     * @return 增强后的消息
     */
    public String enhanceChatMessageWithRAG(String originalMessage) {
        // 🎯 优化策略（基于RAG最佳实践）：
        // - Chunk大小已优化到250 tokens，语义更聚焦
        // - topK=30：因为chunk更小，需要更多片段来覆盖完整上下文
        // - threshold=0.65：过滤低相关度内容，提高精准度
        //   (distance < 0.65 表示相似度较高，适合精确检索)
        return enhanceMessageWithRAG(originalMessage, 30, 0.48);
    }

    /**
     * 为诊断消息添加RAG上下文（针对诊断场景优化）
     * 
     * @param originalMessage 原始诊断消息
     * @return 增强后的消息
     */
    public String enhanceDiagnosisMessageWithRAG(String originalMessage) {
        // 🎯 诊断场景优化策略：
        // - Chunk大小已优化到250 tokens，更精细的病害知识切割
        // - topK=40：诊断需要更全面的知识支持，增加检索数量
        // - threshold=0.70：诊断场景容忍度略高，避免遗漏关键信息
        //   (允许distance在0.7以内的内容，确保召回率)
        return enhanceMessageWithRAG(originalMessage, 40, 0.48);
    }

    /**
     * 搜索相关农业知识
     * 
     * @param query 查询内容
     * @param maxResults 最大结果数
     * @return 相关知识列表
     */
    public List<String> searchRelevantKnowledge(String query, int maxResults) {
        try {
            List<Document> docs = vectorStoreService.searchSimilar(query, maxResults, 0.6);
            
            return docs.stream()
                .map(doc -> {
                    String source = (String) doc.getMetadata().get("source");
                    String category = (String) doc.getMetadata().get("category");
                    
                    StringBuilder result = new StringBuilder();
                    if (source != null || category != null) {
                        result.append("[");
                        if (category != null) result.append(category);
                        if (source != null) {
                            if (category != null) result.append(" - ");
                            result.append(source);
                        }
                        result.append("]\n");
                    }
                    result.append(doc.getText());
                    return result.toString();
                })
                .toList();
                
        } catch (Exception e) {
            log.error("搜索相关知识失败", e);
            return List.of();
        }
    }
}
