package org.example.ai.controller;

import java.util.concurrent.CompletableFuture;

import org.example.ai.app.App;
import org.example.ai.service.ConversationService;
import org.example.ai.service.DetectionService;
import org.example.ai.service.UserService;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.fasterxml.jackson.databind.ObjectMapper;

import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import reactor.core.publisher.Flux;

/**
 * AI病虫害诊断控制器
 * 提供AI智能诊断和防治方案接口
 */
@Tag(name = "AI诊断", description = "AI智能病虫害诊断、防治方案和知识问答接口")
@RestController
@RequestMapping("/api/ai")
@Slf4j
public class ChatController {

    @Resource
    private App app;
    
    @Resource
    private UserService userService;
    
    @Resource
    private DetectionService detectionService;
    
    @Resource
    private ConversationService conversationService;
    
    private final ObjectMapper objectMapper = new ObjectMapper();

    /**
     * 构建包含用户地址信息的增强诊断消息
     * 
     * @param originalMessage 原始病虫害检测消息
     * @return 包含用户地址信息的增强消息
     */
    private String buildEnhancedMessage(String originalMessage) {
        try {
            // 尝试从SaToken Session获取地址信息
            String address = (String) StpUtil.getSession().get("address");
            
            if (address != null && !address.trim().isEmpty()) {
                Long userId = StpUtil.getLoginIdAsLong();
                log.info("✅ 为用户ID {} 的AI诊断添加地址信息: {}", userId, address);
                
                return originalMessage + "\n\n📍 用户所在地区：" + address + 
                       "\n请结合当地气候条件进行分析，如需要请查询该地区的天气信息。";
            } else {
                log.info("ℹ️ 当前用户未设置地址，使用原始诊断消息");
                return originalMessage;
            }
        } catch (Exception e) {
            log.debug("未登录或获取地址信息失败，使用原始诊断消息: {}", e.getMessage());
            return originalMessage;
        }
    }

    /**
     * AI病虫害诊断和防治方案（WebFlux纯AI接口）
     *
     * @param message 病虫害检测结果信息或用户问题
     * @param conversationId 会话ID（可选，用于区分不同的对话）
     * @return Reactor Flux真正的流式响应
     */
    @GetMapping(value = "/chat-flux", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    public Flux<String> chatFlux(@RequestParam String message,
                                 @RequestParam(required = false) String conversationId) {
        
        log.info("收到AI诊断请求（纯AI接口） - 消息: {}, 会话ID: {}", message, conversationId);
        
        // ✅ 使用SaToken在主线程获取用户ID（避免异步线程无法访问ThreadLocal）
        Long tempUserId;
        try {
            tempUserId = StpUtil.getLoginIdAsLong();
            log.info("✅ 已从SaToken获取用户ID: {}", tempUserId);
        } catch (Exception e) {
            log.warn("⚠️ 用户未登录: {}, AI诊断将继续但不保存检测记录", e.getMessage());
        }

        // 构建增强消息
        String enhancedMessage = buildEnhancedMessage(message);
        
        // 🔥 统一使用诊断流式方法，根据会话ID选择带记忆或无记忆
        Flux<String> aiStream;
        
        if (conversationId != null && !conversationId.trim().isEmpty()) {
            // 带记忆的诊断（支持检测和聊天）
            log.info("使用带记忆的流式诊断，会话ID: {}", conversationId);
            aiStream = app.diagnosisAndTreatmentStream(enhancedMessage, conversationId);
        } else {
            // 无记忆的诊断
            log.info("使用无记忆的流式诊断");
            aiStream = app.diagnosisAndTreatmentStream(enhancedMessage);
        }
        
        // 收集完整结果用于保存
        StringBuilder fullResult = new StringBuilder();
        // 🔥 关键：标记是否被取消
        java.util.concurrent.atomic.AtomicBoolean wasCancelled = new java.util.concurrent.atomic.AtomicBoolean(false);
        
        return aiStream
            .doOnNext(chunk -> {
                // 收集delta类型的内容用于后续保存
                if (chunk.contains("\"type\":\"delta\"")) {
                    try {
                        // 简单提取content内容（实际生产环境应使用JSON解析）
                        int contentStart = chunk.indexOf("\"content\":\"") + 11;
                        int contentEnd = chunk.lastIndexOf("\"");
                        if (contentStart > 11 && contentEnd > contentStart) {
                            String content = chunk.substring(contentStart, contentEnd);
                            // 反转义
                            content = content
                                .replace("\\n", "\n")
                                .replace("\\r", "\r")
                                .replace("\\t", "\t")
                                .replace("\\\"", "\"")
                                .replace("\\\\", "\\");
                            fullResult.append(content);
                        }
                    } catch (Exception e) {
                        log.warn("提取delta内容失败", e);
                    }
                }
            })
            .doOnCancel(() -> {
                // 🔥 用户打断时设置取消标志
                wasCancelled.set(true);
                log.warn("⏹️ 用户打断AI响应，不保存不完整的消息 - 会话ID: {}", conversationId);
            })
            .doOnComplete(() -> {
                // 🔥 关键：只有在未被取消时才保存消息
                if (!wasCancelled.get()) {
                    log.info("WebFlux真流式响应完成");
                    // 异步保存会话消息（不阻塞响应）
                    if (fullResult.length() > 0) {
                        CompletableFuture.runAsync(() -> {
                            try {
                                // 🔥 纯AI接口，只保存会话消息，不保存检测记录
                                if (conversationId != null && !conversationId.trim().isEmpty()) {
                                    conversationService.addMessage(conversationId, "user", message);
                                    conversationService.addMessage(conversationId, "ai", fullResult.toString());
                                    log.info("✅ 会话消息已保存 - 会话ID: {}", conversationId);
                                } else {
                                    log.info("ℹ️ 无会话ID，跳过会话消息保存");
                                }
                            } catch (Exception e) {
                                log.error("❌ 异步保存会话消息失败", e);
                            }
                        });
                    }
                } else {
                    log.warn("⚠️ 检测到取消标志，跳过保存消息 - 会话ID: {}", conversationId);
                }
            })
            .doOnError(error -> log.error("WebFlux真流式响应异常", error))
            .onErrorResume(error -> Flux.just("{\"type\":\"error\",\"content\":\"❌ 服务异常: " + error.getMessage() + "\"}"));
    }
}
