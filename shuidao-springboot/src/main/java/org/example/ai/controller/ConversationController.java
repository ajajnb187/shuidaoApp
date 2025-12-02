package org.example.ai.controller;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.example.ai.dto.ConversationDTO;
import org.example.ai.dto.CreateConversationRequest;
import org.example.ai.service.ConversationService;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;

/**
 * 会话管理控制器
 */
@Tag(name = "会话管理", description = "AI对话会话管理接口")
@RestController
@RequestMapping("/api/conversation")
@Slf4j
public class ConversationController {
    
    @Resource
    private ConversationService conversationService;
    
    /**
     * 创建新会话
     */
    @Operation(summary = "创建新会话", description = "创建一个新的AI对话会话")
    @PostMapping("/create")
    public Map<String, Object> createConversation(@RequestBody CreateConversationRequest request) {
        log.info("收到创建会话请求 - 标题: {}, 类型: {}", request.getTitle(), request.getType());
        
        try {
            Long userId = StpUtil.getLoginIdAsLong();
            ConversationDTO conversation = conversationService.createConversation(userId, request);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", conversation);
            response.put("message", "创建会话成功");
            
            return response;
        } catch (Exception e) {
            log.error("创建会话失败", e);
            Map<String, Object> response = new HashMap<>();
            response.put("success", false);
            response.put("message", "创建会话失败: " + e.getMessage());
            return response;
        }
    }
    
    /**
     * 获取用户的所有会话
     */
    @Operation(summary = "获取会话列表", description = "获取当前用户的所有AI对话会话")
    @GetMapping("/list")
    public Map<String, Object> getConversationList() {
        log.info("收到获取会话列表请求");
        
        try {
            Long userId = StpUtil.getLoginIdAsLong();
            List<ConversationDTO> conversations = conversationService.getUserConversations(userId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", conversations);
            response.put("message", "获取会话列表成功");
            
            return response;
        } catch (Exception e) {
            log.error("获取会话列表失败", e);
            Map<String, Object> response = new HashMap<>();
            response.put("success", false);
            response.put("message", "获取会话列表失败: " + e.getMessage());
            return response;
        }
    }
    
    /**
     * 获取会话详情
     */
    @Operation(summary = "获取会话详情", description = "获取指定会话的详细信息，包括历史消息")
    @GetMapping("/detail/{conversationId}")
    public Map<String, Object> getConversationDetail(
            @Parameter(description = "会话ID")
            @PathVariable String conversationId) {
        log.info("收到获取会话详情请求 - 会话ID: {}", conversationId);
        
        try {
            Long userId = StpUtil.getLoginIdAsLong();
            ConversationDTO conversation = conversationService.getConversationDetail(userId, conversationId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", conversation);
            response.put("message", "获取会话详情成功");
            
            return response;
        } catch (Exception e) {
            log.error("获取会话详情失败", e);
            Map<String, Object> response = new HashMap<>();
            response.put("success", false);
            response.put("message", "获取会话详情失败: " + e.getMessage());
            return response;
        }
    }
    
    /**
     * 删除会话
     */
    @Operation(summary = "删除会话", description = "删除指定的AI对话会话")
    @DeleteMapping("/delete/{conversationId}")
    public Map<String, Object> deleteConversation(
            @Parameter(description = "会话ID")
            @PathVariable String conversationId) {
        log.info("收到删除会话请求 - 会话ID: {}", conversationId);
        
        try {
            Long userId = StpUtil.getLoginIdAsLong();
            conversationService.deleteConversation(userId, conversationId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "删除会话成功");
            
            return response;
        } catch (Exception e) {
            log.error("删除会话失败", e);
            Map<String, Object> response = new HashMap<>();
            response.put("success", false);
            response.put("message", "删除会话失败: " + e.getMessage());
            return response;
        }
    }
    
    /**
     * 更新会话标题
     */
    @Operation(summary = "更新会话标题", description = "修改指定会话的标题")
    @PutMapping("/title/{conversationId}")
    public Map<String, Object> updateConversationTitle(
            @Parameter(description = "会话ID")
            @PathVariable String conversationId,
            @Parameter(description = "新标题")
            @RequestParam String title) {
        log.info("收到更新会话标题请求 - 会话ID: {}, 新标题: {}", conversationId, title);
        
        try {
            Long userId = StpUtil.getLoginIdAsLong();
            conversationService.updateConversationTitle(userId, conversationId, title);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "更新会话标题成功");
            
            return response;
        } catch (Exception e) {
            log.error("更新会话标题失败", e);
            Map<String, Object> response = new HashMap<>();
            response.put("success", false);
            response.put("message", "更新会话标题失败: " + e.getMessage());
            return response;
        }
    }
    
    /**
     * 保存消息到会话历史
     */
    @Operation(summary = "保存消息", description = "保存一条消息到指定会话的历史记录")
    @PostMapping("/message/{conversationId}")
    public Map<String, Object> saveMessage(
            @Parameter(description = "会话ID")
            @PathVariable String conversationId,
            @RequestBody Map<String, String> request) {
        String messageType = request.get("messageType");
        String content = request.get("content");
        String imageUrl = request.get("imageUrl");  // 🔥 新增：接收图片URL
        
        log.info("收到保存消息请求 - 会话ID: {}, 类型: {}, 内容长度: {}, 图片URL: {}", 
                conversationId, messageType, content != null ? content.length() : 0, imageUrl);
        
        try {
            conversationService.addMessage(conversationId, messageType, content, imageUrl);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "消息保存成功");
            
            return response;
        } catch (Exception e) {
            log.error("保存消息失败", e);
            Map<String, Object> response = new HashMap<>();
            response.put("success", false);
            response.put("message", "保存消息失败: " + e.getMessage());
            return response;
        }
    }
}
