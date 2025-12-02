package org.example.ai.entity;

import java.time.LocalDateTime;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;

import lombok.Data;
import lombok.experimental.Accessors;

/**
 * 检测历史记录实体类
 * 对应数据库表：detection_records
 */
@Data
@Accessors(chain = true)
@TableName("detection_records")
public class DetectionRecord {

    /**
     * 检测ID（自增主键）
     */
    @TableId(value = "id", type = IdType.AUTO)
    private Long id;

    /**
     * 用户ID
     */
    @TableField("user_id")
    private Long userId;

    /**
     * 会话ID（用于追踪对话）
     */
    @TableField("conversation_id")
    private String conversationId;

    /**
     * 检测图片URL
     */
    @TableField("image_url")
    private String imageUrl;

    /**
     * 用户提问/检测描述
     */
    @TableField("user_question")
    private String userQuestion;

    /**
     * AI完整诊断结果
     */
    @TableField("ai_diagnosis")
    private String aiDiagnosis;

    /**
     * 病害名称（从AI结果提取）
     */
    @TableField("disease_name")
    private String diseaseName;

    /**
     * 病害类型（真菌/细菌/病毒等）
     */
    @TableField("disease_type")
    private String diseaseType;

    /**
     * 严重程度（轻度/中度/重度）
     */
    @TableField("severity")
    private String severity;

    /**
     * 置信度级别（高/中/低）
     */
    @TableField("confidence_level")
    private String confidenceLevel;

    /**
     * 检测时间
     */
    @TableField("detect_time")
    private LocalDateTime detectTime;

    /**
     * 创建时间
     */
    @TableField(value = "create_time", fill = FieldFill.INSERT)
    private LocalDateTime createTime;

    /**
     * 更新时间
     */
    @TableField(value = "update_time", fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updateTime;

    /**
     * 是否删除（0=正常 1=已删除）
     * 用户删除为软删除，管理员删除才是物理删除
     */
    @TableField("is_deleted")
    private Integer isDeleted;
}
