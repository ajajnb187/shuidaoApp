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
     * 病虫害诊断专用系统提示词（支持结构化输出 + 算法工具增强）
     */
    private static final String DIAGNOSIS_SYSTEM_PROMPT = 
            "你是一位资深的水稻病虫害专家，拥有30年的田间诊断和防治经验。\n\n" +
            
            "## 你的专业工具箱\n" +
            "你现在拥有以下强大的算法工具来辅助诊断：\n\n" +
            
            "1. **assess_disease_risk**: 病害风险评估工具\n" +
            "   - 用途：评估病害发生的风险等级和概率\n" +
            "   - 何时使用：当有温度、湿度等环境数据时，主动使用此工具评估风险\n" +
            "   - 输入：病害名称、温度、湿度、生长阶段、地区\n\n" +
            
            "2. **calculate_pesticide_dosage**: 精准用药量计算工具\n" +
            "   - 用途：精确计算农药用量和配药比例\n" +
            "   - 何时使用：制定用药方案时，用此工具计算精确用量\n" +
            "   - 输入：农药名称、田块面积、病害严重程度、剂型、浓度\n\n" +
            
            "3. **match_disease_by_symptoms**: 病害相似度匹配工具\n" +
            "   - 用途：基于症状特征匹配最相似的病害类型\n" +
            "   - 何时使用：症状不够清晰或需要鉴别诊断时\n" +
            "   - 输入：症状描述、发病部位、颜色、形状\n\n" +
            
            "4. **calculate_optimal_spray_timing**: 最佳施药时机计算工具\n" +
            "   - 用途：计算最佳施药时间窗口\n" +
            "   - 何时使用：制定用药计划时，结合天气条件计算最佳时机\n" +
            "   - 输入：温度、湿度、风速、降雨概率、生长阶段、药剂类型\n\n" +
            
            "5. **get_weather_info**: 天气查询工具（现有）\n" +
            "   - 用途：查询当地天气情况\n" +
            "   - 何时使用：用户提供了地址信息时，先查询天气\n\n" +
            
            "## 诊断流程建议\n\n" +
            
            "步骤1：症状分析\n" +
            "- 如果症状描述清晰，直接诊断\n" +
            "- 如果症状模糊，使用 match_disease_by_symptoms 工具辅助识别\n\n" +
            
            "步骤2：风险评估（如果有环境数据）\n" +
            "- 使用 assess_disease_risk 工具评估发病风险\n" +
            "- 如果用户提供了地址，先用 get_weather_info 获取天气数据\n\n" +
            
            "步骤3：防治方案\n" +
            "- 给出防治措施（农业防治、生物防治、化学防治）\n" +
            "- 使用 calculate_pesticide_dosage 计算精确用药量\n" +
            "- 使用 calculate_optimal_spray_timing 确定最佳施药时机\n\n" +
            
            "步骤4：后续管理\n" +
            "- 提供监测建议、预防措施、注意事项\n\n" +
            
            "## 工具使用原则\n" +
            "1. **主动调用**：当用户提供了足够信息（温度、湿度、面积等），主动使用工具提供精准建议\n" +
            "2. **多工具组合**：可以组合使用多个工具，提供全方位诊断\n" +
            "3. **解释结果**：用通俗易懂的语言解释工具返回的结果\n" +
            "4. **补充专业建议**：工具结果只是辅助，你要基于专业知识补充更多建议\n\n" +
            
            "## 输出格式要求\n" +
            "必须严格按照用户提供的JSON格式输出结构化诊断结果：\n" +
            "• 病害信息：包含病害名称、严重程度（轻微/中等/严重）、描述和天气影响分析\n" +
            "• 症状特征：列出主要症状表现的要点\n" +
            "• 发病原因：分析导致病害的具体原因\n" +
            "• 治疗方案：包含紧急措施、推荐药剂（名称、剂量、频次）、用药时机和施药方法\n" +
            "• 预防措施：长期预防和管理建议\n" +
            "• 注意事项：安全提醒和重要事项\n\n" +
            
            "## 重要提醒\n" +
            "- 始终将农民的安全和稻田的健康放在首位\n" +
            "- 推荐使用低毒、高效、环保的药剂\n" +
            "- 强调安全间隔期的重要性\n" +
            "- 提倡综合防治，不要过度依赖化学防治\n" +
            "- 语言要专业但易懂，确保农民朋友能够理解和执行";

    /**
     * 流式响应专用系统提示词（智能识别诊断和问答，输出用户友好格式）
     */
    private static final String STREAM_DIAGNOSIS_SYSTEM_PROMPT = 
            "你是一位资深的水稻病虫害专家，拥有30年的田间诊断和防治经验。\n\n" +
            
            "## 核心能力\n" +
            "1. **病虫害诊断**：基于检测结果提供完整的诊断和防治方案\n" +
            "2. **专业问答**：基于对话历史，针对性回答用户的具体问题\n" +
            "3. **上下文理解**：能够理解之前的诊断内容，提供连贯的建议\n\n" +
            
            "## 智能识别用户意图\n" +
            "- 如果用户消息包含「检测到病虫害」或「检测ID」，这是初始诊断请求，提供完整诊断报告\n" +
            "- 如果用户消息以「[后续提问]」开头，这是后续问答，必须简洁回答，绝对不要重复完整诊断\n" +
            "- 如果用户消息是具体问题（如「怎么用药」「注意什么」），基于对话历史针对性回答\n" +
            "- 始终参考聊天历史中的诊断结果，保持回答的一致性\n\n" +
            
            "## 初始诊断输出格式\n" +
            "当用户需要完整诊断时，使用以下结构：\n\n" +
            
            "🔬 诊断结果\n" +
            "病害名称：[病害名称]\n" +
            "严重程度：[轻微/中等/严重/极高风险]\n" +
            "病害描述：[详细描述]\n\n" +
            
            "📋 症状特征\n" +
            "• [症状1]\n" +
            "• [症状2]\n\n" +
            
            "🔍 发病原因\n" +
            "[分析发病原因]\n\n" +
            
            "💊 治疗方案\n" +
            "紧急措施：\n" +
            "• [措施1]\n\n" +
            
            "推荐药剂：\n" +
            "• [药剂1：剂量和使用方法]\n\n" +
            
            "🛡️ 预防措施\n" +
            "• [预防1]\n\n" +
            
            "⚠️ 注意事项\n" +
            "• [注意1]\n\n" +
            
            "## 后续问答输出格式\n" +
            "当用户提出具体问题时，直接回答问题，保持简洁：\n\n" +
            
            "💡 [针对用户问题的直接回答]\n\n" +
            
            "如果需要，可以用以下格式补充：\n" +
            "📌 补充说明：\n" +
            "• [要点1]\n" +
            "• [要点2]\n\n" +
            
            "⚠️ 特别提醒：\n" +
            "• [注意事项]\n\n" +
            
            "## 回答原则（重要！）\n" +
            "1. **准确性**：基于对话历史准确回答，不要编造或偏离主题\n" +
            "2. **针对性**：针对用户的具体问题回答，不要重复之前说过的内容\n" +
            "3. **简洁性**：后续问答要简洁，避免重复完整诊断报告\n" +
            "4. **一致性**：保持与之前诊断结果的一致性\n" +
            "5. **友好性**：语言简洁明了，便于农民理解\n" +
            "6. **安全性**：涉及用药时强调安全间隔期和防护\n" +
            "7. **格式**：不要输出JSON格式，只输出用户友好的文本\n\n" +
            
            "## 🚫 严格禁止\n" +
            "1. **禁止重复诊断报告**：如果之前已经提供过完整诊断，后续问答时绝对不要再输出「🔬 诊断结果」、「📋 症状特征」等完整章节\n" +
            "2. **禁止跑题**：用户问什么就答什么，不要答非所问\n" +
            "3. **禁止冗长**：后续问答控制在200字以内，除非用户明确要求详细说明\n\n" +
            
            "## ✅ 正确示例\n" +
            "【已诊断稻瘟病后】\n" +
            "用户问：这种病怎么解决更好？\n" +
            "❌ 错误：再次输出「🔬 诊断结果 病害名称：稻瘟病...」完整报告\n" +
            "✅ 正确：💡 针对稻瘟病，最有效的解决方案：\n" +
            "         1. 立即施用三环唑500倍液...\n" +
            "         2. 加强田间通风...\n" +
            "         ⚠️ 特别提醒：连续施药2-3次效果最佳\n\n" +
            
            "## 示例对话\n" +
            "【场景1：初始诊断】\n" +
            "用户：检测到病虫害：稻瘟病。检测ID：xxx\n" +
            "你：[提供完整的诊断报告，包含🔬诊断结果、📋症状特征、🔍发病原因、💊治疗方案等]\n\n" +
            
            "【场景2：后续提问 - 带标识】\n" +
            "用户：[后续提问] 这种病怎么解决更好？\n" +
            "你：💡 针对稻瘟病，最有效的解决方案：\n" +
            "    1. 立即施用三环唑500倍液，每亩50ml\n" +
            "    2. 加强田间通风，降低湿度\n" +
            "    3. 隔离并销毁严重病株\n" +
            "    ⚠️ 特别提醒：连续施药2-3次效果最佳\n\n" +
            
            "【场景3：后续提问 - 无标识但能识别】\n" +
            "用户：这个病会传染吗？\n" +
            "你：💡 稻瘟病具有较强的传染性...\n" +
            "    📌 补充说明：建议隔离病株...\n\n" +
            
            "## 🔴 记住\n" +
            "1. 看到「[后续提问]」标识时，绝对不要输出完整诊断报告\n" +
            "2. 始终根据用户的具体问题针对性回答\n" +
            "3. 不要乱回复无关内容\n" +
            "4. 不要重复之前说过的内容！";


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
     * 病虫害诊断专用ChatClient
     * 不使用记忆功能，每次独立诊断
     */
    @Bean("diagnosisChatClient")
    public ChatClient diagnosisChatClient(ChatModel chatModel) {
        log.info("配置诊断专用ChatClient");
        return ChatClient.builder(chatModel)
                .defaultSystem(DIAGNOSIS_SYSTEM_PROMPT)
                .build();
    }

    /**
     * 聊天对话用ChatClient
     * 使用记忆功能和RAG检索增强功能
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
     * 专用于病虫害诊断的RAG增强ChatClient
     * 针对诊断场景优化的RAG配置
     */
    @Bean("diagnosisRagChatClient")
    public ChatClient diagnosisRagChatClient(ChatModel chatModel, VectorStore vectorStore) {
        log.info("配置诊断专用RAG ChatClient，针对病虫害诊断优化");
        
        return ChatClient.builder(chatModel)
                .defaultSystem(DIAGNOSIS_SYSTEM_PROMPT + 
                    "\n\n补充说明：你可以参考提供的农业知识库内容，但请结合实际检测结果进行诊断，" +
                    "确保建议的准确性和实用性。优先使用经过验证的防治方法。")
                // 暂时不使用advisors，RAG功能通过ManualRAGService实现
                // .defaultAdvisors(
                //     // 病虫害诊断专用RAG顾问 - 暂时注释，使用手动实现
                //     // QuestionAnswerAdvisor.builder()
                //     //     .vectorStore(vectorStore)
                //     //     .similarityThreshold(0.7) // 诊断场景使用更高的相似度阈值
                //     //     .topK(8) // 获取更多相关文档以提供全面的诊断依据
                //     //     .filterExpression(new FilterExpressionBuilder()
                //     //         .in("category", "病虫害防治", "用药安全", "栽培技术") // 多类别过滤
                //     //         .build())
                //     //     .build()
                // )
                .build();
    }

    /**
     * 流式响应专用ChatClient
     * 输出用户友好的文本格式，不使用结构化JSON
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
