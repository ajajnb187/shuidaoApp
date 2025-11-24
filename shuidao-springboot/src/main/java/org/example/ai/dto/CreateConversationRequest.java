package org.example.ai.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 创建会话请求
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class CreateConversationRequest {
    
    /**
     * 会话标题（可选，不提供则自动生成）
     */
    private String title;
    
    /**
     * 会话类型（diagnosis, chat）
     */
    private String type;
    
    /**
     * 关联的检测ID（如果是诊断会话）
     */
    private String detectionId;
}
