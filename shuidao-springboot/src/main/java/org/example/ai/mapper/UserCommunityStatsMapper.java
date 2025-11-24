package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.example.ai.entity.UserCommunityStats;

import java.util.List;

/**
 * 用户社区统计Mapper
 */
@Mapper
public interface UserCommunityStatsMapper extends BaseMapper<UserCommunityStats> {

    /**
     * 更新用户发帖数量
     */
    @Update("UPDATE user_community_stats SET posts_count = posts_count + #{delta}, last_post_time = NOW() WHERE user_id = #{userId}")
    int updatePostsCount(@Param("userId") Long userId, @Param("delta") int delta);

    /**
     * 更新用户获得点赞数
     */
    @Update("UPDATE user_community_stats SET likes_received = likes_received + #{delta} WHERE user_id = #{userId}")
    int updateLikesReceived(@Param("userId") Long userId, @Param("delta") int delta);

    /**
     * 更新用户给出点赞数
     */
    @Update("UPDATE user_community_stats SET likes_given = likes_given + #{delta} WHERE user_id = #{userId}")
    int updateLikesGiven(@Param("userId") Long userId, @Param("delta") int delta);

    /**
     * 更新用户收藏数
     */
    @Update("UPDATE user_community_stats SET bookmarks_count = bookmarks_count + #{delta} WHERE user_id = #{userId}")
    int updateBookmarksCount(@Param("userId") Long userId, @Param("delta") int delta);

    /**
     * 更新用户获得浏览量
     */
    @Update("UPDATE user_community_stats SET views_received = views_received + #{delta} WHERE user_id = #{userId}")
    int updateViewsReceived(@Param("userId") Long userId, @Param("delta") int delta);

    /**
     * 根据用户ID查询统计信息
     */
    @Select("SELECT * FROM user_community_stats WHERE user_id = #{userId}")
    UserCommunityStats selectByUserId(@Param("userId") Long userId);

    /**
     * 获取活跃用户排行榜（按发帖数）
     */
    @Select({
        "SELECT ucs.*, u.nickname, u.avatar FROM user_community_stats ucs",
        "INNER JOIN sys_user u ON ucs.user_id = u.id",
        "WHERE u.status = 1",
        "ORDER BY ucs.posts_count DESC",
        "LIMIT #{limit}"
    })
    List<Object> selectActiveUsersRanking(@Param("limit") int limit);

    /**
     * 获取最受欢迎用户排行榜（按获得点赞数）
     */
    @Select({
        "SELECT ucs.*, u.nickname, u.avatar FROM user_community_stats ucs",
        "INNER JOIN sys_user u ON ucs.user_id = u.id",
        "WHERE u.status = 1",
        "ORDER BY ucs.likes_received DESC",
        "LIMIT #{limit}"
    })
    List<Object> selectPopularUsersRanking(@Param("limit") int limit);

    /**
     * 初始化用户统计记录（如果不存在）
     */
    @Update({
        "INSERT INTO user_community_stats (user_id, posts_count, likes_received, likes_given, bookmarks_count, views_received)",
        "VALUES (#{userId}, 0, 0, 0, 0, 0)",
        "ON DUPLICATE KEY UPDATE user_id = user_id"
    })
    int initUserStats(@Param("userId") Long userId);
}

