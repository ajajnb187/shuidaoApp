package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.example.ai.entity.CommunityComment;

import java.util.List;

/**
 * 社区评论Mapper
 */
@Mapper
public interface CommunityCommentMapper extends BaseMapper<CommunityComment> {

    /**
     * 查询帖子的评论列表（包含作者信息和点赞状态）
     */
    @Select({
        "SELECT cc.*, u.nickname as author_name, u.avatar as author_avatar,",
        "CASE WHEN ccl.id IS NOT NULL THEN 1 ELSE 0 END as is_liked",
        "FROM community_comments cc",
        "LEFT JOIN sys_user u ON cc.user_id = u.id",
        "LEFT JOIN community_comment_likes ccl ON cc.id = ccl.comment_id AND ccl.user_id = #{userId}",
        "WHERE cc.post_id = #{postId} AND cc.status = 1",
        "ORDER BY cc.create_time ASC"
    })
    List<CommunityComment> selectByPostIdWithUserInfo(
        @Param("postId") Long postId, 
        @Param("userId") Long userId
    );

    /**
     * 更新评论点赞数
     */
    @Update("UPDATE community_comments SET likes_count = likes_count + #{delta} WHERE id = #{commentId}")
    int updateLikesCount(@Param("commentId") Long commentId, @Param("delta") int delta);

    /**
     * 统计帖子的评论总数（包括回复）
     */
    @Select("SELECT COUNT(*) FROM community_comments WHERE post_id = #{postId} AND status = 1")
    int countByPostId(@Param("postId") Long postId);
}















