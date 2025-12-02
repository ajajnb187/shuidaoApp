package org.example.ai.dto;

import java.time.LocalDateTime;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 聊天消息DTO
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ChatMessageDTO {
    
    /**
     * 消息ID
     */
    private String messageId;
    
    /**
     * 消息类型（user, ai, system）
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
}
