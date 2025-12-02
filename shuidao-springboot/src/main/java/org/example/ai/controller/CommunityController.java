package org.example.ai.controller;

import java.util.List;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.CommunityCommentCreateRequest;
import org.example.ai.dto.CommunityCommentInfo;
import org.example.ai.dto.CommunityPostCreateRequest;
import org.example.ai.dto.CommunityPostInfo;
import org.example.ai.dto.CommunityPostPageResult;
import org.example.ai.dto.CommunityPostUpdateRequest;
import org.example.ai.dto.CommunityTopicInfo;
import org.example.ai.dto.UserCommunityStatsInfo;
import org.example.ai.service.CommunityService;
import org.redisson.api.RRateLimiter;
import org.redisson.api.RateIntervalUnit;
import org.redisson.api.RateType;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 社区功能控制器
 */
@Tag(name = "社区", description = "用户社区帖子、评论、点赞功能")
@Slf4j
@RestController
@RequestMapping("/api/community")
@RequiredArgsConstructor
// /* @Valid */ated
public class CommunityController {

    private final CommunityService communityService;
    @Autowired
    private RedissonClient redisson;

    /**
     * 分页查询帖子列表
     */
    @Operation(summary = "查询帖子列表", 
               description = "分页获取社区帖子，支持类型、关键字筛选和排序，通过请求头携帧satoken进行认证")
    @GetMapping("/posts")
    public ApiResponse<CommunityPostPageResult> getPosts(
            @Parameter(description = "页码", example = "1") @RequestParam(defaultValue = "1") /* @Min(1) */ int page,
            @Parameter(description = "每页数量", example = "20") @RequestParam(defaultValue = "20") /* @Min(1) */ int size,
            @Parameter(description = "帖子类型", example = "经验分享") @RequestParam(required = false) String type,
            @Parameter(description = "搜索关键字") @RequestParam(required = false) String keyword,
            @Parameter(description = "地区筛选", example = "湖南省") @RequestParam(required = false) String location,
            @Parameter(description = "排序方式", example = "latest") @RequestParam(defaultValue = "latest") String orderBy) {
        
        // 🔥 从 SaToken 获取当前登录用户ID
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("分页查询帖子列表，用户ID: {}, 页码: {}, 大小: {}, 类型: {}, 关键词: {}, 地区: {}, 排序: {}", 
                userId, page, size, type, keyword, location, orderBy);

        try {
            CommunityPostPageResult result = communityService.getPostsPage(userId, type, keyword, location, orderBy, page, size);
            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("查询帖子列表失败", e);
            return ApiResponse.error("查询帖子列表失败：" + e.getMessage());
        }
    }

    /**
     * 根据ID查询帖子详情
     */
    @Operation(summary = "根据ID查询帖子详情", 
               description = "获取指定帖子的详细信息，包含作者、点赞、收藏等状态，通过请求头携带satoken进行认证")
    @GetMapping("/posts/{postId}")
    public ApiResponse<CommunityPostInfo> getPostById(
            @Parameter(description = "帖子ID", example = "1")
            @PathVariable /* @NotNull */ Long postId) {
        
        // 🔥 从 SaToken 获取当前登录用户ID
        Long userId = StpUtil.getLoginIdAsLong();
        
        log.info("查询帖子详情，帖子ID: {}, 用户ID: {}", postId, userId);

        try {
            // 增加浏览量
            communityService.incrementPostView(postId);
            
            CommunityPostInfo post = communityService.getPostById(postId, userId);
            return ApiResponse.success(post);
        } catch (Exception e) {
            log.error("查询帖子详情失败", e);
            return ApiResponse.error("查询帖子详情失败：" + e.getMessage());
        }
    }

    /**
     * 创建帖子
     */
    @Operation(summary = "创建帖子", 
               description = "发布新的社区帖子，包含标题、内容、类型等，有频率限制，通过请求头携带satoken进行认证")
    @PostMapping("/posts")
    public ApiResponse<CommunityPostInfo> createPost(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(description = "帖子创建请求数据", required = true)
            @RequestBody /* @Valid */ CommunityPostCreateRequest request,
            HttpServletRequest httpRequest) {
        
        // 🔥 从 SaToken 获取当前登录用户ID
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("创建帖子，用户ID: {}, 标题: {}", userId, request.getTitle());

        try {
            // 每个用户每分钟最多发10个帖子
            RRateLimiter limiter = redisson.getRateLimiter("limiter:createPost:" + userId);
            limiter.trySetRate(RateType.OVERALL, 10, 1, RateIntervalUnit.MINUTES);

            if (!limiter.tryAcquire()) {
                return ApiResponse.error("发帖过于频繁，请稍后再试");
            }
            CommunityPostInfo post = communityService.createPost(userId, request, httpRequest);
            return ApiResponse.success(post);
        } catch (Exception e) {
            log.error("创建帖子失败", e);
            return ApiResponse.error("创建帖子失败：" + e.getMessage());
        }
    }

