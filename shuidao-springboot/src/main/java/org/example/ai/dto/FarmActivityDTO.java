package org.example.ai.dto;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

import com.fasterxml.jackson.annotation.JsonFormat;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * 农事活动DTO
 */
@Data
public class FarmActivityDTO implements Serializable {

    private static final long serialVersionUID = 1L;

    /**
     * 活动ID
     */
    private Long id;

    /**
     * 农田ID
     */
    private Long fieldId;

    /**
     * 活动类型
     */
    @NotBlank(message = "活动类型不能为空")
    private String type;

    /**
     * 活动标题
     */
    @NotBlank(message = "活动标题不能为空")
    private String title;

    /**
     * 活动描述
     */
    private String description;

    /**
     * 活动日期
     */
    @NotNull(message = "活动日期不能为空")
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate activityDate;

    /**
     * 提醒时间（完整日期时间，精确到分钟，格式：yyyy-MM-dd HH:mm）
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm")
    private LocalDateTime reminderTime;

    /**
     * 活动地点
     */
    private String location;

    /**
     * 天气情况
     */
    private String weather;

    /**
     * 费用
     */
    private BigDecimal cost;

    /**
     * 使用材料列表
     */
    private List<String> materials;

    /**
     * 照片URL列表
     */
    private List<String> photos;

    /**
     * 备注
     */
    private String notes;

    /**
     * 是否完成：true已完成，false进行中
     */
    private Boolean completed;

    /**
     * 农田名称（用于显示）
     */
    private String fieldName;

    /**
     * 创建时间
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private String createTime;
}
