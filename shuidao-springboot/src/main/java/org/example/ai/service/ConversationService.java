package org.example.ai.service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

import org.example.ai.dto.ChatMessageDTO;
import org.example.ai.dto.ConversationDTO;
import org.example.ai.dto.CreateConversationRequest;
import org.example.ai.entity.ChatConversation;
import org.example.ai.entity.ChatMessage;
import org.example.ai.mapper.postgres.ChatMessageMapper;
import org.example.ai.mapper.postgres.ConversationMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import lombok.extern.slf4j.Slf4j;

/**
 * 会话管理服务 - 使用PostgreSQL数据库存储
 */
@Service
@Slf4j
public class ConversationService {
    
    @Autowired
    private ConversationMapper conversationMapper;
    
    @Autowired
    private ChatMessageMapper chatMessageMapper;
    
    /**
     * 创建新会话
     */
    @Transactional("postgresTransactionManager")
    public ConversationDTO createConversation(Long userId, CreateConversationRequest request) {
        String conversationId = generateConversationId();
        
        ChatConversation conversation = new ChatConversation();
        conversation.setConversationId(conversationId);
        conversation.setUserId(userId);
        conversation.setTitle(request.getTitle() != null ? request.getTitle() : "新对话");
        conversation.setType(request.getType() != null ? request.getType() : "chat");
        conversation.setDetectionId(request.getDetectionId());
        conversation.setMessageCount(0);
        conversation.setLastMessage("");
        conversation.setCreatedAt(LocalDateTime.now());
        conversation.setLastActiveAt(LocalDateTime.now());
        conversation.setDeleted(false);
        
        // 保存到PostgreSQL数据库
        conversationMapper.insert(conversation);
        
        log.info("创建新会话成功 - 会话ID: {}, 用户ID: {}, 标题: {}", conversationId, userId, conversation.getTitle());
        
        return toDTO(conversation, false);
    }
    
    /**
     * 获取用户的所有会话列表
     */
    public List<ConversationDTO> getUserConversations(Long userId) {
        List<ChatConversation> conversations = conversationMapper.selectByUserId(userId);
        return conversations.stream()
            .map(c -> toDTO(c, false))
            .collect(Collectors.toList());
    }
    
    /**
     * 获取会话详情（包含消息列表）
     */
    public ConversationDTO getConversationDetail(Long userId, String conversationId) {
        ChatConversation conversation = conversationMapper.selectById(conversationId);
        if (conversation == null || !conversation.getUserId().equals(userId)) {
            throw new RuntimeException("会话不存在或无权访问");
        }
        
        log.info("🔍 获取会话详情 - 会话ID: {}, 用户ID: {}", conversationId, userId);
        ConversationDTO dto = toDTO(conversation, true);
        log.info("📊 会话包含 {} 条消息", dto.getMessages() != null ? dto.getMessages().size() : 0);
        
        return dto;
    }
    
    /**
     * 删除会话
     */
    @Transactional("postgresTransactionManager")
    public void deleteConversation(Long userId, String conversationId) {
        ChatConversation conversation = conversationMapper.selectById(conversationId);
        if (conversation == null || !conversation.getUserId().equals(userId)) {
            throw new RuntimeException("会话不存在或无权访问");
        }
        
        // 逻辑删除会话
        conversationMapper.deleteById(conversationId);
        // 逻辑删除相关消息
        chatMessageMapper.deleteByConversationId(conversationId);
        
        log.info("删除会话成功 - 会话ID: {}, 用户ID: {}", conversationId, userId);
    }
    
    /**
     * 添加消息到会话
     */
    @Transactional("postgresTransactionManager")
    public void addMessage(String conversationId, String messageType, String content) {
        addMessage(conversationId, messageType, content, null);
    }
    