    /**
     * 更新帖子
     */
    @Operation(summary = "更新帖子", 
               description = "更新已发布的帖子内容，只有作者可以更新，通过请求头携带satoken进行认证")
    @PutMapping("/posts/{postId}")
    public ApiResponse<CommunityPostInfo> updatePost(
            @Parameter(description = "帖子ID", example = "1")
            @PathVariable /* @NotNull */ Long postId,
            @RequestBody /* @Valid */ CommunityPostUpdateRequest request) {
        
        // 🔥 从 SaToken 获取当前登录用户ID
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("更新帖子，帖子ID: {}, 用户ID: {}", postId, userId);

        try {
            request.setId(postId);
            CommunityPostInfo post = communityService.updatePost(userId, request);
            return ApiResponse.success(post);
        } catch (Exception e) {
            log.error("更新帖子失败", e);
            return ApiResponse.error("更新帖子失败：" + e.getMessage());
        }
    }

    /**
     * 删除帖子
     */
    @Operation(summary = "删除帖子", 
               description = "删除指定帖子，只有作者或管理员可以删除，通过请求头携带satoken进行认证")
    @DeleteMapping("/posts/{postId}")
    public ApiResponse<Void> deletePost(
            @Parameter(description = "帖子ID", example = "1")
            @PathVariable /* @NotNull */ Long postId) {
        
        // 🔥 从 SaToken 获取当前登录用户ID
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("删除帖子，帖子ID: {}, 用户ID: {}", postId, userId);

        try {
            communityService.deletePost(userId, postId);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("删除帖子失败", e);
            return ApiResponse.error("删除帖子失败：" + e.getMessage());
        }
    }

    /**
     * 点赞/取消点赞帖子
     */
    @Operation(summary = "切换帖子点赞", 
               description = "点赞或取消点赞指定帖子，通过请求头携带satoken进行认证")
    @PostMapping("/posts/{postId}/like")
    public ApiResponse<Void> togglePostLike(
            @Parameter(description = "帖子ID", example = "1")
            @PathVariable /* @NotNull */ Long postId) {
        
        // 🔥 从 SaToken 获取当前登录用户ID
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("切换帖子点赞状态，帖子ID: {}, 用户ID: {}", postId, userId);

        try {
            communityService.togglePostLike(userId, postId);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("切换帖子点赞状态失败", e);
            return ApiResponse.error("操作失败：" + e.getMessage());
        }
    }

    /**
     * 收藏/取消收藏帖子
     */
    @Operation(summary = "切换帖子收藏", 
               description = "收藏或取消收藏指定帖子，通过请求头携带satoken进行认证")
    @PostMapping("/posts/{postId}/bookmark")
    public ApiResponse<Void> togglePostBookmark(
            @Parameter(description = "帖子ID", example = "1")
            @PathVariable /* @NotNull */ Long postId) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("切换帖子收藏状态，帖子ID: {}, 用户ID: {}", postId, userId);

