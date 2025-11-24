package org.example.ai.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.io.Serializable;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * 农事提醒实体类
 */
@Data
@EqualsAndHashCode(callSuper = false)
@TableName("farm_reminders")
public class FarmReminder implements Serializable {

    private static final long serialVersionUID = 1L;

    /**
     * 提醒ID
     */
    @TableId(value = "id", type = IdType.AUTO)
    private Long id;

    /**
     * 用户ID
     */
    private Long userId;

    /**
     * 关联活动类型
     */
    private String activityType;

    /**
     * 提醒标题
     */
    private String title;

    /**
     * 提醒描述
     */
    private String description;

    /**
     * 提醒日期
     */
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate scheduledDate;

    /**
     * 是否重复：1是，0否
     */
    private Integer isRepeating;

    /**
     * 重复间隔：daily每日,weekly每周,monthly每月
     */
    private String repeatInterval;

    /**
     * 是否启用：1启用，0禁用
     */
    private Integer enabled;

    /**
     * 是否已处理：1已处理，0待处理
     */
    private Integer isCompleted;

    /**
     * 创建时间
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;

    /**
     * 更新时间
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}



















