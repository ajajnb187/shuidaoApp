package org.example.ai.dto;

import lombok.Data;

/**
 * 检测统计信息DTO
 */
@Data
public class DetectionStatsDTO {
    
    /**
     * 总检测次数
     */
    private Long totalCount;
    
    /**
     * 健康样本数
     */
    private Long healthyCount;
    
    /**
     * 病害样本数
     */
    private Long diseaseCount;
}


