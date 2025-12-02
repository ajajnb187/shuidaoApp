package org.example.ai.mapper;

import org.apache.ibatis.annotations.Mapper;
import org.example.ai.entity.TreatmentFavorite;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;

/**
 * 治疗措施收藏Mapper
 */
@Mapper
public interface TreatmentFavoriteMapper extends BaseMapper<TreatmentFavorite> {
    // 使用MyBatis-Plus内置方法，不需要自定义分页方法
}
