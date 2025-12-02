package org.example.ai.service;

import java.util.ArrayList;
import java.util.List;

import org.example.ai.dto.PostGenerateRequest;
import org.example.ai.dto.PostGenerateResponse;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import lombok.extern.slf4j.Slf4j;

/**
 * AI帖子生成服务 - 简化版，一次AI调用搞定所有需求
 */
@Slf4j
@Service
public class AIPostGeneratorService {

    private final ChatClient streamChatClient;
    private final ObjectMapper objectMapper = new ObjectMapper();

    public AIPostGeneratorService(@Qualifier("streamChatClient") ChatClient streamChatClient) {
        this.streamChatClient = streamChatClient;
    }

    /**
     * AI生成帖子内容 - 一次调用搞定所有需求
     */
    public PostGenerateResponse generatePost(PostGenerateRequest request) {
        log.info("🤖 开始AI生成帖子，病害: {}, 类型: {}", request.getDiseases(), request.getPreferredType());

        try {
            // 构建完整的提示词，让AI一次性生成所有内容
            String prompt = buildCompletePrompt(request);

            // 调用AI生成
            String aiResponse = streamChatClient
                    .prompt()
                    .user(prompt)
                    .call()
                    .content();

            log.info("🤖 AI原始响应: {}", aiResponse);

            // 解析AI响应并构建返回对象
            PostGenerateResponse response = parseAIResponse(aiResponse, request);

            log.info("✅ AI生成完成，标题: {}, 内容选项数: {}", response.getTitle(), response.getContentOptions().size());
            return response;

        } catch (Exception e) {
            log.error("❌ AI生成失败: {}", e.getMessage(), e);
            // 返回备用内容
            return createFallbackResponse(request);
        }
    }

    /**
     * 构建完整的AI提示词
     */
    private String buildCompletePrompt(PostGenerateRequest request) {
        String diseases = String.join(", ", request.getDiseases());
        String preferredType = request.getPreferredType();

        return String.format("""
            你是一个专业的农业AI助手。请根据以下水稻病虫害检测结果，为农民生成一个完整的社区帖子。
            
            检测结果：%s
            原始检测信息：%s
            用户偏好类型：%s
            
            请按照以下JSON格式返回结果：
            {
              "recommendedType": "推荐的帖子类型（question/experience/discussion/news）",
              "title": "帖子标题（10-20字，农民视角，朴实语言）",
              "contentOptions": [
                {
                  "style": "AI推荐",
                  "content": "详细的帖子内容（80-150字，农民视角，体现担心和求助心理）"
                },
                {
                  "style": "简洁",
                  "content": "简洁的帖子内容（50-80字，突出重点）"
                }
              ]
            }
            
            要求：
            1. 如果用户指定了偏好类型，就使用该类型；否则根据病害情况智能推荐
            2. 帖子类型说明：
               - question: 求助提问（适合不确定如何处理的情况）
               - experience: 经验分享（适合有处理经验想分享的情况）
               - discussion: 讨论交流（适合想听取多方意见的情况）
               - news: 预警通知（适合严重或紧急的情况）
            3. 标题要简洁明了，体现病害关键信息，符合对应类型的语气
            4. 内容要站在农民角度，用朴实真诚的语言，可以适当表达情感
            5. 不要使用过于专业的术语
            6. 严格按照JSON格式返回，不要添加其他文字
            """, diseases, request.getDetectionResult(), preferredType != null ? preferredType : "未指定");
    }

