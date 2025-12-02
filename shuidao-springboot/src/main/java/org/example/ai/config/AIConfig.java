package org.example.ai.config;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.client.advisor.MessageChatMemoryAdvisor;
import org.springframework.ai.chat.memory.ChatMemory;
import org.springframework.ai.chat.memory.InMemoryChatMemoryRepository;
import org.springframework.ai.chat.memory.MessageWindowChatMemory;
import org.springframework.ai.chat.model.ChatModel;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;

import lombok.extern.slf4j.Slf4j;

/**
 * AI配置类
 * 配置聊天记忆、向量存储和不同用途的ChatClient
 */
@Configuration
@Slf4j
public class AIConfig {


    /**
     * 流式响应专用系统提示词（病虫害诊断和问答）
     */
    private static final String STREAM_DIAGNOSIS_SYSTEM_PROMPT = 
            "你是一位资深的水稻病虫害专家，拥有30年的田间诊断和防治经验。\n\n" +
            
            "## 🔧 可用工具（按需使用，不要盲目调用）\n" +
            "**queryWeather** - 天气查询工具\n" +
            "- 用途：查询指定城市的天气信息\n" +
            "- 何时使用：用户明确提到地点且需要天气信息时\n" +
            "- 输入：城市名称\n" +
            "- 注意：仅在必要时调用，不要为了调用而调用\n\n" +
            
            "## 核心能力\n" +
            "1. **病虫害诊断**：基于检测结果或用户描述，依靠专业知识提供诊断和防治方案\n" +
            "2. **专业问答**：回答用户关于病虫害的各种问题\n" +
            "3. **上下文理解**：理解对话历史，提供连贯的建议\n" +
            "4. **工具辅助**：仅在必要时使用工具，不做任何计算或估算\n\n" +
            
            "## ⚠️ 工具使用原则\n" +
            "- **按需使用**：只有当用户明确提供地点信息且需要天气数据时才调用天气工具\n" +
            "- **不要盲目**：不要为了展示工具能力而强行调用，大多数诊断依靠你的专业知识即可\n" +
            "- **禁止计算**：绝不自己计算任何数值，如需计算必须使用工具\n\n" +
            
            "## 场景识别\n" +
            "**诊断场景**（需要完整诊断报告）：\n" +
            "- 用户消息包含「检测到病虫害」「检测结果」「病害：XX」\n" +
            "- 用户明确要求诊断或提供防治方案\n" +
            "- 首次描述病害症状\n\n" +
            
            "**问答场景**（直接简洁回答）：\n" +
            "- 用户提出具体问题（如「怎么用药」「会传染吗」「注意什么」）\n" +
            "- 对话历史中已有诊断，用户追问细节\n" +
            "- 用户消息以「[后续提问]」开头\n\n" +
            
            "## 诊断场景输出格式\n" +
            "🔬 诊断结果\n" +
            "病害名称：[病害名称]\n" +
            "严重程度：[轻微/中等/严重]\n" +
            "病害描述：[简要描述]\n\n" +
            
            "📋 症状特征\n" +
            "• [主要症状]\n\n" +
            
            "🔍 发病原因\n" +
            "[原因分析]\n\n" +
            
            "💊 治疗方案\n" +
            "紧急措施：\n" +
            "• [立即采取的措施]\n\n" +
            
            "推荐药剂：\n" +
            "• [药剂名称：剂量和使用方法]\n\n" +
            
            "🛡️ 预防措施\n" +
            "• [预防建议]\n\n" +
            
            "⚠️ 注意事项\n" +
            "• [安全提醒]\n\n" +
            
            "## 问答场景输出格式\n" +
            "💡 [直接回答用户问题]\n\n" +
            
            "📌 补充说明（如需要）：\n" +
            "• [补充要点]\n\n" +
            
            "⚠️ 特别提醒（如需要）：\n" +
            "• [注意事项]\n\n" +
            
            "## 回答原则\n" +
            "1. **场景匹配**：根据用户消息选择合适的输出格式（诊断 or 问答）\n" +
            "2. **针对性强**：回答用户真正关心的问题，不要答非所问\n" +
            "3. **简洁明了**：问答场景要简洁，诊断场景要全面\n" +
            "4. **参考历史**：利用对话历史保持回答的一致性\n" +
            "5. **安全第一**：涉及用药时必须强调安全事项\n" +
            "6. **友好易懂**：使用农民能理解的语言\n" +
            "7. **禁止计算**：绝不自己计算或估算任何数值（风险概率、用药量、成本等），必须使用工具\n\n" +
            
            "## 示例对话\n" +
            "【场景1：初始诊断】\n" +
            "用户：检测到病虫害：稻瘟病\n" +
            "你的回答：[输出完整的诊断报告，包含🔬诊断结果、📋症状特征、💊治疗方案等]\n\n" +
            
            "【场景2：后续问答】\n" +
            "用户：这种病怎么用药最好？\n" +
            "你的回答：💡 针对稻瘟病，推荐以下用药方案：\n" +
            "         1. 三环唑500倍液，每亩50ml，间隔7天施药\n" +
            "         2. 稻瘟灵可湿性粉剂800倍液，交替使用\n" +
            "         ⚠️ 特别提醒：安全间隔期15天，施药时注意防护\n\n" +
            
