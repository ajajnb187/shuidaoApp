package org.example.ai.entity;

import java.time.LocalDateTime;
import java.util.List;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;

import lombok.Data;
import lombok.experimental.Accessors;

/**
 * 社区帖子实体类
 */
@Data
@Accessors(chain = true)
@TableName("community_posts")
public class CommunityPost {

    @TableId(value = "id", type = IdType.AUTO)
    private Long id;

    /**
     * 发布用户ID
     */
    @TableField("user_id")
    private Long userId;

    /**
     * 帖子类型：experience经验分享,question问题求助,discussion讨论,news资讯
     */
    @TableField("type")
    private String type;

    /**
     * 帖子标题
     */
    @TableField("title")
    private String title;

    /**
     * 帖子内容
     */
    @TableField("content")
    private String content;

    /**
     * 图片URL列表（JSON数组）
     */
    @TableField("images")
    private String images;

    /**
     * 标签列表（JSON数组）
     */
    @TableField("tags")
    private String tags;

    /**
     * 发布地点
     */
    @TableField("location")
    private String location;

    /**
     * 检测结果原始文本（AI检测输出的病虫害名称和置信度信息）
     * 格式示例："水稻稻瘟病（疑似） 置信度: 85.2%"
     */
    @TableField("detection_result")
    private String detectionResult;

    /**
     * 点赞数
     */
    @TableField("likes_count")
    private Integer likesCount;

    /**
     * 评论数（前端维护）
     */
    @TableField("comments_count")
    private Integer commentsCount;

    /**
     * 浏览量
     */
    @TableField("views_count")
    private Integer viewsCount;

    /**
     * 状态：1正常，0隐藏，-1删除
     */
    @TableField("status")
    private Integer status;

    /**
     * 是否精华：1是，0否
     */
    @TableField("is_featured")
    private Integer isFeatured;

    /**
     * 是否私密（仅自己可见）：1是，0否
     * 当检测到敏感内容时自动设置为1
     */
    @TableField("is_private")
    private Integer isPrivate;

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

    // 非数据库字段，用于返回给前端
    /**
     * 作者姓名
     */
    @TableField(exist = false)
    private String authorName;

    /**
     * 作者头像
     */
    @TableField(exist = false)
    private String authorAvatar;

    /**
     * 图片URL列表（解析后）
     */
    @TableField(exist = false)
    private List<String> imageList;

    /**
     * 标签列表（解析后）
     */
    @TableField(exist = false)
    private List<String> tagList;

    /**
     * 当前用户是否已点赞
     */
    @TableField(exist = false)
    private Boolean isLiked;

    /**
     * 当前用户是否已收藏
     */
    @TableField(exist = false)
    private Boolean isBookmarked;
}

