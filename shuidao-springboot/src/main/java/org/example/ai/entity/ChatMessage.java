package org.example.ai.entity;

import java.time.LocalDateTime;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 聊天消息实体
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ChatMessage {
    
    /**
     * 消息ID（主键）
     */
    private String messageId;
    
    /**
     * 所属会话ID
     */
    private String conversationId;
    
    /**
     * 消息类型（user=用户, ai=AI, system=系统）
     */
    private String messageType;
    
    /**
     * 消息内容
     */
    private String content;
    
    /**
     * 图片URL（检测图片的URL）
     */
    private String imageUrl;
    
    /**
     * 创建时间
     */
    private LocalDateTime createdAt;
    
    /**
     * 是否已删除
     */
    private Boolean deleted;
}
