package org.example.ai.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.Data;
import lombok.experimental.Accessors;

import java.time.LocalDateTime;

/**
 * 用户社区活跃度统计实体类
 */
@Data
@Accessors(chain = true)
@TableName("user_community_stats")
public class UserCommunityStats {

    @TableId(value = "id", type = IdType.AUTO)
    private Long id;

    /**
     * 用户ID
     */
    @TableField("user_id")
    private Long userId;

    /**
     * 发帖数量
     */
    @TableField("posts_count")
    private Integer postsCount;

    /**
     * 获得点赞数
     */
    @TableField("likes_received")
    private Integer likesReceived;

    /**
     * 给出点赞数
     */
    @TableField("likes_given")
    private Integer likesGiven;

    /**
     * 收藏数量
     */
    @TableField("bookmarks_count")
    private Integer bookmarksCount;

    /**
     * 获得浏览量
     */
    @TableField("views_received")
    private Integer viewsReceived;

    /**
     * 最后发帖时间
     */
    @TableField("last_post_time")
    private LocalDateTime lastPostTime;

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
}

