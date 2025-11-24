package org.example.toolmcp.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.example.toolmcp.entity.Pesticide;

import java.util.List;

/**
 * 农药信息Mapper
 */
@Mapper
public interface PesticideMapper extends BaseMapper<Pesticide> {

    /**
     * 根据病虫害名称查找推荐农药
     * @param pestName 病虫害名称
     * @return 农药列表
     */
    @Select("SELECT * FROM pesticides WHERE target_pests LIKE CONCAT('%', #{pestName}, '%') AND recommended = 1 AND in_stock = 1 ORDER BY unit_price ASC")
    List<Pesticide> findByTargetPest(@Param("pestName") String pestName);

    /**
     * 模糊搜索农药
     * @param keyword 关键词
     * @return 农药列表
     */
    @Select("SELECT * FROM pesticides WHERE (name LIKE CONCAT('%', #{keyword}, '%') OR target_pests LIKE CONCAT('%', #{keyword}, '%') OR description LIKE CONCAT('%', #{keyword}, '%')) AND in_stock = 1 ORDER BY recommended DESC, unit_price ASC")
    List<Pesticide> searchPesticides(@Param("keyword") String keyword);

    /**
     * 获取所有推荐的农药
     * @return 农药列表
     */
    @Select("SELECT * FROM pesticides WHERE recommended = 1 AND in_stock = 1 ORDER BY unit_price ASC")
    List<Pesticide> getAllRecommended();
}
