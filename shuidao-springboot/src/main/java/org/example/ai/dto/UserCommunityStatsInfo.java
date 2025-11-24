package org.example.ai.dto;

import lombok.Data;

/**
 * 用户社区统计信息DTO
 */
@Data
public class UserCommunityStatsInfo {

    /**
     * 发帖数量
     */
    private Integer postsCount;

    /**
     * 获得点赞数
     */
    private Integer likesReceived;

    /**
     * 给出点赞数
     */
    private Integer likesGiven;

    /**
     * 收藏数量
     */
    private Integer bookmarksCount;

    /**
     * 获得浏览量
     */
    private Integer viewsReceived;

    /**
     * 粉丝数（关注者数量）
     */
    private Integer followersCount;

    /**
     * 关注数量
     */
    private Integer followingCount;
}

