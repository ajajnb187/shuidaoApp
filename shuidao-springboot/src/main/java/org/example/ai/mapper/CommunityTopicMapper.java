package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.example.ai.entity.CommunityTopic;

import java.util.List;

/**
 * 社区话题Mapper
 */
@Mapper
public interface CommunityTopicMapper extends BaseMapper<CommunityTopic> {

    /**
     * 查询启用的话题列表（按排序顺序）
     */
    @Select("SELECT * FROM community_topics WHERE status = 1 ORDER BY sort_order ASC, create_time DESC")
    List<CommunityTopic> selectEnabledTopics();

    /**
     * 查询热门话题（按帖子数量排序）
     */
    @Select("SELECT * FROM community_topics WHERE status = 1 ORDER BY post_count DESC LIMIT #{limit}")
    List<CommunityTopic> selectHotTopics(@Param("limit") int limit);

    /**
     * 更新话题的帖子数量
     */
    @Update("UPDATE community_topics SET post_count = post_count + #{delta} WHERE id = #{topicId}")
    int updatePostCount(@Param("topicId") Long topicId, @Param("delta") int delta);

    /**
     * 根据名称查询话题
     */
    @Select("SELECT * FROM community_topics WHERE name = #{name} AND status = 1")
    CommunityTopic selectByName(@Param("name") String name);

    /**
     * 根据名称列表查询话题
     */
    @Select({
        "<script>",
        "SELECT * FROM community_topics WHERE status = 1",
        "<if test='names != null and names.size() > 0'>",
        "AND name IN",
        "<foreach item='name' collection='names' open='(' separator=',' close=')'>",
        "#{name}",
        "</foreach>",
        "</if>",
        "</script>"
    })
    List<CommunityTopic> selectByNames(@Param("names") List<String> names);
}