    /**
     * 添加消息到会话（带图片URL）
     * 
     * 🔥 消息类型说明：
     * - system消息：检测结果，包含文本 + 图片URL（imageUrl不为null）
     * - user消息：用户提问，仅包含文本（imageUrl为null）
     * - ai消息：AI回复，仅包含文本（imageUrl为null）
     */
    @Transactional("postgresTransactionManager")
    public void addMessage(String conversationId, String messageType, String content, String imageUrl) {
        ChatConversation conversation = conversationMapper.selectById(conversationId);
        if (conversation == null) {
            log.warn("会话不存在 - 会话ID: {}", conversationId);
            return;
        }
        
        String messageId = generateMessageId();
        ChatMessage message = new ChatMessage();
        message.setMessageId(messageId);
        message.setConversationId(conversationId);
        message.setMessageType(messageType);  // system / user / ai
        message.setContent(content);
        message.setImageUrl(imageUrl);  // 🔥 图片URL（仅system消息有值，其他为null）
        message.setCreatedAt(LocalDateTime.now());
        message.setDeleted(false);
        
        // 保存消息到数据库
        chatMessageMapper.insert(message);
        
        // 更新会话信息
        conversation.setMessageCount(conversation.getMessageCount() + 1);
        conversation.setLastMessage(content.length() > 50 ? content.substring(0, 50) + "..." : content);
        conversation.setLastActiveAt(LocalDateTime.now());
        conversationMapper.update(conversation);
        
        log.info("✅ 消息已保存 - 类型: {}, 内容长度: {}, 图片: {}", 
            messageType, content.length(), imageUrl != null ? "有" : "无");
    }
    
    /**
     * 更新会话标题
     */
    @Transactional("postgresTransactionManager")
    public void updateConversationTitle(Long userId, String conversationId, String title) {
        ChatConversation conversation = conversationMapper.selectById(conversationId);
        if (conversation == null || !conversation.getUserId().equals(userId)) {
            throw new RuntimeException("会话不存在或无权访问");
        }
        
        conversation.setTitle(title);
        conversationMapper.update(conversation);
        
        log.info("更新会话标题成功 - 会话ID: {}, 新标题: {}", conversationId, title);
    }
    
    /**
     * 转换为DTO
     */
    private ConversationDTO toDTO(ChatConversation conversation, boolean includeMessages) {
        ConversationDTO dto = new ConversationDTO();
        dto.setConversationId(conversation.getConversationId());
        dto.setTitle(conversation.getTitle());
        dto.setType(conversation.getType());
        dto.setMessageCount(conversation.getMessageCount());
        dto.setLastMessage(conversation.getLastMessage());
        dto.setCreatedAt(conversation.getCreatedAt());
        dto.setLastActiveAt(conversation.getLastActiveAt());
        
        if (includeMessages) {
            List<ChatMessage> messages = chatMessageMapper.selectByConversationId(conversation.getConversationId());
            dto.setMessages(messages.stream()
                .map(this::toMessageDTO)
                .collect(Collectors.toList()));
        }
        
        return dto;
    }
    
    /**
     * 转换消息为DTO
     */
    private ChatMessageDTO toMessageDTO(ChatMessage message) {
        ChatMessageDTO dto = new ChatMessageDTO();
        dto.setMessageId(message.getMessageId());
        dto.setMessageType(message.getMessageType());
        dto.setContent(message.getContent());
        dto.setImageUrl(message.getImageUrl());  // 🔥 新增：传递图片URL
        dto.setCreatedAt(message.getCreatedAt());
        
        // 🔥 调试日志：打印消息转换详情
        log.debug("📤 消息转换 - ID: {}, 类型: {}, 图片URL: {}", 
            message.getMessageId(), 
            message.getMessageType(), 
            message.getImageUrl() != null ? "有" : "无");
        
        return dto;
    }
    
    /**
     * 生成会话ID
     */
    private String generateConversationId() {
        return "conv_" + System.currentTimeMillis() + "_" + UUID.randomUUID().toString().substring(0, 8);
    }
    
    /**
     * 生成消息ID
     */
    private String generateMessageId() {
        return "msg_" + System.currentTimeMillis() + "_" + UUID.randomUUID().toString().substring(0, 8);
    }
}
