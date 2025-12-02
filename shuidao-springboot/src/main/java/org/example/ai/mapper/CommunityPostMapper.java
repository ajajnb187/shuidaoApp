package org.example.ai.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.example.ai.entity.CommunityPost;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

/**
 * 社区帖子Mapper
 */
@Mapper
public interface CommunityPostMapper extends BaseMapper<CommunityPost> {

    /**
     * 分页查询帖子（包含作者信息和用户互动状态）
     */
    @Select({
        "<script>",
        "SELECT cp.*, u.nickname as author_name, u.avatar as author_avatar,",
        "CASE WHEN cl.id IS NOT NULL THEN 1 ELSE 0 END as is_liked,",
        "CASE WHEN cb.id IS NOT NULL THEN 1 ELSE 0 END as is_bookmarked",
        "FROM community_posts cp",
        "LEFT JOIN sys_user u ON cp.user_id = u.id",
        "LEFT JOIN community_likes cl ON cp.id = cl.post_id AND cl.user_id = #{userId}",
        "LEFT JOIN community_bookmarks cb ON cp.id = cb.post_id AND cb.user_id = #{userId}",
        "WHERE cp.status = 1",
        "AND (cp.is_private = 0 OR cp.user_id = #{userId})",
        "<if test='type != null and type != \"\"'>",
        "AND cp.type = #{type}",
        "</if>",
        "<if test='keyword != null and keyword != \"\"'>",
        "AND (cp.title LIKE CONCAT('%', #{keyword}, '%') OR cp.content LIKE CONCAT('%', #{keyword}, '%'))",
        "</if>",
        "<if test='location != null and location != \"\" and location != \"全国\"'>",
        "AND (",
        "cp.location LIKE CONCAT('%', #{location}, '%')",
        "OR #{location} LIKE CONCAT('%', SUBSTRING_INDEX(cp.location, '省', 1), '%')",
        "OR #{location} LIKE CONCAT('%', SUBSTRING_INDEX(cp.location, '市', 1), '%')",
        "OR cp.location LIKE CONCAT('%', SUBSTRING_INDEX(#{location}, '省', 1), '%')",
        "OR cp.location LIKE CONCAT('%', SUBSTRING_INDEX(#{location}, '市', 1), '%')",
        ")",
        "</if>",
        "ORDER BY",
        "<choose>",
        "<when test='orderBy == \"hot\"'>cp.likes_count DESC, cp.views_count DESC, cp.create_time DESC</when>",
        "<when test='orderBy == \"latest\"'>cp.create_time DESC</when>",
        "<otherwise>cp.create_time DESC</otherwise>",
        "</choose>",
        "</script>"
    })
    Page<CommunityPost> selectPageWithUserInfo(
        Page<CommunityPost> page,
        @Param("userId") Long userId,
        @Param("type") String type,
        @Param("keyword") String keyword,
        @Param("location") String location,
        @Param("orderBy") String orderBy
    );

    /**
     * 根据ID查询帖子详情（包含作者信息和用户互动状态）
     */
    @Select({
        "SELECT cp.*, u.nickname as author_name, u.avatar as author_avatar,",
        "CASE WHEN cl.id IS NOT NULL THEN 1 ELSE 0 END as is_liked,",
        "CASE WHEN cb.id IS NOT NULL THEN 1 ELSE 0 END as is_bookmarked",
        "FROM community_posts cp",
        "LEFT JOIN sys_user u ON cp.user_id = u.id",
        "LEFT JOIN community_likes cl ON cp.id = cl.post_id AND cl.user_id = #{userId}",
        "LEFT JOIN community_bookmarks cb ON cp.id = cb.post_id AND cb.user_id = #{userId}",
        "WHERE cp.id = #{postId} AND cp.status = 1 AND (cp.is_private = 0 OR cp.user_id = #{userId})"
    })
    CommunityPost selectByIdWithUserInfo(@Param("postId") Long postId, @Param("userId") Long userId);

    /**
     * 获取用户发布的帖子列表
     */
    @Select({
        "SELECT cp.*, u.nickname as author_name, u.avatar as author_avatar,",
        "CASE WHEN cl.id IS NOT NULL THEN 1 ELSE 0 END as is_liked,",
        "CASE WHEN cb.id IS NOT NULL THEN 1 ELSE 0 END as is_bookmarked",
        "FROM community_posts cp",
        "LEFT JOIN sys_user u ON cp.user_id = u.id",
        "LEFT JOIN community_likes cl ON cp.id = cl.post_id AND cl.user_id = #{currentUserId}",
        "LEFT JOIN community_bookmarks cb ON cp.id = cb.post_id AND cb.user_id = #{currentUserId}",
        "WHERE cp.user_id = #{authorId} AND cp.status = 1",
        "AND (cp.is_private = 0 OR cp.user_id = #{currentUserId})",
        "ORDER BY cp.create_time DESC"
    })
    Page<CommunityPost> selectPageByAuthor(
        Page<CommunityPost> page,
        @Param("authorId") Long authorId,
        @Param("currentUserId") Long currentUserId
    );

