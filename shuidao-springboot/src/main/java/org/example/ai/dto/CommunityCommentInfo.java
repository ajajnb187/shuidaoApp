package org.example.ai.dto;

import lombok.Data;

import java.util.List;

/**
 * 社区评论信息DTO
 */
@Data
public class CommunityCommentInfo {

    /**
     * 评论ID
     */
    private String id;

    /**
     * 帖子ID
     */
    private String postId;

    /**
     * 评论者ID
     */
    private String authorId;

    /**
     * 评论者姓名
     */
    private String authorName;

    /**
     * 评论者头像
     */
    private String authorAvatar;

    /**
     * 评论内容
     */
    private String content;

    /**
     * 父评论ID（回复时使用）
     */
    private String parentId;

    /**
     * 点赞数
     */
    private Integer likes;

    /**
     * 当前用户是否已点赞
     */
    private Boolean isLiked;

    /**
     * 评论时间（ISO格式字符串）
     */
    private String createTime;

    /**
     * 回复列表
     */
    private List<CommunityCommentInfo> replies;
}















