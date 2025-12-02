package org.example.ai.service;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.stereotype.Service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * AI内容审核服务
 * 使用通义千问AI进行智能内容安全检测
 * 比传统DFA算法更智能，能识别语义层面的违规内容
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AIContentModerationService {

    private final ChatClient.Builder chatClientBuilder;

    /**
     * 内容审核系统提示词
     * 定义AI的角色和审核标准
     */
    private static final String MODERATION_SYSTEM_PROMPT = """
            你是一个专业的内容安全审核专家，负责检测用户发布的内容是否违反社区规范。
            
            你需要识别以下违规内容类型：
            1. **政治敏感**：涉及国家领导人、政治事件、政治制度等敏感话题
            2. **色情低俗**：色情、性暗示、低俗内容
            3. **暴力血腥**：暴力、血腥、恐怖、虐待等内容
            4. **违法犯罪**：毒品、赌博、诈骗、非法交易等
            5. **人身攻击**：辱骂、歧视、骚扰、诽谤他人
            6. **虚假信息**：散布谣言、虚假广告、夸大宣传
            7. **广告垃圾**：恶意推广、刷屏、垃圾广告
            8. **引战挑衅**：故意引战、挑衅、制造矛盾
            
            审核原则：
            - 严格但不过度：对明显违规内容要严格拦截，对边缘内容要谨慎判断
            - 理解语境：考虑内容的整体语境，不要断章取义
            - 农业专业内容：本平台是水稻病虫害检测平台，农业相关技术讨论是正常内容
            
            你的回复必须是JSON格式：
            {
              "is_safe": true/false,
              "risk_level": "safe/warning/danger",
              "risk_category": "违规类别",
              "reason": "判定原因",
              "confidence": 0.0-1.0
            }
            
            risk_level说明：
            - safe: 内容安全，可以发布
            - warning: 内容可疑，建议人工复审（本平台暂时归为私密）
            - danger: 明确违规，必须拦截
            """;

    /**
     * 审核用户发布的内容
     * @param title 帖子标题
     * @param content 帖子内容
     * @return 审核结果
     */
    public ModerationResult moderateContent(String title, String content) {
        try {
            log.info("🔍 开始AI内容审核 - 标题长度: {}, 内容长度: {}", 
                title != null ? title.length() : 0, 
                content != null ? content.length() : 0);
            
            // 构建审核提示词
            String userPrompt = buildModerationPrompt(title, content);
            
            // 调用AI进行审核
            ChatClient chatClient = chatClientBuilder.build();
            
            String response = chatClient.prompt()
                .system(MODERATION_SYSTEM_PROMPT)
                .user(userPrompt)
                .call()
                .content();
            
            log.info("✅ AI审核完成，返回: {}", response);
            
            // 解析AI返回的JSON结果
            return parseModerationResponse(response);
            
        } catch (Exception e) {
            log.error("❌ AI内容审核失败", e);
            // 审核失败时采取保守策略：允许通过，避免误杀
            return ModerationResult.safe("AI审核服务异常，默认通过");
        }
    }

    /**
     * 构建审核提示词
     */
    private String buildModerationPrompt(String title, String content) {
        StringBuilder prompt = new StringBuilder();
        prompt.append("请审核以下帖子内容是否违规：\n\n");
        
        if (title != null && !title.trim().isEmpty()) {
            prompt.append("【标题】\n").append(title).append("\n\n");
        }
        
        if (content != null && !content.trim().isEmpty()) {
            prompt.append("【内容】\n").append(content).append("\n\n");
        }
        
        prompt.append("请严格按照JSON格式返回审核结果。");
        
        return prompt.toString();
    }

    /**
     * 解析AI返回的审核结果
     */
    private ModerationResult parseModerationResponse(String response) {
        try {
            // 提取JSON部分（AI可能返回带```json的内容）
            String jsonStr = response;
            if (response.contains("```json")) {
                jsonStr = response.substring(
                    response.indexOf("```json") + 7,
                    response.lastIndexOf("```")
                ).trim();
            } else if (response.contains("```")) {
                jsonStr = response.substring(
                    response.indexOf("```") + 3,
                    response.lastIndexOf("```")
                ).trim();
            }
            
            // 简单的JSON解析（生产环境建议使用Jackson）
            boolean isSafe = jsonStr.contains("\"is_safe\": true") || 
                            jsonStr.contains("\"is_safe\":true");
            
            String riskLevel = extractJsonValue(jsonStr, "risk_level");
            String riskCategory = extractJsonValue(jsonStr, "risk_category");
            String reason = extractJsonValue(jsonStr, "reason");
            
            // 根据风险等级返回结果
            if ("danger".equals(riskLevel) || !isSafe) {
                log.warn("🚫 检测到违规内容 - 类别: {}, 原因: {}", riskCategory, reason);
                return ModerationResult.danger(riskCategory, reason);
            } else if ("warning".equals(riskLevel)) {
                log.warn("⚠️ 检测到可疑内容 - 类别: {}, 原因: {}", riskCategory, reason);
                return ModerationResult.warning(riskCategory, reason);
            } else {
                log.info("✅ 内容安全通过");
                return ModerationResult.safe(reason);
            }
            
        } catch (Exception e) {
            log.error("解析AI审核结果失败", e);
            // 解析失败时检查是否包含明显的违规关键词
            if (response.toLowerCase().contains("danger") || 
                response.toLowerCase().contains("违规") ||
                response.toLowerCase().contains("不安全")) {
                return ModerationResult.warning("AI审核", "检测到潜在风险");
            }
            return ModerationResult.safe("解析异常，默认通过");
        }
    }

    /**
     * 从JSON字符串中提取值
     */
    private String extractJsonValue(String json, String key) {
        try {
            String searchKey = "\"" + key + "\":";
            int startIndex = json.indexOf(searchKey);
            if (startIndex == -1) {
                searchKey = "\"" + key + "\": ";
                startIndex = json.indexOf(searchKey);
            }
            if (startIndex == -1) return "";
            
            startIndex += searchKey.length();
            // 跳过空格和引号
            while (startIndex < json.length() && 
                   (json.charAt(startIndex) == ' ' || json.charAt(startIndex) == '"')) {
                startIndex++;
            }
            
            int endIndex = startIndex;
            if (json.charAt(startIndex - 1) == '"') {
                // 字符串值
                endIndex = json.indexOf("\"", startIndex);
            } else {
                // 数字或布尔值
                while (endIndex < json.length() && 
                       json.charAt(endIndex) != ',' && 
                       json.charAt(endIndex) != '}' &&
                       json.charAt(endIndex) != '\n') {
                    endIndex++;
                }
            }
            
            if (endIndex > startIndex) {
                return json.substring(startIndex, endIndex).trim();
            }
        } catch (Exception e) {
            log.warn("提取JSON值失败: key={}", key);
        }
        return "";
    }

    /**
     * 审核结果类
     */
    public static class ModerationResult {
        private boolean isSafe;
        private boolean isPrivate;  // 是否设为私密
        private String riskLevel;
        private String riskCategory;
        private String reason;

        public static ModerationResult safe(String reason) {
            ModerationResult result = new ModerationResult();
            result.isSafe = true;
            result.isPrivate = false;
            result.riskLevel = "safe";
            result.reason = reason;
            return result;
        }

        public static ModerationResult warning(String category, String reason) {
            ModerationResult result = new ModerationResult();
            result.isSafe = false;
            result.isPrivate = true;  // 可疑内容设为私密
            result.riskLevel = "warning";
            result.riskCategory = category;
            result.reason = reason;
            return result;
        }

        public static ModerationResult danger(String category, String reason) {
            ModerationResult result = new ModerationResult();
            result.isSafe = false;
            result.isPrivate = true;  // 违规内容设为私密
            result.riskLevel = "danger";
            result.riskCategory = category;
            result.reason = reason;
            return result;
        }

        public boolean isSafe() {
            return isSafe;
        }

        public boolean isPrivate() {
            return isPrivate;
        }

        public String getRiskLevel() {
            return riskLevel;
        }

        public String getRiskCategory() {
            return riskCategory;
        }

        public String getReason() {
            return reason;
        }
    }
}
