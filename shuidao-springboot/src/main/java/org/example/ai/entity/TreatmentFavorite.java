package org.example.ai.entity;

import java.time.LocalDateTime;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;

import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 治疗措施收藏实体类
 */
@Data
@EqualsAndHashCode(callSuper = false)
@TableName("treatment_favorites")
public class TreatmentFavorite {
    
    @TableId(value = "id", type = IdType.AUTO)
    private Long id;
    
    /**
     * 用户ID
     */
    @TableField("user_id")
    private Long userId;
    
    /**
     * 病虫害名称
     */
    @TableField("disease_name")
    private String diseaseName;
    
    /**
     * 农田面积
     */
    @TableField("field_area")
    private Double fieldArea;
    
    /**
     * 预算
     */
    @TableField("budget")
    private Double budget;
    
    /**
     * AI推荐的农药信息（JSON格式存储）
     */
    @TableField("recommended_pesticides")
    private String recommendedPesticides;
    
    /**
     * 配合使用建议
     */
    @TableField("combination_advice")
    private String combinationAdvice;
    
    /**
     * 推荐总结
     */
    @TableField("recommend_summary")
    private String recommendSummary;
    
    /**
     * 总成本
     */
    @TableField("total_cost")
    private Double totalCost;
    
    /**
     * 创建时间
     */
    @TableField(value = "create_time")
    private LocalDateTime createTime;
    
    /**
     * 更新时间
     */
    @TableField(value = "update_time")
    private LocalDateTime updateTime;
}
