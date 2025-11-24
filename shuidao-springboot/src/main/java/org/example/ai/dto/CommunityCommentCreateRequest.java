package org.example.ai.dto;

import lombok.Data;

/**
 * 创建评论请求DTO
 */
@Data
public class CommunityCommentCreateRequest {

    /**
     * 帖子ID
     */
    private Long postId;

    /**
     * 评论内容
     */
    private String content;

    /**
     * 父评论ID（回复时使用，可选）
     */
    private Long parentId;
}