    /**
     * 解析AI响应
     */
    private PostGenerateResponse parseAIResponse(String aiResponse, PostGenerateRequest request) {
        try {
            // 尝试解析JSON
            JsonNode jsonNode = objectMapper.readTree(aiResponse);

            PostGenerateResponse response = new PostGenerateResponse();

            // 解析推荐类型
            String recommendedType = jsonNode.get("recommendedType").asText();
            if (!recommendedType.matches("question|experience|discussion|news")) {
                recommendedType = request.getPreferredType() != null ? request.getPreferredType() : "question";
            }
            response.setRecommendedType(recommendedType);

            // 解析标题
            String title = jsonNode.get("title").asText();
            if (title.isEmpty()) {
                title = "水稻病虫害求助";
            }
            response.setTitle(title);

            // 解析内容选项
            List<PostGenerateResponse.ContentOption> options = new ArrayList<>();
            JsonNode contentOptionsNode = jsonNode.get("contentOptions");

            if (contentOptionsNode != null && contentOptionsNode.isArray()) {
                for (JsonNode optionNode : contentOptionsNode) {
                    PostGenerateResponse.ContentOption option = new PostGenerateResponse.ContentOption();
                    option.setStyle(optionNode.get("style").asText());
                    option.setContent(optionNode.get("content").asText());
                    options.add(option);
                }
            }

            // 如果没有解析到内容选项，创建默认的
            if (options.isEmpty()) {
                options.add(createDefaultContentOption("AI推荐", request, recommendedType));
                options.add(createDefaultContentOption("简洁", request, recommendedType));
            }

            response.setContentOptions(options);
            return response;

        } catch (Exception e) {
            log.warn("⚠️ AI响应解析失败，使用备用解析: {}", e.getMessage());
            return parseAIResponseFallback(aiResponse, request);
        }
    }

    /**
     * 备用解析方法（当JSON解析失败时）
     */
    private PostGenerateResponse parseAIResponseFallback(String aiResponse, PostGenerateRequest request) {
        PostGenerateResponse response = new PostGenerateResponse();

        // 使用用户偏好类型或默认类型
        String recommendedType = request.getPreferredType() != null ? request.getPreferredType() : "question";
        response.setRecommendedType(recommendedType);

        // 从AI响应中提取标题（简单的文本处理）
        String title = extractTitleFromResponse(aiResponse);
        if (title.isEmpty()) {
            title = "水稻病虫害求助";
        }
        response.setTitle(title);

        // 创建内容选项
        List<PostGenerateResponse.ContentOption> options = new ArrayList<>();

        // AI推荐选项（使用AI响应的前150字）
        PostGenerateResponse.ContentOption aiOption = new PostGenerateResponse.ContentOption();
        aiOption.setStyle("AI推荐");
        String aiContent = aiResponse.length() > 150 ? aiResponse.substring(0, 150) + "..." : aiResponse;
        aiOption.setContent(aiContent);
        options.add(aiOption);

        // 简洁选项
        options.add(createDefaultContentOption("简洁", request, recommendedType));

        response.setContentOptions(options);
        return response;
    }

    /**
     * 从AI响应中提取标题
     */
    private String extractTitleFromResponse(String response) {
        // 简单的标题提取逻辑
        String[] lines = response.split("\n");
        for (String line : lines) {
            line = line.trim();
            if (line.length() > 5 && line.length() < 30 && !line.contains("：") && !line.contains(":")) {
                return line;
            }
        }
        return "";
    }

    /**
     * 创建默认内容选项
     */
    private PostGenerateResponse.ContentOption createDefaultContentOption(String style, PostGenerateRequest request, String postType) {
        String diseases = String.join(", ", request.getDiseases());

        String content = switch (postType) {
            case "question" -> "我的水稻出现了" + diseases + "，请问有经验的朋友能指导一下怎么处理吗？";
            case "experience" -> "今天检测发现水稻有" + diseases + "，准备按AI建议处理，后续分享效果。";
            case "discussion" -> "关于" + diseases + "的问题，想听听大家的看法和建议。";
            case "news" -> "提醒大家注意" + diseases + "，及时防治。";
            default -> "水稻出现" + diseases + "，求助大家。";
        };

        PostGenerateResponse.ContentOption option = new PostGenerateResponse.ContentOption();
        option.setStyle(style);
        option.setContent(content);
        return option;
    }

    /**
     * 创建备用响应（当AI调用完全失败时）
     */
    private PostGenerateResponse createFallbackResponse(PostGenerateRequest request) {
        PostGenerateResponse response = new PostGenerateResponse();

        String recommendedType = request.getPreferredType() != null ? request.getPreferredType() : "question";
        response.setRecommendedType(recommendedType);
        response.setTitle("水稻病虫害求助");

        List<PostGenerateResponse.ContentOption> options = new ArrayList<>();
        options.add(createDefaultContentOption("AI推荐", request, recommendedType));
        options.add(createDefaultContentOption("简洁", request, recommendedType));
        response.setContentOptions(options);

        return response;
    }
}