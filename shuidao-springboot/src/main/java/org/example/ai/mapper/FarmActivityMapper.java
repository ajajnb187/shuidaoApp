package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.example.ai.entity.FarmActivity;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * 农事活动Mapper
 */
@Mapper
public interface FarmActivityMapper extends BaseMapper<FarmActivity> {

    /**
     * 分页查询用户农事活动
     *
     * @param page   分页参数
     * @param userId 用户ID
     * @return 农事活动列表
     */
    @Select("SELECT * FROM farm_activities " +
            "WHERE user_id = #{userId} " +
            "ORDER BY activity_date DESC, create_time DESC")
    Page<FarmActivity> selectPageByUserId(Page<FarmActivity> page, @Param("userId") Long userId);

    /**
     * 根据用户ID和日期范围查询活动
     *
     * @param userId    用户ID
     * @param startDate 开始日期
     * @param endDate   结束日期
     * @return 活动列表
     */
    @Select("SELECT * FROM farm_activities " +
            "WHERE user_id = #{userId} " +
            "AND activity_date BETWEEN #{startDate} AND #{endDate} " +
            "ORDER BY activity_date ASC")
    List<FarmActivity> selectByUserIdAndDateRange(
            @Param("userId") Long userId,
            @Param("startDate") LocalDate startDate,
            @Param("endDate") LocalDate endDate
    );

}