        try {
            communityService.togglePostBookmark(userId, postId);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("切换帖子收藏状态失败", e);
            return ApiResponse.error("操作失败：" + e.getMessage());
        }
    }

    /**
     * 更新帖子评论数（供前端调用）
     */
    @PutMapping("/posts/{postId}/comments")
    public ApiResponse<Void> updatePostCommentsCount(
            @PathVariable /* @NotNull */ Long postId,
            @RequestParam int delta) {
        
        log.info("更新帖子评论数，帖子ID: {}, 变化量: {}", postId, delta);

        try {
            communityService.updatePostCommentsCount(postId, delta);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("更新帖子评论数失败", e);
            return ApiResponse.error("操作失败：" + e.getMessage());
        }
    }

    /**
     * 获取用户发布的帖子
     */
    @GetMapping("/users/{authorId}/posts")
    public ApiResponse<CommunityPostPageResult> getUserPosts(
            @PathVariable /* @NotNull */ Long authorId,
            @RequestParam(defaultValue = "1") /* @Min(1) */ int page,
            @RequestParam(defaultValue = "20") /* @Min(1) */ int size) {
        
        Long currentUserId = StpUtil.getLoginIdAsLong();
        log.info("查询用户发布的帖子，作者ID: {}, 当前用户ID: {}", authorId, currentUserId);

        try {
            CommunityPostPageResult result = communityService.getUserPosts(authorId, currentUserId, page, size);
            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("查询用户帖子失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 获取用户收藏的帖子
     */
    @GetMapping("/bookmarks")
    public ApiResponse<CommunityPostPageResult> getUserBookmarks(
            @RequestParam(defaultValue = "1") /* @Min(1) */ int page,
            @RequestParam(defaultValue = "20") /* @Min(1) */ int size) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("查询用户收藏的帖子，用户ID: {}", userId);

        try {
            CommunityPostPageResult result = communityService.getUserBookmarks(userId, page, size);
            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("查询用户收藏失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 根据标签查询帖子
     */
    @GetMapping("/posts/tag/{tag}")
    public ApiResponse<CommunityPostPageResult> getPostsByTag(
            @PathVariable /* @NotNull */ String tag,
            @RequestParam(defaultValue = "1") /* @Min(1) */ int page,
            @RequestParam(defaultValue = "20") /* @Min(1) */ int size) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("根据标签查询帖子，标签: {}, 用户ID: {}", tag, userId);

        try {
            CommunityPostPageResult result = communityService.getPostsByTag(userId, tag, page, size);
            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("根据标签查询帖子失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 获取热门帖子
     */
    @GetMapping("/posts/hot")
    public ApiResponse<List<CommunityPostInfo>> getHotPosts(
            @RequestParam(defaultValue = "7") int days,
            @RequestParam(defaultValue = "10") int limit) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("查询热门帖子，天数: {}, 限制: {}, 用户ID: {}", days, limit, userId);

        try {
            List<CommunityPostInfo> posts = communityService.getHotPosts(userId, days, limit);
            return ApiResponse.success(posts);
        } catch (Exception e) {
            log.error("查询热门帖子失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 获取话题列表
     */
    @GetMapping("/topics")
    public ApiResponse<List<CommunityTopicInfo>> getTopics() {
        log.info("查询话题列表");

        try {
            List<CommunityTopicInfo> topics = communityService.getTopics();
            return ApiResponse.success(topics);
        } catch (Exception e) {
            log.error("查询话题列表失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 获取热门话题
     */
    @GetMapping("/topics/hot")
    public ApiResponse<List<CommunityTopicInfo>> getHotTopics(
            @RequestParam(defaultValue = "10") int limit) {
        
        log.info("查询热门话题，限制: {}", limit);

        try {
            List<CommunityTopicInfo> topics = communityService.getHotTopics(limit);
            return ApiResponse.success(topics);
        } catch (Exception e) {
            log.error("查询热门话题失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 获取用户社区统计信息
     */
    @GetMapping("/users/{userId}/stats")
    public ApiResponse<UserCommunityStatsInfo> getUserStats(
            @PathVariable /* @NotNull */ Long userId) {
        
        log.info("查询用户社区统计信息，用户ID: {}", userId);

        try {
            UserCommunityStatsInfo stats = communityService.getUserStats(userId);
            return ApiResponse.success(stats);
        } catch (Exception e) {
            log.error("查询用户统计信息失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 获取活跃用户排行榜
     */
    @GetMapping("/users/ranking/active")
    public ApiResponse<List<Object>> getActiveUsersRanking(
            @RequestParam(defaultValue = "10") int limit) {
        
        log.info("查询活跃用户排行榜，限制: {}", limit);

        try {
            List<Object> ranking = communityService.getActiveUsersRanking(limit);
            return ApiResponse.success(ranking);
        } catch (Exception e) {
            log.error("查询活跃用户排行榜失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 获取最受欢迎用户排行榜
     */
    @GetMapping("/users/ranking/popular")
    public ApiResponse<List<Object>> getPopularUsersRanking(
            @RequestParam(defaultValue = "10") int limit) {
        
        log.info("查询最受欢迎用户排行榜，限制: {}", limit);

        try {
            List<Object> ranking = communityService.getPopularUsersRanking(limit);
            return ApiResponse.success(ranking);
        } catch (Exception e) {
            log.error("查询最受欢迎用户排行榜失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    // 管理员功能

    /**
     * 设置精华帖（管理员功能）
     */
    @PutMapping("/admin/posts/{postId}/featured")
    public ApiResponse<Void> setPostFeatured(
            @PathVariable /* @NotNull */ Long postId,
            @RequestParam boolean featured) {
        
        log.info("设置帖子精华状态，帖子ID: {}, 精华: {}", postId, featured);

        try {
            communityService.setPostFeatured(postId, featured);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("设置帖子精华状态失败", e);
            return ApiResponse.error("操作失败：" + e.getMessage());
        }
    }

    /**
     * 设置帖子可见性（管理员功能）
     */
    @PutMapping("/admin/posts/{postId}/visible")
    public ApiResponse<Void> setPostVisible(
            @PathVariable /* @NotNull */ Long postId,
            @RequestParam boolean visible) {
        
        log.info("设置帖子可见性，帖子ID: {}, 可见: {}", postId, visible);

        try {
            communityService.setPostVisible(postId, visible);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("设置帖子可见性失败", e);
            return ApiResponse.error("操作失败：" + e.getMessage());
        }
    }

    /**
     * 获取当前位置信息
     */
    @Operation(summary = "获取当前位置", 
               description = "获取用户当前位置信息，支持前端GPS定位和后端IP定位")
    @GetMapping("/location")
    public ApiResponse<String> getCurrentLocation(
            @Parameter(description = "前端GPS定位结果") @RequestParam(required = false) String gpsLocation,
            HttpServletRequest request) {
        
        log.info("获取当前位置，GPS定位: {}", gpsLocation);

        try {
            String location = communityService.determineUserLocation(gpsLocation, request);
            return ApiResponse.success(location);
        } catch (Exception e) {
            log.error("获取位置信息失败", e);
            return ApiResponse.error("获取位置信息失败：" + e.getMessage());
        }
    }

    // ===================
    // 评论相关API
    // ===================

    /**
     * 获取帖子的评论列表
     */
    @Operation(summary = "获取帖子评论", 
               description = "获取指定帖子的所有评论，包含回复和点赞信息，通过请求头携带satoken进行认证")
    @GetMapping("/posts/{postId}/comments")
    public ApiResponse<List<CommunityCommentInfo>> getPostComments(
            @Parameter(description = "帖子ID", example = "1")
            @PathVariable /* @NotNull */ Long postId) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("获取帖子评论列表，帖子ID: {}, 用户ID: {}", postId, userId);

        try {
            List<CommunityCommentInfo> comments = communityService.getPostComments(postId, userId);
            return ApiResponse.success(comments);
        } catch (Exception e) {
            log.error("获取评论列表失败", e);
            return ApiResponse.error("查询失败：" + e.getMessage());
        }
    }

    /**
     * 创建评论
     */
    @Operation(summary = "创建评论", 
               description = "在帖子下发表评论或回复其他评论，通过请求头携带satoken进行认证")
    @PostMapping("/comments")
    public ApiResponse<CommunityCommentInfo> createComment(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(description = "评论创建请求数据", required = true)
            @RequestBody /* @Valid */ CommunityCommentCreateRequest request) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("创建评论，用户ID: {}, 帖子ID: {}", userId, request.getPostId());

        try {
            CommunityCommentInfo comment = communityService.createComment(userId, request);
            return ApiResponse.success(comment);
        } catch (Exception e) {
            log.error("创建评论失败", e);
            return ApiResponse.error("创建失败：" + e.getMessage());
        }
    }

    /**
     * 删除评论
     */
    @Operation(summary = "删除评论", 
               description = "删除指定评论，只有作者或管理员可以删除，通过请求头携带satoken进行认证")
    @DeleteMapping("/comments/{commentId}")
    public ApiResponse<Void> deleteComment(
            @Parameter(description = "评论ID", example = "1")
            @PathVariable /* @NotNull */ Long commentId) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("删除评论，评论ID: {}, 用户ID: {}", commentId, userId);

        try {
            communityService.deleteComment(userId, commentId);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("删除评论失败", e);
            return ApiResponse.error("删除失败：" + e.getMessage());
        }
    }

    /**
     * 点赞/取消点赞评论
     */
    @Operation(summary = "切换评论点赞", 
               description = "点赞或取消点赞指定评论，通过请求头携带satoken进行认证")
    @PostMapping("/comments/{commentId}/like")
    public ApiResponse<Void> toggleCommentLike(
            @Parameter(description = "评论ID", example = "1")
            @PathVariable /* @NotNull */ Long commentId) {
        
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("切换评论点赞状态，评论ID: {}, 用户ID: {}", commentId, userId);

        try {
            communityService.toggleCommentLike(userId, commentId);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("切换评论点赞状态失败", e);
            return ApiResponse.error("操作失败：" + e.getMessage());
        }
    }
}




