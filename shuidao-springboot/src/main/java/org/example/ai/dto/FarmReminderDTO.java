package org.example.ai.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.Data;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.io.Serializable;
import java.time.LocalDate;

/**
 * 农事提醒DTO
 */
@Data
public class FarmReminderDTO implements Serializable {

    private static final long serialVersionUID = 1L;

    /**
     * 提醒ID
     */
    private Long id;

    /**
     * 关联活动类型
     */
    @NotBlank(message = "活动类型不能为空")
    private String activityType;

    /**
     * 提醒标题
     */
    @NotBlank(message = "提醒标题不能为空")
    private String title;

    /**
     * 提醒描述
     */
    private String description;

    /**
     * 提醒日期
     */
    @NotNull(message = "提醒日期不能为空")
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate scheduledDate;

    /**
     * 是否重复
     */
    private Boolean isRepeating;

    /**
     * 重复间隔：daily每日,weekly每周,monthly每月
     */
    private String repeatInterval;

    /**
     * 是否启用
     */
    private Boolean enabled;

    /**
     * 是否已处理
     */
    private Boolean isCompleted;

    /**
     * 创建时间
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private String createTime;
}
