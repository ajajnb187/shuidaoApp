package org.example.ai.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 文档元数据实体
 * 记录上传到MinIO的文档信息和向量库导入状态
 */
@Data
@TableName("document_metadata")
public class DocumentMetadata {

    /**
     * 主键ID
     */
    @TableId(type = IdType.AUTO)
    private Long id;

    /**
     * 文档名称（原始文件名）
     */
    private String documentName;

    /**
     * MinIO对象名称（实际存储名称）
     */
    private String objectName;

    /**
     * 文档类别（病虫害防治、栽培技术、用药安全等）
     */
    private String category;

    /**
     * 具体主题（水稻、小麦、玉米等）
     */
    private String subject;

    /**
     * 标签（逗号分隔）
     */
    private String tags;

    /**
     * 文件大小（字节）
     */
    private Long fileSize;

    /**
     * 文件类型（MIME类型）
     */
    private String contentType;

    /**
     * 是否已导入向量库
     */
    private Boolean importedToVector;

    /**
     * 导入向量库的时间
     */
    private LocalDateTime vectorImportTime;

    /**
     * 向量数量（分割后的chunk数量）
     */
    private Integer vectorCount;

    /**
     * 上传用户ID
     */
    private Long uploadUserId;

    /**
     * 上传时间
     */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createTime;

    /**
     * 更新时间
     */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updateTime;

    /**
     * 备注
     */
    private String remark;
}
