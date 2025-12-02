package org.example.ai.dto;

import java.util.List;

import lombok.Data;

/**
 * AI生成帖子请求DTO
 */
@Data
public class PostGenerateRequest {
    
    /**
     * 病害名称列表
     */
    private List<String> diseases;
    
    /**
     * 检测结果原文
     */
    private String detectionResult;
    
    /**
     * 用户偏好的帖子类型（可选）
     * experience, question, discussion, news
     */
    private String preferredType;
}
