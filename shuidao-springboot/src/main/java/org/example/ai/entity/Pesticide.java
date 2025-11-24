package org.example.ai.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.annotation.JsonFormat;

import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 农药信息实体类
 */
@Data
@EqualsAndHashCode(callSuper = false)
@TableName("pesticides")
public class Pesticide implements Serializable {

    private static final long serialVersionUID = 1L;

    /**
     * 农药ID
     */
    @TableId(value = "id", type = IdType.AUTO)
    private Long id;

    /**
     * 农药名称
     */
    private String name;

    /**
     * 农药类型：杀虫剂、杀菌剂、除草剂、植物生长调节剂等
     */
    private String type;

    /**
     * 主要成分
     */
    private String ingredient;

    /**
     * 适用病虫害（多个用逗号分隔）
     */
    private String targetPests;

    /**
     * 单价（元/瓶或元/袋）
     */
    private BigDecimal unitPrice;

    /**
     * 规格（如500ml、1kg等）
     */
    private String specification;

    /**
     * 用法用量（每亩用量描述）
     */
    private String dosage;

    /**
     * 使用方法（喷雾、灌根等）
     */
    private String usageMethod;

    /**
     * 安全间隔期（天）
     */
    private Integer safetyInterval;

    /**
     * 厂家
     */
    private String manufacturer;

    /**
     * 农药描述
     */
    private String description;

    /**
     * 注意事项
     */
    private String precautions;

    /**
     * 是否推荐：1推荐，0不推荐
     */
    private Integer recommended;

    /**
     * 库存状态：1有货，0缺货
     */
    private Integer inStock;

    /**
     * 创建时间
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;

    /**
     * 更新时间
     */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}
