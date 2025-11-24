package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.example.ai.entity.CommunityCommentLike;

/**
 * 社区评论点赞Mapper
 */
@Mapper
public interface CommunityCommentLikeMapper extends BaseMapper<CommunityCommentLike> {

    /**
     * 查询用户是否已点赞某评论
     */
    @Select("SELECT COUNT(*) FROM community_comment_likes WHERE user_id = #{userId} AND comment_id = #{commentId}")
    int existsByUserIdAndCommentId(@Param("userId") Long userId, @Param("commentId") Long commentId);

    /**
     * 删除用户对某评论的点赞
     */
    @Delete("DELETE FROM community_comment_likes WHERE user_id = #{userId} AND comment_id = #{commentId}")
    int deleteByUserIdAndCommentId(@Param("userId") Long userId, @Param("commentId") Long commentId);
}















