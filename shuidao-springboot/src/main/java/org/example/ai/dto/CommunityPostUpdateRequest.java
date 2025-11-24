package org.example.ai.dto;

import lombok.Data;

// import javax.validation.constraints.NotBlank;
// import javax.validation.constraints.NotNull;
// import javax.validation.constraints.Size;
import java.util.List;

/**
 * 更新社区帖子请求DTO
 */
@Data
public class CommunityPostUpdateRequest {

    /**
     * 帖子ID
     */
    // @NotNull(message = "帖子ID不能为空")
    private Long id;

    /**
     * 帖子类型：experience经验分享,question问题求助,discussion讨论,news资讯
     */
    // @NotBlank(message = "帖子类型不能为空")
    private String type;

    /**
     * 帖子标题
     */
    // @NotBlank(message = "帖子标题不能为空")
    // @Size(max = 200, message = "标题长度不能超过200字符")
    private String title;

    /**
     * 帖子内容
     */
    // @NotBlank(message = "帖子内容不能为空")
    // @Size(max = 5000, message = "内容长度不能超过5000字符")
    private String content;

    /**
     * 图片URL列表
     */
    private List<String> images;

    /**
     * 标签列表
     */
    private List<String> tags;

    /**
     * 发布地点
     */
    // @Size(max = 200, message = "地点长度不能超过200字符")
    private String location;
}




