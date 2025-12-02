package org.example.ai.dto;

import java.math.BigDecimal;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * APP版本创建请求DTO
 */
@Data
@Schema(description = "APP版本创建请求")
public class AppVersionCreateRequest {
    
    @NotBlank(message = "版本名称不能为空")
    @Schema(description = "版本名称", example = "1.0.4", required = true)
    private String versionName;
    
    @NotNull(message = "版本代码不能为空")
    @Schema(description = "版本代码", example = "1000002", required = true)
    private Integer versionCode;
    
    @NotBlank(message = "平台不能为空")
    @Schema(description = "平台", example = "harmonyos", required = true)
    private String platform;
    
    @Schema(description = "是否强制更新", example = "false")
    private Boolean isForceUpdate = false;
    
    @Schema(description = "是否启用", example = "true")
    private Boolean isEnabled = true;
    
    @NotBlank(message = "更新标题不能为空")
    @Schema(description = "更新标题", example = "发现新版本 v1.0.4", required = true)
    private String updateTitle;
    
    @Schema(description = "更新描述")
    private String updateDescription;
    
    @Schema(description = "下载地址")
    private String downloadUrl;
    
    @Schema(description = "AppGallery地址")
    private String appGalleryUrl;
    
    @Schema(description = "文件大小(MB)", example = "25.8")
    private BigDecimal fileSize;
    
    @Schema(description = "更新日志")
    private String changeLog;
    
    @Schema(description = "最低支持版本代码")
    private Integer minSupportVersion;
}
