package org.example.ai.dto;

import lombok.Data;

import java.util.List;

/**
 * 社区帖子分页结果DTO
 */
@Data
public class CommunityPostPageResult {

    /**
     * 帖子列表
     */
    private List<CommunityPostInfo> posts;

    /**
     * 当前页码
     */
    private Integer currentPage;

    /**
     * 每页大小
     */
    private Integer pageSize;

    /**
     * 总记录数
     */
    private Long total;

    /**
     * 总页数
     */
    private Integer totalPages;

    /**
     * 是否有下一页
     */
    private Boolean hasNext;

    /**
     * 是否有上一页
     */
    private Boolean hasPrevious;
}

