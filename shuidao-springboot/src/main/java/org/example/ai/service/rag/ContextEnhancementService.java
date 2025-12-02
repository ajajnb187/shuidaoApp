package org.example.ai.service.rag;

import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.springframework.ai.chat.memory.ChatMemory;
import org.springframework.ai.chat.messages.Message;
import org.springframework.stereotype.Service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 会话上下文增强服务
 * 负责从会话历史中提取关键信息，解析用户问题中的指代词
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ContextEnhancementService {

    private final ChatMemory chatMemory;
    
    // 指代词模式
    private static final Pattern REFERENCE_PATTERN = Pattern.compile(
        "这种病|这个病|该病|此病|它|这|该|上述病害"
    );
    
    // 病害名称提取模式（从检测结果中提取）
    private static final Pattern DISEASE_NAME_PATTERN = Pattern.compile(
        "(?:检测到|发现|诊断为|确诊为)(?:水稻病虫害|病害)?[：:](.*?)(?:[。，,、\\s]|$)"
    );
    
    /**
     * 增强用户问题：将指代词替换为具体的病害名称
     * 
     * @param userQuestion 用户的原始问题
     * @param conversationId 会话ID
     * @return 增强后的问题（如果找到指代则替换，否则返回原问题）
     */
    public String enhanceUserQuestion(String userQuestion, String conversationId) {
        if (conversationId == null || conversationId.trim().isEmpty()) {
            log.debug("无会话ID，直接返回原始问题");
            return userQuestion;
        }
        
        // 检查问题中是否包含指代词
        if (!containsReference(userQuestion)) {
            log.debug("问题中不包含指代词，直接返回原始问题");
            return userQuestion;
        }
        
        log.info("🔍 检测到指代词，开始从会话历史中查找病害名称");
        
        // 从会话历史中提取病害名称
        String diseaseName = extractDiseaseFromHistory(conversationId);
        
        if (diseaseName != null && !diseaseName.isEmpty()) {
            String enhancedQuestion = replaceReference(userQuestion, diseaseName);
            log.info("✅ 指代消解成功: \"{}\" -> \"{}\"", userQuestion, enhancedQuestion);
            return enhancedQuestion;
        } else {
            log.warn("⚠️ 未能从会话历史中提取病害名称，返回原始问题");
            return userQuestion;
        }
    }
    
    /**
     * 检查问题中是否包含指代词
     */
    private boolean containsReference(String question) {
        Matcher matcher = REFERENCE_PATTERN.matcher(question);
        return matcher.find();
    }
    
    /**
     * 从会话历史中提取最近诊断的病害名称
     */
    private String extractDiseaseFromHistory(String conversationId) {
        try {
            // 获取会话历史（ChatMemory.get()返回所有消息）
            List<Message> history = chatMemory.get(conversationId);
            
            if (history == null || history.isEmpty()) {
                log.warn("会话历史为空，会话ID: {}", conversationId);
                return null;
            }
            
            log.info("📋 检索到{}条历史消息", history.size());
            
            // 从最近的消息开始向前查找（限制为最近10条）
            int startIndex = Math.max(0, history.size() - 10);
            for (int i = history.size() - 1; i >= startIndex; i--) {
                Message msg = history.get(i);
                String content = msg.getText();
                
                if (content == null || content.trim().isEmpty()) {
                    continue;
                }
                
                log.debug("分析消息[{}]: {}", i, content.substring(0, Math.min(50, content.length())));
                
                // 尝试提取病害名称
                String diseaseName = extractDiseaseName(content);
                if (diseaseName != null) {
                    log.info("✅ 找到病害名称: {}", diseaseName);
                    return diseaseName;
                }
            }
            
            log.warn("未能从会话历史中提取病害名称");
            return null;
            
        } catch (Exception e) {
            log.error("从会话历史提取病害名称时出错: {}", e.getMessage(), e);
            return null;
        }
    }
    
    /**
     * 从消息文本中提取病害名称
     */
    private String extractDiseaseName(String text) {
        // 方法1: 从检测结果中提取 "检测到水稻病虫害：叶斑病"
        Matcher matcher1 = DISEASE_NAME_PATTERN.matcher(text);
        if (matcher1.find()) {
            String diseaseStr = matcher1.group(1).trim();
            // 处理多个病害的情况，取第一个
            if (diseaseStr.contains("、")) {
                diseaseStr = diseaseStr.split("、")[0];
            }
            if (diseaseStr.contains(",")) {
                diseaseStr = diseaseStr.split(",")[0];
            }
            // 移除置信度信息 "叶斑病(置信度:95.2%)" -> "叶斑病"
            diseaseStr = diseaseStr.replaceAll("\\(.*?\\)", "").trim();
            
            if (!diseaseStr.isEmpty()) {
                return diseaseStr;
            }
        }
        
        // 方法2: 从诊断结果中提取 "病害名称：叶斑病"
        Pattern pattern2 = Pattern.compile("病害名称[：:](.*?)(?:[\\s。，,]|$)");
        Matcher matcher2 = pattern2.matcher(text);
        if (matcher2.find()) {
            String diseaseName = matcher2.group(1).trim();
            if (!diseaseName.isEmpty()) {
                return diseaseName;
            }
        }
        
        // 方法3: 从诊断标题中提取 "**诊断结果：叶斑病**"
        Pattern pattern3 = Pattern.compile("诊断结果[：:](.*?)(?:[\\*。，,]|$)");
        Matcher matcher3 = pattern3.matcher(text);
        if (matcher3.find()) {
            String diseaseName = matcher3.group(1).trim()
                .replaceAll("\\*", "")
                .replaceAll("\\(.*?\\)", "")
                .trim();
            if (!diseaseName.isEmpty()) {
                return diseaseName;
            }
        }
        
        return null;
    }
    
    /**
     * 将问题中的指代词替换为具体病害名称
     */
    private String replaceReference(String question, String diseaseName) {
        String result = question;
        
        // 替换各种指代词
        result = result.replaceAll("这种病", diseaseName);
        result = result.replaceAll("这个病", diseaseName);
        result = result.replaceAll("该病", diseaseName);
        result = result.replaceAll("此病", diseaseName);
        result = result.replaceAll("上述病害", diseaseName);
        
        // 对于单独的"它"、"这"、"该"，需要更谨慎
        // 只在明确是指代病害时才替换
        if (question.contains("症状") || question.contains("防治") || question.contains("用药")) {
            result = result.replaceAll("它的", diseaseName + "的");
            result = result.replaceAll("它有", diseaseName + "有");
            result = result.replaceAll("这的", diseaseName + "的");
            result = result.replaceAll("这有", diseaseName + "有");
        }
        
        return result;
    }
    
    /**
     * 获取会话中最近讨论的病害名称（用于日志或调试）
     */
    public String getRecentDiseaseName(String conversationId) {
        return extractDiseaseFromHistory(conversationId);
    }
}
