package org.example.ai.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.Data;
import lombok.experimental.Accessors;

import java.time.LocalDateTime;

/**
 * 社区话题标签实体类
 */
@Data
@Accessors(chain = true)
@TableName("community_topics")
public class CommunityTopic {

    @TableId(value = "id", type = IdType.AUTO)
    private Long id;

    /**
     * 话题名称
     */
    @TableField("name")
    private String name;

    /**
     * 话题描述
     */
    @TableField("description")
    private String description;

    /**
     * 话题颜色
     */
    @TableField("color")
    private String color;

    /**
     * 帖子数量
     */
    @TableField("post_count")
    private Integer postCount;

    /**
     * 关注数量
     */
    @TableField("follower_count")
    private Integer followerCount;

    /**
     * 状态：1正常，0禁用
     */
    @TableField("status")
    private Integer status;

    /**
     * 排序顺序
     */
    @TableField("sort_order")
    private Integer sortOrder;

    /**
     * 创建时间
     */
    @TableField(value = "create_time", fill = FieldFill.INSERT)
    private LocalDateTime createTime;

    /**
     * 更新时间
     */
    @TableField(value = "update_time", fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updateTime;

    // 非数据库字段
    /**
     * 当前用户是否关注该话题
     */
    @TableField(exist = false)
    private Boolean isFollowing;
}

