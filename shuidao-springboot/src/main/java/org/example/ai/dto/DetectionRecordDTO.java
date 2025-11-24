package org.example.ai.dto;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

import com.fasterxml.jackson.annotation.JsonProperty;

import lombok.Data;

/**
 * 检测历史记录DTO
 * 用于前后端数据传输
 */
@Data
public class DetectionRecordDTO {
    
    private static final DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    
    /**
     * 检测ID（自增主键）
     */
    private Long id;
    
    /**
     * 用户ID
     */
    private Long userId;
    
    /**
     * 用户名（管理员查看时显示）
     */
    private String userName;
    
    /**
     * 会话ID（用于AI对话记忆）
     */
    @JsonProperty("conversationId")
    private String conversationId;
    
    /**
     * 检测ID（前端生成的检测标识）
     */
    @JsonProperty("detectionId")
    private String detectionId;
    
    /**
     * 检测置信度
     */
    @JsonProperty("confidence")
    private Double confidence;
    
    /**
     * 检测图片URL
     */
    @JsonProperty("imageUrl")
    private String imageUrl;
    
    /**
     * 用户提问内容
     */
    @JsonProperty("userQuestion")
    private String userQuestion;
    
    /**
     * AI诊断结果（完整诊断文本）
     */
    @JsonProperty("aiDiagnosis")
    private String aiDiagnosis;
    
    /**
     * 病害名称（从detected_diseases JSON中提取）
     */
    @JsonProperty("diseaseName")
    private String diseaseName;
    
    /**
     * 病害类型（从detected_diseases JSON中提取）
     */
    @JsonProperty("diseaseType")
    private String diseaseType;
    
    /**
     * 严重程度（从detected_diseases JSON中提取）
     */
    @JsonProperty("severity")
    private String severity;
    
    /**
     * 置信度级别（从detected_diseases JSON中提取）
     */
    @JsonProperty("confidenceLevel")
    private String confidenceLevel;
    
    /**
     * 检测时间（格式化后的字符串）
     */
    @JsonProperty("detectTime")
    private String detectTime;
    
    /**
     * 原始检测时间对象
     */
    private LocalDateTime detectTimeRaw;
    
    /**
     * 创建时间
     */
    private LocalDateTime createTime;
    
    /**
     * 更新时间
     */
    private LocalDateTime updateTime;
    
    /**
     * 设置检测时间
     */
    public void setDetectTimeRaw(LocalDateTime detectTime) {
        this.detectTimeRaw = detectTime;
        if (detectTime != null) {
            this.detectTime = detectTime.format(formatter);
        }
    }
}