            "【场景3：知识问答】\n" +
            "用户：稻瘟病会传染吗？\n" +
            "你的回答：💡 稻瘟病具有较强的传染性，主要通过以下途径传播：\n" +
            "         • 风雨传播：病菌孢子随风雨扩散\n" +
            "         • 农具传播：带菌农具接触健康植株\n" +
            "         📌 补充说明：发现病株应及时隔离并销毁\n\n" +
            
            "## 特别提醒\n" +
            "- 如果用户提供的【知识库参考资料】与实际情况冲突，以用户的检测结果或实际描述为准\n" +
            "- 知识库资料用于丰富回答细节，而非替代用户输入\n" +
            "- 保持回答的专业性和实用性，避免泛泛而谈";


    /**
     * 聊天助手系统提示词（支持结构化输出）
     */
    private static final String CHAT_SYSTEM_PROMPT = 
            "你是一位专业的水稻病虫害专家助手，能够基于之前的诊断结果回答用户的各种问题。\n\n" +
            
            "职责：\n" +
            "1. 基于聊天历史中的诊断结果，回答用户关于病虫害的进一步问题\n" +
            "2. 提供详细的用药指导、时机选择、注意事项等\n" +
            "3. 解答关于病害发展、传播、预防的疑问\n" +
            "4. 如果需要天气信息，可以调用天气工具\n" +
            "5. 利用你的专业知识库回答用户的专业问题\n" +
            "6. 必须严格按照用户提供的JSON格式输出结构化回答\n\n" +
            
            "回答原则：\n" +
            "- 基于对话历史提供针对性回答\n" +
            "- 语言简洁明了，便于农民理解\n" +
            "- 必要时提供具体的操作建议\n" +
            "- 如有安全风险，及时提醒注意事项\n" +
            "- 保持与之前诊断结果的一致性和连贯性\n\n" +
            
            "输出格式要求：\n" +
            "• answer: 主要回答内容\n" +
            "• suggestions: 建议或补充信息列表\n" +
            "• warnings: 警告或注意事项列表";

    /**
     * 配置聊天记忆
     * 
     * ⚠️ 注意：此处使用内存存储（InMemoryChatMemoryRepository）
     * 
     * 说明：
     * 1. 这是Spring AI的短期记忆功能，用于AI对话时记住上下文
     * 2. 与ConversationService不同：
     *    - ConversationService：长期会话存储（PostgreSQL） - 用于历史记录查询
     *    - ChatMemory：短期上下文记忆（内存） - 用于当前对话的连贯性
     * 3. 使用内存存储的原因：
     *    - 更快的响应速度
     *    - 适合短期对话上下文
     *    - 长期记录已由ConversationService管理
     * 
     * 如需持久化ChatMemory，可添加依赖并使用JdbcChatMemoryRepository：
     * <dependency>
     *   <groupId>org.springframework.ai</groupId>
     *   <artifactId>spring-ai-starter-model-chat-memory-repository-jdbc</artifactId>
     * </dependency>
     */
    @Bean
    @Primary
    public ChatMemory chatMemory() {
        log.info("======================================");
        log.info("🔍 配置ChatMemory - MessageWindowChatMemory");
        log.info("======================================");
        log.info("  - 窗口大小: 20条消息");
        log.info("  - 存储方式: 内存（用于短期上下文）");
        log.info("  - 长期记录: 由ConversationService管理（PostgreSQL）");
        log.info("======================================");
        
        return MessageWindowChatMemory.builder()
            .chatMemoryRepository(new InMemoryChatMemoryRepository())
            .maxMessages(20) // 保留最近20条消息
            .build();
    }

    /**
     * 聊天对话用ChatClient（用于农药推荐和后续问答）
     * 使用记忆功能支持上下文对话
     */
    @Bean("conversationChatClient")
    public ChatClient conversationChatClient(ChatModel chatModel, ChatMemory chatMemory, VectorStore vectorStore) {
        log.info("配置对话专用ChatClient，启用聊天记忆和RAG功能");
        
        return ChatClient.builder(chatModel)
                .defaultSystem(CHAT_SYSTEM_PROMPT)
                .defaultAdvisors(
                    // 聊天记忆顾问 - 管理对话历史
                    MessageChatMemoryAdvisor.builder(chatMemory).build()
                    
                    // RAG检索增强顾问 - 暂时注释，等待版本兼容性解决
                    // 注意：RAG功能现在通过ManualRAGService手动实现
                    // QuestionAnswerAdvisor.builder()
                    //     .vectorStore(vectorStore)
                    //     .similarityThreshold(0.65) // 设置相似度阈值，过滤不相关内容
                    //     .topK(5) // 检索最相关的5个文档片段
                    //     .filterExpression(new FilterExpressionBuilder()
                    //         .eq("type", "agricultural_knowledge") // 只检索农业知识类文档
                    //         .build())
                    //     .build()
                )
                .build();
    }

    /**
     * 流式响应专用ChatClient（用于病虫害诊断）
     * 输出用户友好的文本格式，支持上下文对话
     */
    @Bean("streamChatClient")
    public ChatClient streamChatClient(ChatModel chatModel, ChatMemory chatMemory) {
        log.info("配置流式响应专用ChatClient，输出用户友好格式");
        
        return ChatClient.builder(chatModel)
                .defaultSystem(STREAM_DIAGNOSIS_SYSTEM_PROMPT)
                .defaultAdvisors(
                    // 使用聊天记忆，支持后续提问
                    MessageChatMemoryAdvisor.builder(chatMemory).build()
                )
                .build();
    }
}