    /**
     * 获取用户收藏的帖子列表
     */
    @Select({
        "SELECT cp.*, u.nickname as author_name, u.avatar as author_avatar,",
        "1 as is_liked, 1 as is_bookmarked",
        "FROM community_posts cp",
        "LEFT JOIN sys_user u ON cp.user_id = u.id",
        "INNER JOIN community_bookmarks cb ON cp.id = cb.post_id",
        "WHERE cb.user_id = #{userId} AND cp.status = 1",
        "AND (cp.is_private = 0 OR cp.user_id = #{userId})",
        "ORDER BY cb.create_time DESC"
    })
    Page<CommunityPost> selectPageByBookmarks(Page<CommunityPost> page, @Param("userId") Long userId);

    /**
     * 增加浏览量
     */
    @Update("UPDATE community_posts SET views_count = views_count + 1 WHERE id = #{postId}")
    int incrementViewCount(@Param("postId") Long postId);

    /**
     * 更新点赞数
     */
    @Update("UPDATE community_posts SET likes_count = likes_count + #{delta} WHERE id = #{postId}")
    int updateLikesCount(@Param("postId") Long postId, @Param("delta") int delta);

    /**
     * 更新评论数
     */
    @Update("UPDATE community_posts SET comments_count = comments_count + #{delta} WHERE id = #{postId}")
    int updateCommentsCount(@Param("postId") Long postId, @Param("delta") int delta);

    /**
     * 根据标签查询帖子
     */
    @Select({
        "<script>",
        "SELECT cp.*, u.nickname as author_name, u.avatar as author_avatar,",
        "CASE WHEN cl.id IS NOT NULL THEN 1 ELSE 0 END as is_liked,",
        "CASE WHEN cb.id IS NOT NULL THEN 1 ELSE 0 END as is_bookmarked",
        "FROM community_posts cp",
        "LEFT JOIN sys_user u ON cp.user_id = u.id",
        "LEFT JOIN community_likes cl ON cp.id = cl.post_id AND cl.user_id = #{userId}",
        "LEFT JOIN community_bookmarks cb ON cp.id = cb.post_id AND cb.user_id = #{userId}",
        "WHERE cp.status = 1",
        "AND (cp.is_private = 0 OR cp.user_id = #{userId})",
        "AND JSON_CONTAINS(cp.tags, #{tag})",
        "ORDER BY cp.create_time DESC",
        "</script>"
    })
    Page<CommunityPost> selectPageByTag(
        Page<CommunityPost> page,
        @Param("userId") Long userId,
        @Param("tag") String tag
    );

    /**
     * 统计各类型帖子数量
     */
    @Select("SELECT type, COUNT(*) as count FROM community_posts WHERE status = 1 GROUP BY type")
    List<Object> countByType();

    /**
     * 获取热门帖子（按点赞数和浏览量排序）
     */
    @Select({
        "SELECT cp.*, u.nickname as author_name, u.avatar as author_avatar,",
        "CASE WHEN cl.id IS NOT NULL THEN 1 ELSE 0 END as is_liked,",
        "CASE WHEN cb.id IS NOT NULL THEN 1 ELSE 0 END as is_bookmarked",
        "FROM community_posts cp",
        "LEFT JOIN sys_user u ON cp.user_id = u.id",
        "LEFT JOIN community_likes cl ON cp.id = cl.post_id AND cl.user_id = #{userId}",
        "LEFT JOIN community_bookmarks cb ON cp.id = cb.post_id AND cb.user_id = #{userId}",
        "WHERE cp.status = 1 AND (cp.is_private = 0 OR cp.user_id = #{userId}) AND cp.create_time >= DATE_SUB(NOW(), INTERVAL #{days} DAY)",
        "ORDER BY (cp.likes_count * 2 + cp.views_count) DESC",
        "LIMIT #{limit}"
    })
    List<CommunityPost> selectHotPosts(
        @Param("userId") Long userId,
        @Param("days") int days,
        @Param("limit") int limit
    );
}

