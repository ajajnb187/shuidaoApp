package org.example.ai.dto;

import java.time.LocalDateTime;
import java.util.List;

import com.fasterxml.jackson.annotation.JsonFormat;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 会话DTO
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ConversationDTO {
    
    /**
     * 会话ID
     */
    private String conversationId;
    
    /**
     * 会话标题
     */
    private String title;
    
    /**
     * 会话类型
     */
    private String type;
    
    /**
     * 消息数量
     */
    private Integer messageCount;
    
    /**
     * 最后一条消息
     */
    private String lastMessage;
    
    /**
     * 创建时间
     * 序列化时使用ISO-8601格式，前端会自动转换为时间戳
     */
    @JsonFormat(pattern = "yyyy-MM-dd'T'HH:mm:ss", timezone = "GMT+8")
    private LocalDateTime createdAt;
    
    /**
     * 最后活跃时间
     * 序列化时使用ISO-8601格式，前端会自动转换为时间戳
     */
    @JsonFormat(pattern = "yyyy-MM-dd'T'HH:mm:ss", timezone = "GMT+8")
    private LocalDateTime lastActiveAt;
    
    /**
     * 消息列表（仅在获取详情时返回）
     */
    private List<ChatMessageDTO> messages;
}
