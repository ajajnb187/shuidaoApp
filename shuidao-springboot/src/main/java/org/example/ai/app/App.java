package org.example.ai.app;

import org.example.ai.dto.DiagnosisResponse;
import org.example.ai.service.rag.ManualRAGService;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.memory.ChatMemory;
import org.springframework.ai.chat.model.ChatResponse;
import org.springframework.ai.converter.BeanOutputConverter;
import org.springframework.ai.tool.ToolCallbackProvider;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;


/**
 * AI病虫害诊断应用类
 * 支持病虫害诊断和上下文聊天对话
 */
@Component
@Slf4j
public class App {

    // 诊断专用ChatClient（不带记忆）
    private final ChatClient diagnosisChatClient;
    
    // 对话专用ChatClient（带记忆和RAG）
    private final ChatClient conversationChatClient;
    
    // 病虫害诊断专用RAG ChatClient（带RAG增强）
    private final ChatClient diagnosisRagChatClient;
    
    // 流式响应专用ChatClient（输出用户友好文本）
    private final ChatClient streamChatClient;
    
    // 聊天记忆管理
    private final ChatMemory chatMemory;
    
    // 结构化输出转换器
    private final BeanOutputConverter<DiagnosisResponse> diagnosisConverter;
    private final BeanOutputConverter<org.example.ai.dto.ChatResponse> chatConverter;

    // 手动RAG服务
    private final ManualRAGService manualRAGService;

    /**
     * 注入MCP服务的工具回调提供者
     * 
     * ToolCallbackProvider是Spring AI提供的接口，用于注册和管理AI可调用的工具
     * 
     * Spring Boot会自动扫描并注入所有配置的MCP服务，无需手动创建Bean
     * 它通过application.yml中的mcp.client配置找到并连接MCP服务
     */
    @Resource
    private ToolCallbackProvider toolCallbackProvider;

    /**
     * 构造函数，注入配置的ChatClient实例
     */
    public App(@Qualifier("diagnosisChatClient") ChatClient diagnosisChatClient,
               @Qualifier("conversationChatClient") ChatClient conversationChatClient,
               @Qualifier("diagnosisRagChatClient") ChatClient diagnosisRagChatClient,
               @Qualifier("streamChatClient") ChatClient streamChatClient,
               ChatMemory chatMemory,
               ManualRAGService manualRAGService) {
        this.diagnosisChatClient = diagnosisChatClient;
        this.conversationChatClient = conversationChatClient;
        this.diagnosisRagChatClient = diagnosisRagChatClient;
        this.streamChatClient = streamChatClient;
        this.chatMemory = chatMemory;
        this.manualRAGService = manualRAGService;
        
        // 初始化结构化输出转换器
        this.diagnosisConverter = new BeanOutputConverter<>(DiagnosisResponse.class);
        this.chatConverter = new BeanOutputConverter<>(org.example.ai.dto.ChatResponse.class);
        
        log.info("AI应用初始化完成 - 诊断、对话、流式和RAG增强ChatClient已配置，结构化输出转换器已初始化");
    }



    // =================== 流式响应方法 ===================

