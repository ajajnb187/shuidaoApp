package org.example.ai.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.UpdateWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.example.ai.dto.*;
import org.example.ai.entity.*;
import org.example.ai.mapper.*;
import org.example.ai.service.AIContentModerationService;
import org.example.ai.service.AsyncCommunityService;
import org.example.ai.service.CommunityService;
import org.example.ai.service.GeocodingService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import cn.dev33.satoken.stp.StpUtil;

import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 社区服务实现类
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class CommunityServiceImpl implements CommunityService {

    private final CommunityPostMapper postMapper;
    private final CommunityLikeMapper likeMapper;
    private final CommunityBookmarkMapper bookmarkMapper;
    private final CommunityTopicMapper topicMapper;
    private final UserCommunityStatsMapper statsMapper;
    private final CommunityCommentMapper commentMapper;
    private final CommunityCommentLikeMapper commentLikeMapper;
    private final ObjectMapper objectMapper;
    private final RedisTemplate<String, Object> redisTemplate;
    
    @Autowired
    private GeocodingService geocodingService;
    
    @Autowired
    private AIContentModerationService aiModerationService;
    
    @Autowired
    private AsyncCommunityService asyncCommunityService;

    private static final DateTimeFormatter DATE_TIME_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    @Override
    public CommunityPostPageResult getPostsPage(Long userId, String type, String keyword, String location, String orderBy, int page, int size) {
        Page<CommunityPost> pageObj = new Page<>(page, size);
        Page<CommunityPost> result = postMapper.selectPageWithUserInfo(pageObj, userId, type, keyword, location, orderBy);
        
        List<CommunityPostInfo> posts = result.getRecords().stream()
                .map(this::convertToPostInfo)
                .collect(Collectors.toList());
        
        return buildPageResult(posts, result);
    }

    @Override
    public CommunityPostInfo getPostById(Long postId, Long userId) {
        CommunityPost post = postMapper.selectByIdWithUserInfo(postId, userId);
        if (post == null) {
            throw new RuntimeException("帖子不存在");
        }
        return convertToPostInfo(post);
    }

    @Override
    @Transactional
    public CommunityPostInfo createPost(Long userId, CommunityPostCreateRequest request, HttpServletRequest httpRequest) {
        // 初始化用户统计
        statsMapper.initUserStats(userId);
        
        log.info("📝 开始创建帖子 - 用户ID: {}, 标题: {}", userId, request.getTitle());
        
        // 🚀 优化：先插入帖子基本信息，立即返回成功，AI审核和定位异步处理
        // 初始状态：is_private=0（公开），后续AI审核后可能更新为1（私密）
        
        // 使用前端传来的定位（如果有），后端定位异步处理
        String initialLocation = (request.getLocation() != null && !request.getLocation().trim().isEmpty()) 
            ? request.getLocation() : null;
        
        CommunityPost post = new CommunityPost()
                .setUserId(userId)
                .setType(request.getType())
                .setTitle(request.getTitle())
                .setContent(request.getContent())
                .setLocation(initialLocation)  // 先使用前端定位
                .setLikesCount(0)
                .setCommentsCount(0)
                .setViewsCount(0)
                .setStatus(1)
                .setIsFeatured(0)
                .setIsPrivate(0)  // 初始为公开，AI审核后可能更新为私密
                .setCreateTime(java.time.LocalDateTime.now());

        // 处理图片列表
        if (request.getImages() != null && !request.getImages().isEmpty()) {
            try {
                post.setImages(objectMapper.writeValueAsString(request.getImages()));
            } catch (JsonProcessingException e) {
                log.error("序列化图片列表失败", e);
            }
        }

        // 处理标签列表
        if (request.getTags() != null && !request.getTags().isEmpty()) {
            try {
                post.setTags(objectMapper.writeValueAsString(request.getTags()));
                // 更新相关话题的帖子数量
                updateTopicsPostCount(request.getTags(), 1);
            } catch (JsonProcessingException e) {
                log.error("序列化标签列表失败", e);
            }
        }

        postMapper.insert(post);
        
        // 更新用户统计
        statsMapper.updatePostsCount(userId, 1);
        
        log.info("✅ 帖子创建成功（基本信息）- 帖子ID: {}", post.getId());
        
        // 🚀 异步处理AI审核和定位（不阻塞返回）
        log.info("🔄 触发异步处理：AI审核 + 定位优化...");
        
        // 🔥 关键：在同步方法中提取IP地址，避免异步访问已回收的Request对象
        String clientIp = null;
        try {
            clientIp = org.example.ai.utils.IpUtils.getRealIp(httpRequest);
            log.info("📍 提取客户端IP: {}", clientIp);
        } catch (Exception e) {
            log.warn("⚠️ 提取IP失败: {}", e.getMessage());
        }
        
        asyncCommunityService.processPostModeration(
            post.getId(), 
            request.getTitle(), 
            request.getContent(), 
            request.getLocation(), 
            clientIp  // 传递IP字符串而不是Request对象
        );
        
        // 立即返回帖子信息，不等待异步处理完成
        return getPostById(post.getId(), userId);
    }
    
    /**
     * 确定最终位置信息（前端GPS优先，后端IP备选）
     */
    private String determineLocation(String frontendLocation, HttpServletRequest request) {
        log.info("📍 [定位] 开始处理定位信息...");
        
        // 1. 优先使用前端传来的定位
        if (frontendLocation != null && !frontendLocation.trim().isEmpty()) {
            log.info("✅ [定位] 使用前端GPS定位: {}", frontendLocation);
            return frontendLocation.trim();
        }
        
        // 2. 前端未提供定位，使用后端IP定位备选方案
        log.info("⚠️ [定位] 前端未提供定位，尝试后端IP定位...");
        
        try {
            String ipLocation = geocodingService.getLocationByIP(request);
            if (ipLocation != null && !"未知位置".equals(ipLocation)) {
                log.info("✅ [定位] 后端IP定位成功: {}", ipLocation);
                return ipLocation;
            } else {
                log.warn("⚠️ [定位] 后端IP定位失败");
            }
        } catch (Exception e) {
            log.error("❌ [定位] 后端IP定位异常: {}", e.getMessage(), e);
        }
        
        // 3. 所有定位方式都失败，返回空
        log.warn("❌ [定位] 所有定位方式都失败，不设置位置信息");
        return null;
    }

    @Override
    public String determineUserLocation(String gpsLocation, HttpServletRequest request) {
        return determineLocation(gpsLocation, request);
    }

    @Override
    @Transactional
    public CommunityPostInfo updatePost(Long userId, CommunityPostUpdateRequest request) {
        CommunityPost existingPost = postMapper.selectById(request.getId());
        if (existingPost == null) {
            throw new RuntimeException("帖子不存在");
        }
        if (!existingPost.getUserId().equals(userId)) {
            throw new RuntimeException("无权限修改此帖子");
        }

        // 获取原有标签用于后续更新话题计数
        List<String> oldTags = parseTagsFromJson(existingPost.getTags());

        CommunityPost post = new CommunityPost()
                .setId(request.getId())
                .setType(request.getType())
                .setTitle(request.getTitle())
                .setContent(request.getContent())
                .setLocation(request.getLocation());

        // 处理图片列表
        if (request.getImages() != null) {
            try {
                post.setImages(objectMapper.writeValueAsString(request.getImages()));
            } catch (JsonProcessingException e) {
                log.error("序列化图片列表失败", e);
            }
        }

        // 处理标签列表
        if (request.getTags() != null) {
            try {
                post.setTags(objectMapper.writeValueAsString(request.getTags()));
                // 更新话题计数：减少旧标签，增加新标签
                if (!oldTags.isEmpty()) {
                    updateTopicsPostCount(oldTags, -1);
                }
                if (!request.getTags().isEmpty()) {
                    updateTopicsPostCount(request.getTags(), 1);
                }
            } catch (JsonProcessingException e) {
                log.error("序列化标签列表失败", e);
            }
        }

        postMapper.updateById(post);
        return getPostById(request.getId(), userId);
    }

    @Override
    @Transactional
    public void deletePost(Long userId, Long postId) {
        CommunityPost post = postMapper.selectById(postId);
        if (post == null) {
            throw new RuntimeException("帖子不存在");
        }
        
        // 检查权限：管理员或帖子作者可以删除
        boolean isAdmin = isUserAdmin();
        boolean isOwner = post.getUserId().equals(userId);
        
        if (!isAdmin && !isOwner) {
            log.warn("无权限删除帖子 - 用户ID: {}, 帖子ID: {}, 帖子作者ID: {}, 是否管理员: {}", 
                    userId, postId, post.getUserId(), isAdmin);
            throw new RuntimeException("无权限删除此帖子");
        }
        
        log.info("删除帖子 - 用户ID: {}, 帖子ID: {}, 是否管理员: {}, 是否作者: {}", 
                userId, postId, isAdmin, isOwner);

        // 软删除
        UpdateWrapper<CommunityPost> wrapper = new UpdateWrapper<>();
        wrapper.eq("id", postId)
               .set("status", -1);
        postMapper.update(null, wrapper);

        // 更新用户统计
        statsMapper.updatePostsCount(userId, -1);
        
        // 减少话题计数
        List<String> tags = parseTagsFromJson(post.getTags());
        if (!tags.isEmpty()) {
            updateTopicsPostCount(tags, -1);
        }
    }

    @Override
    @Transactional
    @CacheEvict(value = "hotPosts", allEntries = true) // 点赞会影响热门帖子排序
    public void togglePostLike(Long userId, Long postId) {
        // 检查是否已点赞
        boolean isLiked = likeMapper.existsByUserIdAndPostId(userId, postId) > 0;
        
        CommunityPost post = postMapper.selectById(postId);
        if (post == null) {
            throw new RuntimeException("帖子不存在");
        }

        if (isLiked) {
            // 取消点赞
            likeMapper.deleteByUserIdAndPostId(userId, postId);
            postMapper.updateLikesCount(postId, -1);
            statsMapper.updateLikesReceived(post.getUserId(), -1);
            statsMapper.updateLikesGiven(userId, -1);
        } else {
            // 添加点赞
            CommunityLike like = new CommunityLike()
                    .setUserId(userId)
                    .setPostId(postId);
            likeMapper.insert(like);
            postMapper.updateLikesCount(postId, 1);
            statsMapper.updateLikesReceived(post.getUserId(), 1);
            statsMapper.updateLikesGiven(userId, 1);
        }
        
        // 初始化用户统计
        statsMapper.initUserStats(userId);
        statsMapper.initUserStats(post.getUserId());
        
        // 清除用户统计缓存
        evictUserStatsCache(userId);
        evictUserStatsCache(post.getUserId());
    }

    @Override
    @Transactional
    public void togglePostBookmark(Long userId, Long postId) {
        // 检查是否已收藏
        boolean isBookmarked = bookmarkMapper.existsByUserIdAndPostId(userId, postId) > 0;
        
        if (isBookmarked) {
            // 取消收藏
            bookmarkMapper.deleteByUserIdAndPostId(userId, postId);
            statsMapper.updateBookmarksCount(userId, -1);
        } else {
            // 添加收藏
            CommunityBookmark bookmark = new CommunityBookmark()
                    .setUserId(userId)
                    .setPostId(postId);
            bookmarkMapper.insert(bookmark);
            statsMapper.updateBookmarksCount(userId, 1);
        }
        
        // 初始化用户统计
        statsMapper.initUserStats(userId);
    }

    @Override
    public void incrementPostView(Long postId) {
        postMapper.incrementViewCount(postId);
        
        // 更新作者的浏览量统计
        CommunityPost post = postMapper.selectById(postId);
        if (post != null) {
            statsMapper.initUserStats(post.getUserId());
            statsMapper.updateViewsReceived(post.getUserId(), 1);
        }
    }

    @Override
    public void updatePostCommentsCount(Long postId, int delta) {
        postMapper.updateCommentsCount(postId, delta);
    }

    @Override
    public CommunityPostPageResult getUserPosts(Long authorId, Long currentUserId, int page, int size) {
        Page<CommunityPost> pageObj = new Page<>(page, size);
        Page<CommunityPost> result = postMapper.selectPageByAuthor(pageObj, authorId, currentUserId);
        
        List<CommunityPostInfo> posts = result.getRecords().stream()
                .map(this::convertToPostInfo)
                .collect(Collectors.toList());
        
        return buildPageResult(posts, result);
    }

    @Override
    public CommunityPostPageResult getUserBookmarks(Long userId, int page, int size) {
        Page<CommunityPost> pageObj = new Page<>(page, size);
        Page<CommunityPost> result = postMapper.selectPageByBookmarks(pageObj, userId);
        
        List<CommunityPostInfo> posts = result.getRecords().stream()
                .map(this::convertToPostInfo)
                .collect(Collectors.toList());
        
        return buildPageResult(posts, result);
    }

    @Override
    public CommunityPostPageResult getPostsByTag(Long userId, String tag, int page, int size) {
        Page<CommunityPost> pageObj = new Page<>(page, size);
        String tagJson = "\"" + tag + "\""; // JSON格式的标签
        Page<CommunityPost> result = postMapper.selectPageByTag(pageObj, userId, tagJson);
        
        List<CommunityPostInfo> posts = result.getRecords().stream()
                .map(this::convertToPostInfo)
                .collect(Collectors.toList());
        
        return buildPageResult(posts, result);
    }

    @Override
    @Cacheable(value = "hotPosts", key = "#userId + '_' + #days + '_' + #limit", unless = "#result == null || #result.isEmpty()")
    public List<CommunityPostInfo> getHotPosts(Long userId, int days, int limit) {
        log.info("获取热门帖子(从数据库), userId={}, days={}, limit={}", userId, days, limit);
        List<CommunityPost> hotPosts = postMapper.selectHotPosts(userId, days, limit);
        return hotPosts.stream()
                .map(this::convertToPostInfo)
                .collect(Collectors.toList());
    }

    @Override
    public List<CommunityTopicInfo> getTopics() {
        List<CommunityTopic> topics = topicMapper.selectEnabledTopics();
        return topics.stream()
                .map(this::convertToTopicInfo)
                .collect(Collectors.toList());
    }

    @Override
    public List<CommunityTopicInfo> getHotTopics(int limit) {
        List<CommunityTopic> topics = topicMapper.selectHotTopics(limit);
        return topics.stream()
                .map(this::convertToTopicInfo)
                .collect(Collectors.toList());
    }

    @Override
    @Cacheable(value = "userStats", key = "#userId", unless = "#result == null")
    public UserCommunityStatsInfo getUserStats(Long userId) {
        log.info("获取用户统计信息(从数据库), userId={}", userId);
        UserCommunityStats stats = statsMapper.selectByUserId(userId);
        if (stats == null) {
            // 如果统计不存在，初始化并返回默认值
            statsMapper.initUserStats(userId);
            stats = new UserCommunityStats()
                    .setUserId(userId)
                    .setPostsCount(0)
                    .setLikesReceived(0)
                    .setLikesGiven(0)
                    .setBookmarksCount(0)
                    .setViewsReceived(0);
        }
        
        return convertToUserStatsInfo(stats);
    }

    @Override
    public List<Object> getActiveUsersRanking(int limit) {
        return statsMapper.selectActiveUsersRanking(limit);
    }

    @Override
    public List<Object> getPopularUsersRanking(int limit) {
        return statsMapper.selectPopularUsersRanking(limit);
    }

    @Override
    @Transactional
    public void setPostFeatured(Long postId, boolean featured) {
        UpdateWrapper<CommunityPost> wrapper = new UpdateWrapper<>();
        wrapper.eq("id", postId)
               .set("is_featured", featured ? 1 : 0);
        postMapper.update(null, wrapper);
    }

    @Override
    @Transactional
    public void setPostVisible(Long postId, boolean visible) {
        UpdateWrapper<CommunityPost> wrapper = new UpdateWrapper<>();
        wrapper.eq("id", postId)
               .set("status", visible ? 1 : 0);
        postMapper.update(null, wrapper);
    }

    // 私有辅助方法

    private CommunityPostInfo convertToPostInfo(CommunityPost post) {
        CommunityPostInfo info = new CommunityPostInfo();
        info.setId(String.valueOf(post.getId()));
        info.setAuthorId(String.valueOf(post.getUserId()));
        info.setAuthorName(post.getAuthorName());
        info.setAuthorAvatar(post.getAuthorAvatar());
        info.setType(post.getType());
        info.setTitle(post.getTitle());
        info.setContent(post.getContent());
        info.setLocation(post.getLocation());
        info.setLikes(post.getLikesCount());
        info.setComments(post.getCommentsCount());
        info.setViews(post.getViewsCount());
        info.setIsLiked(post.getIsLiked());
        info.setIsBookmarked(post.getIsBookmarked());
        info.setIsFeatured(post.getIsFeatured() != null && post.getIsFeatured() == 1);
        info.setIsPrivate(post.getIsPrivate() != null && post.getIsPrivate() == 1);  // 🔒 映射私密状态
        info.setVisible(post.getStatus() != null && post.getStatus() == 1);
        
        // 🔥 添加日志验证评论数统计
        log.info("📊 帖子ID={}, 标题={}, 评论数={}, 点赞数={}, 浏览量={}, 私密={}", 
            post.getId(), post.getTitle(), post.getCommentsCount(), post.getLikesCount(), post.getViewsCount(), post.getIsPrivate());
        
        // 处理图片列表
        info.setImages(parseImagesFromJson(post.getImages()));
        
        // 处理标签列表
        info.setTags(parseTagsFromJson(post.getTags()));
        
        // 格式化时间
        if (post.getCreateTime() != null) {
            info.setCreateTime(post.getCreateTime().format(DATE_TIME_FORMATTER));
        }
        if (post.getUpdateTime() != null) {
            info.setUpdateTime(post.getUpdateTime().format(DATE_TIME_FORMATTER));
        }
        
        return info;
    }

    private CommunityTopicInfo convertToTopicInfo(CommunityTopic topic) {
        CommunityTopicInfo info = new CommunityTopicInfo();
        info.setId(String.valueOf(topic.getId()));
        info.setName(topic.getName());
        info.setDescription(topic.getDescription());
        info.setColor(topic.getColor());
        info.setPostCount(topic.getPostCount());
        info.setFollowerCount(topic.getFollowerCount());
        info.setIsFollowing(topic.getIsFollowing());
        return info;
    }

    private UserCommunityStatsInfo convertToUserStatsInfo(UserCommunityStats stats) {
        UserCommunityStatsInfo info = new UserCommunityStatsInfo();
        info.setPostsCount(stats.getPostsCount());
        info.setLikesReceived(stats.getLikesReceived());
        info.setLikesGiven(stats.getLikesGiven());
        info.setBookmarksCount(stats.getBookmarksCount());
        info.setViewsReceived(stats.getViewsReceived());
        info.setFollowersCount(0); // 暂未实现关注功能
        info.setFollowingCount(0);
        return info;
    }

    private List<String> parseImagesFromJson(String imagesJson) {
        if (imagesJson == null || imagesJson.isEmpty()) {
            return new ArrayList<>();
        }
        try {
            return objectMapper.readValue(imagesJson, new TypeReference<List<String>>() {});
        } catch (JsonProcessingException e) {
            log.error("解析图片JSON失败: {}", imagesJson, e);
            return new ArrayList<>();
        }
    }

    private List<String> parseTagsFromJson(String tagsJson) {
        if (tagsJson == null || tagsJson.isEmpty()) {
            return new ArrayList<>();
        }
        try {
            return objectMapper.readValue(tagsJson, new TypeReference<List<String>>() {});
        } catch (JsonProcessingException e) {
            log.error("解析标签JSON失败: {}", tagsJson, e);
            return new ArrayList<>();
        }
    }

    private void updateTopicsPostCount(List<String> tagNames, int delta) {
        for (String tagName : tagNames) {
            CommunityTopic topic = topicMapper.selectByName(tagName);
            if (topic != null) {
                topicMapper.updatePostCount(topic.getId(), delta);
            }
        }
    }

    private CommunityPostPageResult buildPageResult(List<CommunityPostInfo> posts, Page<CommunityPost> page) {
        CommunityPostPageResult result = new CommunityPostPageResult();
        result.setPosts(posts);
        result.setCurrentPage((int) page.getCurrent());
        result.setPageSize((int) page.getSize());
        result.setTotal(page.getTotal());
        result.setTotalPages((int) page.getPages());
        result.setHasNext(page.hasNext());
        result.setHasPrevious(page.hasPrevious());
        return result;
    }

    // ===================
    // 评论相关方法实现
    // ===================

    @Override
    @Cacheable(value = "postComments", key = "#postId + '_' + #userId", unless = "#result == null || #result.isEmpty()")
    public List<CommunityCommentInfo> getPostComments(Long postId, Long userId) {
        log.info("获取帖子评论列表(从数据库), postId={}, userId={}", postId, userId);
        
        List<CommunityComment> comments = commentMapper.selectByPostIdWithUserInfo(postId, userId);
        
        // 组织评论树结构（主评论和回复）
        List<CommunityCommentInfo> mainComments = new ArrayList<>();
        for (CommunityComment comment : comments) {
            if (comment.getParentId() == null) {
                // 主评论
                CommunityCommentInfo commentInfo = convertToCommentInfo(comment);
                commentInfo.setReplies(new ArrayList<>());
                mainComments.add(commentInfo);
            }
        }
        
        // 添加回复到对应的主评论
        for (CommunityComment comment : comments) {
            if (comment.getParentId() != null) {
                // 这是回复
                CommunityCommentInfo replyInfo = convertToCommentInfo(comment);
                
                // 找到父评论并添加回复
                for (CommunityCommentInfo mainComment : mainComments) {
                    if (mainComment.getId().equals(String.valueOf(comment.getParentId()))) {
                        mainComment.getReplies().add(replyInfo);
                        break;
                    }
                }
            }
        }
        
        return mainComments;
    }

    @Override
    @Transactional
    public CommunityCommentInfo createComment(Long userId, CommunityCommentCreateRequest request) {
        log.info("创建评论, userId={}, postId={}, content={}", userId, request.getPostId(), request.getContent());
        
        // 检查帖子是否存在
        CommunityPost post = postMapper.selectById(request.getPostId());
        if (post == null) {
            throw new RuntimeException("帖子不存在");
        }
        
        // 创建评论
        CommunityComment comment = new CommunityComment()
                .setPostId(request.getPostId())
                .setUserId(userId)
                .setParentId(request.getParentId())
                .setContent(request.getContent())
                .setLikesCount(0)
                .setStatus(1)
                .setCreateTime(java.time.LocalDateTime.now());  // 🔥 设置创建时间
        
        commentMapper.insert(comment);
        
        // 更新帖子的评论数
        postMapper.updateCommentsCount(request.getPostId(), 1);
        
        // 清除该帖子的评论缓存
        evictPostCommentsCache(request.getPostId());
        
        // 🔥 必须重新查询才能获取用户信息（通过JOIN）
        log.info("🔍 重新查询postId={}, 刚创建的评论ID={}", request.getPostId(), comment.getId());
        
        // 查询刚创建的评论（包含用户信息）
        List<CommunityComment> comments = commentMapper.selectByPostIdWithUserInfo(request.getPostId(), userId);
        log.info("📦 查询到评论数量: {}", comments.size());
        
        for (CommunityComment c : comments) {
            log.info("  评论: id={}, authorName={}, createTime={}", c.getId(), c.getAuthorName(), c.getCreateTime());
            if (c.getId().equals(comment.getId())) {
                log.info("✅ 找到刚创建的评论，包含用户信息");
                return convertToCommentInfo(c);
            }
        }
        
        // 如果还是没找到，返回基本信息（虽然authorName会是null）
        log.error("❌ 无法找到刚创建的评论ID={}, authorName will be null!", comment.getId());
        log.error("❌ 可能原因: 1. 用户表没有数据 2. user_id不匹配 3. 事务问题");
        return convertToCommentInfo(comment);
    }

    @Override
    @Transactional
    public void deleteComment(Long userId, Long commentId) {
        log.info("删除评论, userId={}, commentId={}", userId, commentId);
        
        CommunityComment comment = commentMapper.selectById(commentId);
        if (comment == null) {
            throw new RuntimeException("评论不存在");
        }
        if (!comment.getUserId().equals(userId)) {
            throw new RuntimeException("无权限删除此评论");
        }
        
        // 软删除
        UpdateWrapper<CommunityComment> wrapper = new UpdateWrapper<>();
        wrapper.eq("id", commentId)
               .set("status", -1);
        commentMapper.update(null, wrapper);
        
        // 如果是主评论，还需要删除所有回复
        if (comment.getParentId() == null) {
            UpdateWrapper<CommunityComment> replyWrapper = new UpdateWrapper<>();
            replyWrapper.eq("parent_id", commentId)
                       .set("status", -1);
            commentMapper.update(null, replyWrapper);
            
            // 统计被删除的回复数量
            QueryWrapper<CommunityComment> queryWrapper = new QueryWrapper<>();
            queryWrapper.eq("parent_id", commentId).eq("status", 1);
            long replyCount = commentMapper.selectCount(queryWrapper);
            
            // 更新帖子的评论数（主评论 + 回复数）
            postMapper.updateCommentsCount(comment.getPostId(), -((int)(replyCount + 1)));
        } else {
            // 更新帖子的评论数（只减1）
            postMapper.updateCommentsCount(comment.getPostId(), -1);
        }
        
        // 清除该帖子的评论缓存
        evictPostCommentsCache(comment.getPostId());
    }

    @Override
    @Transactional
    public void toggleCommentLike(Long userId, Long commentId) {
        log.info("切换评论点赞状态, userId={}, commentId={}", userId, commentId);
        
        // 检查是否已点赞
        boolean isLiked = commentLikeMapper.existsByUserIdAndCommentId(userId, commentId) > 0;
        
        if (isLiked) {
            // 取消点赞
            commentLikeMapper.deleteByUserIdAndCommentId(userId, commentId);
            commentMapper.updateLikesCount(commentId, -1);
        } else {
            // 添加点赞
            CommunityCommentLike like = new CommunityCommentLike()
                    .setUserId(userId)
                    .setCommentId(commentId);
            commentLikeMapper.insert(like);
            commentMapper.updateLikesCount(commentId, 1);
        }
    }

    private CommunityCommentInfo convertToCommentInfo(CommunityComment comment) {
        CommunityCommentInfo info = new CommunityCommentInfo();
        info.setId(String.valueOf(comment.getId()));
        info.setPostId(String.valueOf(comment.getPostId()));
        info.setAuthorId(String.valueOf(comment.getUserId()));
        info.setAuthorName(comment.getAuthorName());
        info.setAuthorAvatar(comment.getAuthorAvatar());
        info.setContent(comment.getContent());
        info.setParentId(comment.getParentId() != null ? String.valueOf(comment.getParentId()) : null);
        info.setLikes(comment.getLikesCount());
        info.setIsLiked(comment.getIsLiked());
        
        // 格式化时间
        if (comment.getCreateTime() != null) {
            info.setCreateTime(comment.getCreateTime().format(DATE_TIME_FORMATTER));
        } else {
            // 🔥 如果createTime为空，使用当前时间
            log.warn("⚠️ 评论ID={} 的createTime为null，使用当前时间", comment.getId());
            info.setCreateTime(java.time.LocalDateTime.now().format(DATE_TIME_FORMATTER));
        }
        
        return info;
    }

    /**
     * 清除帖子的所有评论缓存
     * 因为评论缓存的key包含userId，需要清除所有用户的缓存
     */
    private void evictPostCommentsCache(Long postId) {
        try {
            // 使用通配符删除所有相关缓存
            String pattern = "postComments::" + postId + "_*";
            redisTemplate.keys(pattern).forEach(key -> redisTemplate.delete(key));
            log.info("清除帖子评论缓存, postId={}", postId);
        } catch (Exception e) {
            log.warn("清除评论缓存失败, postId={}", postId, e);
        }
    }

    /**
     * 清除用户统计信息缓存
     */
    private void evictUserStatsCache(Long userId) {
        try {
            String key = "userStats::" + userId;
            redisTemplate.delete(key);
            log.info("清除用户统计缓存, userId={}", userId);
        } catch (Exception e) {
            log.warn("清除用户统计缓存失败, userId={}", userId, e);
        }
    }

    // ===================
    // 管理员统计功能实现
    // ===================

    @Override
    public java.util.Map<String, Object> getCommunityStats() {
        log.info("管理员获取社区统计数据");
        
        java.util.Map<String, Object> stats = new java.util.HashMap<>();
        
        // 总帖子数
        Long totalPosts = postMapper.selectCount(null);
        stats.put("totalPosts", totalPosts);
        
        // 今日帖子数
        java.time.LocalDateTime todayStart = java.time.LocalDateTime.now()
            .withHour(0).withMinute(0).withSecond(0);
        com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<CommunityPost> todayQuery = 
            new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<>();
        todayQuery.ge("create_time", todayStart);
        Long todayPosts = postMapper.selectCount(todayQuery);
        stats.put("todayPosts", todayPosts);
        
        // 本周帖子数
        java.time.LocalDateTime weekStart = java.time.LocalDateTime.now()
            .minusDays(7).withHour(0).withMinute(0).withSecond(0);
        com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<CommunityPost> weekQuery = 
            new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<>();
        weekQuery.ge("create_time", weekStart);
        Long thisWeekPosts = postMapper.selectCount(weekQuery);
        stats.put("thisWeekPosts", thisWeekPosts);
        
        // 总评论数
        Long totalComments = commentMapper.selectCount(null);
        stats.put("totalComments", totalComments);
        
        // 总点赞数
        Long totalLikes = likeMapper.selectCount(null);
        stats.put("totalLikes", totalLikes);
        
        // 总话题数
        Long totalTopics = topicMapper.selectCount(null);
        stats.put("totalTopics", totalTopics);
        
        // 活跃用户数（本周发过帖或评论的用户）
        // 简化实现：统计本周有帖子的用户数
        stats.put("activeUsers", thisWeekPosts);
        
        log.info("✅ 社区统计数据: {}", stats);
        return stats;
    }

    @Override
    public java.util.Map<String, Object> getCommunityActivityTrend(int days) {
        log.info("管理员获取社区活跃度趋势 - 天数: {}", days);
        
        java.util.Map<String, Object> trend = new java.util.HashMap<>();
        java.util.List<String> dates = new java.util.ArrayList<>();
        java.util.List<Long> postCounts = new java.util.ArrayList<>();
        java.util.List<Long> commentCounts = new java.util.ArrayList<>();
        java.util.List<Long> likeCounts = new java.util.ArrayList<>();
        
        java.time.LocalDateTime now = java.time.LocalDateTime.now();
        
        for (int i = days - 1; i >= 0; i--) {
            java.time.LocalDateTime dayStart = now.minusDays(i)
                .withHour(0).withMinute(0).withSecond(0);
            java.time.LocalDateTime dayEnd = dayStart.plusDays(1);
            
            // 统计帖子数
            com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<CommunityPost> postQuery = 
                new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<>();
            postQuery.ge("create_time", dayStart).lt("create_time", dayEnd);
            Long postCount = postMapper.selectCount(postQuery);
            
            // 统计评论数
            com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<CommunityComment> commentQuery = 
                new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<>();
            commentQuery.ge("create_time", dayStart).lt("create_time", dayEnd);
            Long commentCount = commentMapper.selectCount(commentQuery);
            
            // 统计点赞数
            com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<CommunityLike> likeQuery = 
                new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<>();
            likeQuery.ge("create_time", dayStart).lt("create_time", dayEnd);
            Long likeCount = likeMapper.selectCount(likeQuery);
            
            // 格式化日期
            String dateStr = dayStart.format(java.time.format.DateTimeFormatter.ofPattern("MM-dd"));
            dates.add(dateStr);
            postCounts.add(postCount);
            commentCounts.add(commentCount);
            likeCounts.add(likeCount);
        }
        
        trend.put("dates", dates);
        trend.put("posts", postCounts);
        trend.put("comments", commentCounts);
        trend.put("likes", likeCounts);
        
        log.info("✅ 社区活跃度趋势获取成功");
        return trend;
    }

    @Override
    public java.util.Map<String, Object> getPostsPage(java.util.Map<String, Object> params) {
        log.info("管理员获取帖子分页列表 - 参数: {}", params);
        
        int page = (Integer) params.get("page");
        int size = (Integer) params.get("size");
        String keyword = (String) params.get("keyword");
        Boolean featured = (Boolean) params.get("featured");
        Boolean hot = (Boolean) params.get("hot");
        
        com.baomidou.mybatisplus.extension.plugins.pagination.Page<CommunityPost> pageParam = 
            new com.baomidou.mybatisplus.extension.plugins.pagination.Page<>(page, size);
        
        com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<CommunityPost> query = 
            new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<>();
        
        // 管理员查询：不删除的帖子都查询（包括隐藏的）
        query.ne("status", -1);
        
        // 关键词搜索
        if (keyword != null && !keyword.trim().isEmpty()) {
            query.and(wrapper -> wrapper
                .like("title", keyword)
                .or()
                .like("content", keyword)
            );
        }
        
        // 推荐帖子筛选
        if (featured != null && featured) {
            query.eq("is_featured", 1);
        }
        
        // 热门帖子筛选（根据点赞数或浏览数）
        if (hot != null && hot) {
            query.orderByDesc("likes_count")
                 .orderByDesc("views_count");
        } else {
            query.orderByDesc("create_time");
        }
        
        com.baomidou.mybatisplus.extension.plugins.pagination.Page<CommunityPost> resultPage = 
            postMapper.selectPage(pageParam, query);
        
        // 修正total（如果MyBatis-Plus的count查询返回0但实际有数据）
        long actualTotal = resultPage.getTotal();
        if (actualTotal == 0 && !resultPage.getRecords().isEmpty()) {
            log.warn("⚠️ count查询返回0，但实际查到了{}条记录！手动修正total值", resultPage.getRecords().size());
            Long manualCount = postMapper.selectCount(query);
            actualTotal = manualCount != null ? manualCount : resultPage.getRecords().size();
        }
        
        // 转换为DTO，包含visible字段
        List<CommunityPostInfo> postInfoList = resultPage.getRecords().stream()
            .map(this::convertToPostInfo)
            .collect(java.util.stream.Collectors.toList());
        
        java.util.Map<String, Object> result = new java.util.HashMap<>();
        result.put("records", postInfoList);
        result.put("total", actualTotal);
        result.put("page", resultPage.getCurrent());
        result.put("size", resultPage.getSize());
        
        log.info("✅ 查询到 {} 条帖子记录", actualTotal);
        return result;
    }

    /**
     * 检查当前用户是否是管理员
     * @return true-管理员, false-普通用户
     */
    private boolean isUserAdmin() {
        try {
            // 从SaToken的Session中获取角色信息
            Object roleObj = StpUtil.getSession().get("role");
            String role = roleObj != null ? roleObj.toString() : "";
            boolean isAdmin = "ADMIN".equals(role);
            log.debug("用户角色检查 - 角色: {}, 是否管理员: {}", role, isAdmin);
            return isAdmin;
        } catch (Exception e) {
            log.debug("获取用户角色失败，视为非管理员: {}", e.getMessage());
            return false;
        }
    }
}

