package org.example.ai.dto;

import java.util.List;

import lombok.Data;

/**
 * 治疗措施收藏请求DTO
 */
@Data
public class TreatmentFavoriteRequest {
    
    /**
     * 病虫害名称
     */
    private String diseaseName;
    
    /**
     * 农田面积
     */
    private Double fieldArea;
    
    /**
     * 预算
     */
    private Double budget;
    
    /**
     * 推荐的农药列表
     */
    private List<RecommendedPesticideRequest> pesticides;
    
    /**
     * 配合使用建议
     */
    private String combinationAdvice;
    
    /**
     * 推荐总结
     */
    private String recommendSummary;
    
    /**
     * 总成本
     */
    private Double totalCost;
    
    /**
     * 推荐农药请求信息
     */
    @Data
    public static class RecommendedPesticideRequest {
        /**
         * 农药名称
         */
        private String name;
        
        /**
         * 农药类型
         */
        private String type;
        
        /**
         * 推荐用量
         */
        private String dosage;
        
        /**
         * 单价
         */
        private Double price;
        
        /**
         * 总价
         */
        private Double totalPrice;
        
        /**
         * 使用方法
         */
        private String usage;
        
        /**
         * 注意事项
         */
        private String precautions;
        
        /**
         * 效果说明
         */
        private String effectiveness;
    }
}
