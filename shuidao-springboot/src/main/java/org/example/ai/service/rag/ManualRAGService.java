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
     * 为诊断消息添加RAG上下文（用于病虫害诊断场景）
     * 
     * @param originalMessage 原始诊断消息
     * @param topK 检索文档数量
     * @param threshold 相似度阈值
     * @return 增强后的消息（包含相关知识上下文）
     */
    public String enhanceMessageWithRAG(String originalMessage, int topK, double threshold) {
        return enhanceMessageWithRAG(originalMessage, topK, threshold, true);
    }

    /**
     * RAG增强核心方法
     * 
     * @param originalMessage 原始消息
     * @param topK 检索文档数量
     * @param threshold 相似度阈值
     * @param isDiagnosis 是否为诊断场景（true=诊断，false=问答）
     * @return 增强后的消息
     */
    private String enhanceMessageWithRAG(String originalMessage, int topK, double threshold, boolean isDiagnosis) {
        try {
            // 清理查询文本，移除可能影响embedding的标记
            String cleanQuery = cleanQueryText(originalMessage);
            log.info("开始RAG增强 [{}模式]，原始查询：{}，清理后：{}，topK：{}，阈值：{}", 
                     isDiagnosis ? "诊断" : "问答", originalMessage, cleanQuery, topK, threshold);
            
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
            
            // 2. 根据是否检索到文档和场景类型，使用不同的增强策略
            if (relevantDocs.isEmpty()) {
                return handleEmptyContext(originalMessage, isDiagnosis);
            } else {
                return handleWithContext(originalMessage, relevantDocs, isDiagnosis);
            }
            
        } catch (Exception e) {
            log.warn("RAG增强失败，使用原始消息：{}", e.getMessage());
            return originalMessage;
        }
    }

    /**
     * 处理未检索到文档的情况
     */
    private String handleEmptyContext(String originalMessage, boolean isDiagnosis) {
        log.info("未找到相关文档，直接使用AI自有知识");
        
        if (isDiagnosis) {
            // 诊断场景：检测结果已经包含病害名称，AI应直接基于此诊断
            return originalMessage + "\n\n" +
                   "【重要提示】知识库中暂无相关参考资料，请基于你的专业知识和上述检测结果，" +
                   "提供准确、实用的诊断分析和防治方案。";
        } else {
            // 问答场景：用户可能问任何问题，AI应自然回答
            // 添加简短提示，避免使用诊断模板
            return "【用户问题】\n" + originalMessage + "\n\n" +
                   "【回答提示】\n" +
                   "这是用户的咨询问题，请基于会话历史和你的专业知识直接回答用户的问题，" +
                   "不要使用完整诊断模板，保持回答简洁有针对性。";
        }
    }

    /**
     * 处理检索到文档的情况
     */
    private String handleWithContext(String originalMessage, List<Document> relevantDocs, boolean isDiagnosis) {
        // 构建上下文信息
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
        
        // 根据场景类型组装最终消息
        String enhancedMessage;
        if (isDiagnosis) {
            // 诊断场景：强调基于检测结果，参考资料为辅
            enhancedMessage = contextBuilder.toString() + 
                "---\n\n" +
                "【用户输入/检测结果】\n" + originalMessage + "\n\n" +
                "【重要分析指导 - 必须严格遵守】\n" +
                "1. 检测结果优先原则：上述检测结果中的病害名称是图像AI识别结果，具有最高权威性，必须以此为准，不得擅自更改。\n" +
                "2. 参考资料使用：知识库参考资料仅用于补充该病害的专业知识和防治方案细节，不得用于改变检测出的病害类型。\n" +
                "3. 严禁混淆病害：即使症状可能与其他病害相似，也必须基于检测结果中的病害名称诊断，不得提及其他病害。\n" +
                "4. 正确做法：检测结果是叶斑病，就必须诊断为叶斑病并提供叶斑病防治方案，不能说可能是纹枯病或其他病害。\n" +
                "5. 知识库匹配：优先使用与检测病害名称完全匹配的参考资料，忽略其他病害的内容。\n" +
                "6. 输出要求：提供实用可操作的防治建议，所有建议必须针对检测结果中的病害。";
        } else {
            // 问答场景：直接回答用户问题
            enhancedMessage = contextBuilder.toString() + 
                "---\n\n" +
                "【用户问题】\n" + originalMessage + "\n\n" +
                "【回答指导 - 请严格遵守】\n" +
                "1. 这是用户的后续咨询问题，不是初始诊断请求，不要使用完整诊断模板回复。\n" +
                "2. 直接针对用户的具体问题作答：\n" +
                "   - 如果用户问症状，只回答症状特征\n" +
                "   - 如果用户问危害，只回答危害影响\n" +
                "   - 如果用户问防治，只回答防治方法\n" +
                "   - 如果用户问用药，只回答用药建议\n" +
                "3. 结合【知识库参考资料】中的专业知识，保持回答简洁专业。\n" +
                "4. 不要输出诊断结果、症状分析、发病原因、风险评估等完整章节，除非用户明确要求。\n" +
                "5. 回答要有针对性，直接满足用户需求。";
        }
        
        log.info("RAG增强完成，添加了{}个参考文档，增强消息长度：{}", relevantDocs.size(), enhancedMessage.length());
        return enhancedMessage;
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
        // 🎯 问答场景优化策略：
        // - topK=20：问答场景需要精准匹配，不需要太多文档
        // - threshold=0.55：适中的阈值，平衡召回率和精准度
        // - isDiagnosis=false：问答模式，不强调检测结果
        return enhanceMessageWithRAG(originalMessage, 20, 0.55, false);
    }

    /**
     * 为诊断消息添加RAG上下文（针对诊断场景优化）
     * 
     * @param originalMessage 原始诊断消息
     * @return 增强后的消息
     */
    public String enhanceDiagnosisMessageWithRAG(String originalMessage) {
        // 🎯 诊断场景优化策略：
        // - topK=30：诊断需要较全面的知识支持
        // - threshold=0.60：适中的阈值，确保检索到的都是相关内容
        // - isDiagnosis=true：诊断模式，强调基于检测结果
        return enhanceMessageWithRAG(originalMessage, 30, 0.60, true);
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
