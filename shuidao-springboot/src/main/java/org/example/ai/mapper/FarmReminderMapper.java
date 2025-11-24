package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.example.ai.entity.FarmReminder;

import java.time.LocalDate;
import java.util.List;

/**
 * 农事提醒Mapper
 */
@Mapper
public interface FarmReminderMapper extends BaseMapper<FarmReminder> {

    /**
     * 根据用户ID查询有效提醒
     *
     * @param userId 用户ID
     * @return 提醒列表
     */
    @Select("SELECT * FROM farm_reminders " +
            "WHERE user_id = #{userId} AND enabled = 1 " +
            "ORDER BY scheduled_date ASC, create_time DESC")
    List<FarmReminder> selectEnabledByUserId(@Param("userId") Long userId);

    /**
     * 根据用户ID和日期范围查询提醒
     *
     * @param userId    用户ID
     * @param startDate 开始日期
     * @param endDate   结束日期
     * @return 提醒列表
     */
    @Select("SELECT * FROM farm_reminders " +
            "WHERE user_id = #{userId} " +
            "AND scheduled_date BETWEEN #{startDate} AND #{endDate} " +
            "AND enabled = 1 " +
            "ORDER BY scheduled_date ASC")
    List<FarmReminder> selectByUserIdAndDateRange(
            @Param("userId") Long userId,
            @Param("startDate") LocalDate startDate,
            @Param("endDate") LocalDate endDate
    );

    /**
     * 查询今日待处理提醒
     *
     * @param userId 用户ID
     * @param date   日期
     * @return 今日提醒列表
     */
    @Select("SELECT * FROM farm_reminders " +
            "WHERE user_id = #{userId} " +
            "AND scheduled_date = #{date} " +
            "AND enabled = 1 " +
            "AND is_completed = 0 " +
            "ORDER BY create_time ASC")
    List<FarmReminder> selectTodayPendingByUserId(@Param("userId") Long userId, @Param("date") LocalDate date);

    /**
     * 查询过期未处理的提醒
     *
     * @param userId 用户ID
     * @param date   当前日期
     * @return 过期提醒列表
     */
    @Select("SELECT * FROM farm_reminders " +
            "WHERE user_id = #{userId} " +
            "AND scheduled_date < #{date} " +
            "AND enabled = 1 " +
            "AND is_completed = 0 " +
            "ORDER BY scheduled_date DESC")
    List<FarmReminder> selectOverdueByUserId(@Param("userId") Long userId, @Param("date") LocalDate date);

    /**
     * 批量更新提醒完成状态
     *
     * @param ids         提醒ID列表
     * @param isCompleted 完成状态
     */
    @Update("<script>" +
            "UPDATE farm_reminders SET is_completed = #{isCompleted}, update_time = NOW() " +
            "WHERE id IN " +
            "<foreach collection='ids' item='id' open='(' separator=',' close=')'>" +
            "#{id}" +
            "</foreach>" +
            "</script>")
    void batchUpdateCompleted(@Param("ids") List<Long> ids, @Param("isCompleted") Integer isCompleted);

    /**
     * 统计用户有效提醒数量
     *
     * @param userId 用户ID
     * @return 提醒数量
     */
    @Select("SELECT COUNT(*) FROM farm_reminders WHERE user_id = #{userId} AND enabled = 1")
    Integer countEnabledByUserId(@Param("userId") Long userId);
}



















