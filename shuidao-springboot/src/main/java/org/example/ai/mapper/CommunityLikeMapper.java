package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.example.ai.entity.CommunityLike;

/**
 * 社区点赞Mapper
 */
@Mapper
public interface CommunityLikeMapper extends BaseMapper<CommunityLike> {

    /**
     * 查询用户是否已点赞某帖子
     */
    @Select("SELECT COUNT(*) FROM community_likes WHERE user_id = #{userId} AND post_id = #{postId}")
    int existsByUserIdAndPostId(@Param("userId") Long userId, @Param("postId") Long postId);

    /**
     * 删除用户对某帖子的点赞
     */
    @Delete("DELETE FROM community_likes WHERE user_id = #{userId} AND post_id = #{postId}")
    int deleteByUserIdAndPostId(@Param("userId") Long userId, @Param("postId") Long postId);

    /**
     * 统计某帖子的点赞数
     */
    @Select("SELECT COUNT(*) FROM community_likes WHERE post_id = #{postId}")
    int countByPostId(@Param("postId") Long postId);

    /**
     * 统计某用户获得的总点赞数
     */
    @Select({
        "SELECT COUNT(*) FROM community_likes cl",
        "INNER JOIN community_posts cp ON cl.post_id = cp.id",
        "WHERE cp.user_id = #{userId} AND cp.status = 1"
    })
    int countLikesReceivedByUserId(@Param("userId") Long userId);

    /**
     * 统计某用户给出的总点赞数
     */
    @Select("SELECT COUNT(*) FROM community_likes WHERE user_id = #{userId}")
    int countLikesGivenByUserId(@Param("userId") Long userId);
}

