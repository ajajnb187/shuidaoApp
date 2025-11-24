package org.example.ai.dto;

import lombok.Data;

/**
 * 保存检测记录请求DTO
 */
@Data
public class SaveDetectionRequest {
    
    /**
     * 检测ID
     */
    private String detectionId;
    
    /**
     * 病害名称
     */
    private String diseaseName;
    
    /**
     * 检测置信度
     */
    private Double confidence;
    
    /**
     * 严重程度
     */
    private String severity;
    
    /**
     * 图片URL
     */
    private String imageUrl;
}