    /**
     * 病虫害诊断和防治方案生成（真正的流式响应，带记忆模式）
     * 
     * @param message 病虫害检测结果信息
     * @param conversationId 会话ID，用于保存诊断结果到记忆中
     * @return Flux流式响应，每个chunk为SSE格式的String
     */
    public reactor.core.publisher.Flux<String> diagnosisAndTreatmentStream(String message, String conversationId) {
        log.info("开始AI病虫害流式诊断，会话ID: {}, 输入信息: {}", conversationId, message);
        
        return reactor.core.publisher.Flux.create(fluxSink -> {
            try {
                // 发送开始消息（不添加"data: "前缀，Spring WebFlux会自动添加）
                fluxSink.next("{\"type\":\"start\",\"content\":\"🤖 AI专家开始分析...\"}");
                
                // 发送进度消息
                fluxSink.next("{\"type\":\"progress\",\"content\":\"📋 正在分析病虫害特征...\"}");
                
                // 使用流式专用ChatClient（输出用户友好文本），带记忆功能
                streamChatClient
                        .prompt()
                        .user(message)
                        .toolCallbacks(toolCallbackProvider)
                        .advisors(advisor -> advisor.param(ChatMemory.CONVERSATION_ID, conversationId))
                        .stream()
                        .chatResponse()
                        .subscribe(
                            chatResponse -> {
                                // 每个chunk到达时立即发送
                                String content = chatResponse.getResult().getOutput().getText();
                                if (content != null && !content.isEmpty()) {
                                    try {
                                        // 转义JSON中的特殊字符
                                        String escapedContent = content
                                            .replace("\\", "\\\\")
                                            .replace("\"", "\\\"")
                                            .replace("\n", "\\n")
                                            .replace("\r", "\\r")
                                            .replace("\t", "\\t");
                                        
                                        String jsonData = String.format("{\"type\":\"delta\",\"content\":\"%s\"}", escapedContent);
                                        fluxSink.next(jsonData);
                                        log.debug("发送AI流式chunk，长度: {}", content.length());
                                    } catch (Exception e) {
                                        log.error("发送流式chunk异常", e);
                                    }
                                }
                            },
                            error -> {
                                log.error("AI流式诊断异常，会话ID: {}", conversationId, error);
                                String errorMsg = error.getMessage() != null ? error.getMessage() : "AI诊断服务异常";
                                fluxSink.next("{\"type\":\"error\",\"content\":\"❌ " + errorMsg + "\"}");
                                fluxSink.error(error);
                            },
                            () -> {
                                // 完成时发送完成消息
                                fluxSink.next("{\"type\":\"complete\",\"content\":\"✅ AI诊断完成，可继续提问\"}");
                                fluxSink.complete();
                                log.info("AI流式诊断完成，会话ID: {}", conversationId);
                            }
                        );
                        
            } catch (Exception e) {
                log.error("AI流式诊断启动失败，会话ID: {}", conversationId, e);
                fluxSink.next("{\"type\":\"error\",\"content\":\"❌ AI诊断服务启动失败\"}");
                fluxSink.error(e);
            }
        });
    }

    /**
     * 病虫害诊断和防治方案生成（真正的流式响应，无记忆模式）
     * 
     * @param message 病虫害检测结果信息
     * @return Flux流式响应
     */
    public reactor.core.publisher.Flux<String> diagnosisAndTreatmentStream(String message) {
        log.info("开始AI病虫害流式诊断（无记忆），输入信息: {}", message);
        
        return reactor.core.publisher.Flux.create(fluxSink -> {
            try {
                fluxSink.next("{\"type\":\"start\",\"content\":\"🤖 AI专家开始分析...\"}");
                fluxSink.next("{\"type\":\"progress\",\"content\":\"📋 正在分析病虫害特征...\"}");
                
                // 1. 使用手动RAG服务增强消息
                String enhancedMessage = manualRAGService.enhanceDiagnosisMessageWithRAG(message);
                
                // 2. 使用流式专用ChatClient（输出用户友好文本），不带记忆
                // 注意：这里不传conversationId，所以不使用记忆功能
                streamChatClient
                        .prompt()
                        .user(enhancedMessage)
                        .toolCallbacks(toolCallbackProvider)
                        .stream()
                        .chatResponse()
                        .subscribe(
                            chatResponse -> {
                                String content = chatResponse.getResult().getOutput().getText();
                                if (content != null && !content.isEmpty()) {
                                    try {
                                        String escapedContent = content
                                            .replace("\\", "\\\\")
                                            .replace("\"", "\\\"")
                                            .replace("\n", "\\n")
                                            .replace("\r", "\\r")
                                            .replace("\t", "\\t");
                                        
                                        String jsonData = String.format("{\"type\":\"delta\",\"content\":\"%s\"}", escapedContent);
                                        fluxSink.next(jsonData);
                                    } catch (Exception e) {
                                        log.error("发送流式chunk异常", e);
                                    }
                                }
                            },
                            error -> {
                                log.error("AI流式诊断异常", error);
                                String errorMsg = error.getMessage() != null ? error.getMessage() : "AI诊断服务异常";
                                fluxSink.next("{\"type\":\"error\",\"content\":\"❌ " + errorMsg + "\"}");
                                fluxSink.error(error);
                            },
                            () -> {
                                fluxSink.next("{\"type\":\"complete\",\"content\":\"✅ AI诊断完成\"}");
                                fluxSink.complete();
                                log.info("AI流式诊断完成（无记忆）");
                            }
                        );
                        
            } catch (Exception e) {
                log.error("AI流式诊断启动失败", e);
                fluxSink.next("{\"type\":\"error\",\"content\":\"❌ AI诊断服务启动失败\"}");
                fluxSink.error(e);
            }
        });
    }

