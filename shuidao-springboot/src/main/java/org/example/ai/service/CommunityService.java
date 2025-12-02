package org.example.ai.service;

import java.util.List;

import org.example.ai.dto.CommunityCommentCreateRequest;
import org.example.ai.dto.CommunityCommentInfo;
import org.example.ai.dto.CommunityPostCreateRequest;
import org.example.ai.dto.CommunityPostInfo;
import org.example.ai.dto.CommunityPostPageResult;
import org.example.ai.dto.CommunityPostUpdateRequest;
import org.example.ai.dto.CommunityTopicInfo;
import org.example.ai.dto.UserCommunityStatsInfo;

import jakarta.servlet.http.HttpServletRequest;

/**
 * 社区服务接口
 */
public interface CommunityService {

    /**
     * 分页查询帖子列表
     */
    CommunityPostPageResult getPostsPage(Long userId, String type, String keyword, String location, String orderBy, int page, int size);

    /**
     * 根据ID查询帖子详情
     */
    CommunityPostInfo getPostById(Long postId, Long userId);

    /**
     * 创建帖子
     */
    CommunityPostInfo createPost(Long userId, CommunityPostCreateRequest request, HttpServletRequest httpRequest);

    /**
     * 更新帖子
     */
    CommunityPostInfo updatePost(Long userId, CommunityPostUpdateRequest request);

    /**
     * 删除帖子
     */
    void deletePost(Long userId, Long postId);

    /**
     * 点赞/取消点赞帖子
     */
    void togglePostLike(Long userId, Long postId);

    /**
     * 收藏/取消收藏帖子
     */
    void togglePostBookmark(Long userId, Long postId);

    /**
     * 增加帖子浏览量
     */
    void incrementPostView(Long postId);

    /**
     * 更新帖子评论数
     */
    void updatePostCommentsCount(Long postId, int delta);

    /**
     * 获取用户发布的帖子
     */
    CommunityPostPageResult getUserPosts(Long authorId, Long currentUserId, int page, int size);

    /**
     * 获取用户收藏的帖子
     */
    CommunityPostPageResult getUserBookmarks(Long userId, int page, int size);

    /**
     * 根据标签查询帖子
     */
    CommunityPostPageResult getPostsByTag(Long userId, String tag, int page, int size);

    /**
     * 获取热门帖子
     */
    List<CommunityPostInfo> getHotPosts(Long userId, int days, int limit);

    /**
     * 获取话题列表
     */
    List<CommunityTopicInfo> getTopics();

    /**
     * 获取热门话题
     */
    List<CommunityTopicInfo> getHotTopics(int limit);

    /**
     * 获取用户社区统计信息
     */
    UserCommunityStatsInfo getUserStats(Long userId);

    /**
     * 获取活跃用户排行榜
     */
    List<Object> getActiveUsersRanking(int limit);

    /**
     * 获取最受欢迎用户排行榜
     */
    List<Object> getPopularUsersRanking(int limit);

    /**
     * 管理员设置精华帖
     */
    void setPostFeatured(Long postId, boolean featured);

    /**
     * 管理员隐藏/显示帖子
     */
    void setPostVisible(Long postId, boolean visible);

    // ===================
    // 评论相关方法
    // ===================

    /**
     * 获取帖子的评论列表
     */
    List<CommunityCommentInfo> getPostComments(Long postId, Long userId);

    /**
     * 创建评论
     */
    CommunityCommentInfo createComment(Long userId, CommunityCommentCreateRequest request);

    /**
     * 删除评论
     */
    void deleteComment(Long userId, Long commentId);

    /**
     * 点赞/取消点赞评论
     */
    void toggleCommentLike(Long userId, Long commentId);

    // ===================
    // 管理员统计功能
    // ===================

    /**
     * 获取社区统计数据（管理员）
     */
    java.util.Map<String, Object> getCommunityStats();

    /**
     * 获取社区活跃度趋势（管理员）
     */
    java.util.Map<String, Object> getCommunityActivityTrend(int days);

    /**
     * 获取帖子分页列表（管理员）
     */
    java.util.Map<String, Object> getPostsPage(java.util.Map<String, Object> params);

    /**
     * 确定用户位置信息
     */
    String determineUserLocation(String gpsLocation, HttpServletRequest request);

}

