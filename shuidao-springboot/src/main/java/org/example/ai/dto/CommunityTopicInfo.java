package org.example.ai.dto;

import lombok.Data;

/**
 * 社区话题信息DTO
 */
@Data
public class CommunityTopicInfo {

    /**
     * 话题ID
     */
    private String id;

    /**
     * 话题名称
     */
    private String name;

    /**
     * 话题描述
     */
    private String description;

    /**
     * 话题颜色
     */
    private String color;

    /**
     * 帖子数量
     */
    private Integer postCount;

    /**
     * 关注数量
     */
    private Integer followerCount;

    /**
     * 当前用户是否关注该话题
     */
    private Boolean isFollowing;
}

