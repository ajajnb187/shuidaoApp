package org.example.ai.dto;

import java.util.List;

import lombok.Data;

/**
 * 社区帖子信息DTO
 */
@Data
public class CommunityPostInfo {

    /**
     * 帖子ID
     */
    private String id;

    /**
     * 发布用户ID
     */
    private String authorId;

    /**
     * 作者姓名
     */
    private String authorName;

    /**
     * 作者头像
     */
    private String authorAvatar;

    /**
     * 帖子类型：experience经验分享,question问题求助,discussion讨论,news资讯
     */
    private String type;

    /**
     * 帖子标题
     */
    private String title;

    /**
     * 帖子内容
     */
    private String content;

    /**
     * 图片URL列表
     */
    private List<String> images;

    /**
     * 标签列表
     */
    private List<String> tags;

    /**
     * 发布地点
     */
    private String location;

    /**
     * 检测结果原始文本（AI检测输出的病虫害名称和置信度信息）
     */
    private String detectionResult;

    /**
     * 点赞数
     */
    private Integer likes;

    /**
     * 评论数（前端维护）
     */
    private Integer comments;

    /**
     * 浏览量
     */
    private Integer views;

    /**
     * 当前用户是否已点赞
     */
    private Boolean isLiked;

    /**
     * 当前用户是否已收藏
     */
    private Boolean isBookmarked;

    /**
     * 是否精华
     */
    private Boolean isFeatured;

    /**
     * 是否私密（仅自己可见）：AI检测到敏感内容时自动设置
     */
    private Boolean isPrivate;

    /**
     * 是否可见（管理员功能）
     */
    private Boolean visible;

    /**
     * 创建时间（ISO格式字符串）
     */
    private String createTime;

    /**
     * 更新时间（ISO格式字符串）
     */
    private String updateTime;
}

