package org.example.ai.entity;

import java.time.LocalDateTime;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 聊天会话实体
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ChatConversation {
    
    /**
     * 会话ID（主键）
     */
    private String conversationId;
    
    /**
     * 用户ID
     */
    private Long userId;
    
    /**
     * 会话标题（自动生成或用户编辑）
     */
    private String title;
    
    /**
     * 会话类型（diagnosis=诊断, chat=普通聊天）
     */
    private String type;
    
    /**
     * 关联的检测ID（如果是诊断会话）
     */
    private String detectionId;
    
    /**
     * 消息数量
     */
    private Integer messageCount;
    
    /**
     * 最后一条消息内容（用于列表预览）
     */
    private String lastMessage;
    
    /**
     * 创建时间
     */
    private LocalDateTime createdAt;
    
    /**
     * 最后活跃时间
     */
    private LocalDateTime lastActiveAt;
    
    /**
     * 是否已删除
     */
    private Boolean deleted;
}
