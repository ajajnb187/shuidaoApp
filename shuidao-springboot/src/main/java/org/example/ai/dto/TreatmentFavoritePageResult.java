package org.example.ai.dto;

import java.util.List;

import lombok.Data;

/**
 * 治疗措施收藏分页结果DTO
 */
@Data
public class TreatmentFavoritePageResult {
    
    /**
     * 收藏列表
     */
    private List<TreatmentFavoriteInfo> favorites;
    
    /**
     * 总数
     */
    private Long total;
    
    /**
     * 总页数
     */
    private Long pages;
    
    /**
     * 当前页
     */
    private Long current;
    
    /**
     * 每页大小
     */
    private Long size;
}
