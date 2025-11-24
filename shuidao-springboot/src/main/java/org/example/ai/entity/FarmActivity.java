package org.example.ai.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.annotation.JsonFormat;

import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 农事活动实体类
 */
@Data
@EqualsAndHashCode(callSuper = false)
@TableName("farm_activities")
public class FarmActivity implements Serializable {

    private static final long serialVersionUID = 1L;

    /**
     * 活动ID
     */
    @TableId(value = "id", type = IdType.AUTO)
    private Long id;

    /**
     * 用户ID
     */
    private Long userId;

    /**
     * 活动类型：seeding播种,fertilizing施肥,watering浇水,spraying喷药,harvesting收获,weeding除草,other其他
     */
    private String type;

    /**
     * 活动标题
     */
    private String title;

    /**
     * 活动描述
     */
    private String description;

    /**
     * 活动日期
     */
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate activityDate;

    /**
     * 提醒时间（完整日期时间，精确到分钟）
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm")
    private LocalDateTime reminderTime;

    /**
     * 活动地点
     */
    private String location;

    /**
     * 费用
     */
    private BigDecimal cost;

    /**
     * 备注
     */
    private String notes;

    /**
     * 是否完成：1已完成，0进行中
     */
    private Integer completed;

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






