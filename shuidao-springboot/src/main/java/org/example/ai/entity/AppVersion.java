package org.example.ai.entity;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * APP版本管理实体类
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@TableName("app_version")
public class AppVersion {
    
    /**
     * 主键ID
     */
    @TableId(type = IdType.AUTO)
    private Long id;
    
    /**
     * 版本名称，如：1.0.3
     */
    private String versionName;
    
    /**
     * 版本代码，如：1000001
     */
    private Integer versionCode;
    
    /**
     * 平台：harmonyos/android/ios
     */
    private String platform;
    
    /**
     * 是否强制更新：0-否，1-是
     */
    private Boolean isForceUpdate;
    
    /**
     * 是否启用：0-禁用，1-启用
     */
    private Boolean isEnabled;
    
    /**
     * 更新标题
     */
    private String updateTitle;
    
    /**
     * 更新描述
     */
    private String updateDescription;
    
    /**
     * 下载地址
     */
    private String downloadUrl;
    
    /**
     * AppGallery地址
     */
    private String appGalleryUrl;
    
    /**
     * 文件大小（MB）
     */
    private BigDecimal fileSize;
    
    /**
     * 更新日志
     */
    private String changeLog;
    
    /**
     * 最低支持版本代码
     */
    private Integer minSupportVersion;
    
    /**
     * 发布时间
     */
    private LocalDateTime releaseTime;
    
    /**
     * 创建时间
     */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createTime;
    
    /**
     * 更新时间
     */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updateTime;
    
    /**
     * 创建人
     */
    private String creator;
    
    /**
     * 更新人
     */
    private String updater;
}