    /**
     * 带记忆的聊天对话（真正的流式响应）
     * 
     * @param message 用户提问内容
     * @param conversationId 会话ID，用于区分不同的对话线程
     * @return Flux流式响应
     */
    public reactor.core.publisher.Flux<String> chatWithMemoryStream(String message, String conversationId) {
        log.info("开始AI聊天流式对话，会话ID: {}, 消息: {}", conversationId, message);
        
        return reactor.core.publisher.Flux.create(fluxSink -> {
            try {
                fluxSink.next("{\"type\":\"start\",\"content\":\"🤖 AI助手正在思考...\"}");
                fluxSink.next("{\"type\":\"progress\",\"content\":\"💭 正在查阅聊天记录...\"}");
                
                // 1. 使用手动RAG服务增强消息
                String ragEnhancedMessage = manualRAGService.enhanceChatMessageWithRAG(message);
                
                // 2. 使用流式专用ChatClient（输出用户友好文本），带记忆功能
                streamChatClient
                        .prompt()
                        .user(ragEnhancedMessage)
                        .toolCallbacks(toolCallbackProvider)
                        .advisors(advisor -> advisor.param(ChatMemory.CONVERSATION_ID, conversationId))
                        .stream()
                        .chatResponse()
                        .subscribe(
                            chatResponse -> {
                                String content = chatResponse.getResult().getOutput().getText();
                                if (content != null && !content.isEmpty()) {
                                    try {
                                        String escapedContent = content
                                            .replace("\\", "\\\\")
                                            .replace("\"", "\\\"")
                                            .replace("\n", "\\n")
                                            .replace("\r", "\\r")
                                            .replace("\t", "\\t");
                                        
                                        String jsonData = String.format("{\"type\":\"delta\",\"content\":\"%s\"}", escapedContent);
                                        fluxSink.next(jsonData);
                                    } catch (Exception e) {
                                        log.error("发送流式chunk异常", e);
                                    }
                                }
                            },
                            error -> {
                                log.error("AI聊天流式对话异常，会话ID: {}", conversationId, error);
                                String errorMsg = error.getMessage() != null ? error.getMessage() : "AI助手服务异常";
                                fluxSink.next("{\"type\":\"error\",\"content\":\"❌ " + errorMsg + "\"}");
                                fluxSink.error(error);
                            },
                            () -> {
                                fluxSink.next("{\"type\":\"complete\",\"content\":\"✅ AI回复完成\"}");
                                fluxSink.complete();
                                log.info("AI聊天流式对话完成，会话ID: {}", conversationId);
                            }
                        );
                        
            } catch (Exception e) {
                log.error("AI聊天流式对话启动失败，会话ID: {}", conversationId, e);
                fluxSink.next("{\"type\":\"error\",\"content\":\"❌ AI助手服务启动失败\"}");
                fluxSink.error(e);
            }
        });
    }
}
