package org.example.ai.dto;

import java.time.LocalDateTime;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 应用版本信息DTO
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "应用版本信息")
public class AppVersionInfo {
    
    @Schema(description = "版本号", example = "1.0.3")
    private String versionName;
    
    @Schema(description = "版本代码", example = "1000001")
    private Integer versionCode;
    
    @Schema(description = "是否需要更新", example = "true")
    private Boolean needUpdate;
    
    @Schema(description = "是否强制更新", example = "false")
    private Boolean forceUpdate;
    
    @Schema(description = "更新标题", example = "发现新版本")
    private String updateTitle;
    
    @Schema(description = "更新描述")
    private String updateDescription;
    
    @Schema(description = "下载地址")
    private String downloadUrl;
    
    @Schema(description = "AppGallery下载地址")
    private String appGalleryUrl;
    
    @Schema(description = "更新时间")
    private LocalDateTime updateTime;
    
    @Schema(description = "文件大小(MB)", example = "25.5")
    private Double fileSize;
    
    @Schema(description = "更新日志")
    private String changeLog;
}
