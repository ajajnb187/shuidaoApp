package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.example.ai.entity.CommunityBookmark;

/**
 * 社区收藏Mapper
 */
@Mapper
public interface CommunityBookmarkMapper extends BaseMapper<CommunityBookmark> {

    /**
     * 查询用户是否已收藏某帖子
     */
    @Select("SELECT COUNT(*) FROM community_bookmarks WHERE user_id = #{userId} AND post_id = #{postId}")
    int existsByUserIdAndPostId(@Param("userId") Long userId, @Param("postId") Long postId);

    /**
     * 删除用户对某帖子的收藏
     */
    @Delete("DELETE FROM community_bookmarks WHERE user_id = #{userId} AND post_id = #{postId}")
    int deleteByUserIdAndPostId(@Param("userId") Long userId, @Param("postId") Long postId);

    /**
     * 统计某帖子的收藏数
     */
    @Select("SELECT COUNT(*) FROM community_bookmarks WHERE post_id = #{postId}")
    int countByPostId(@Param("postId") Long postId);

    /**
     * 统计某用户的收藏数
     */
    @Select("SELECT COUNT(*) FROM community_bookmarks WHERE user_id = #{userId}")
    int countByUserId(@Param("userId") Long userId);
}

