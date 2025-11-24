package org.example.ai.service;

import java.time.LocalDate;
import java.util.List;

import org.example.ai.dto.FarmActivityDTO;
import org.example.ai.dto.FarmReminderDTO;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

/**
 * 农事管理服务接口
 */
public interface FarmService {


    // ==================== 农事活动管理 ====================

    /**
     * 分页获取用户农事活动
     *
     * @param userId 用户ID
     * @param page   页码
     * @param size   页大小
     * @return 分页结果
     */
    Page<FarmActivityDTO> getUserActivities(Long userId, int page, int size);

    /**
     * 根据日期范围获取用户农事活动
     *
     * @param userId    用户ID
     * @param startDate 开始日期
     * @param endDate   结束日期
     * @return 活动列表
     */
    List<FarmActivityDTO> getUserActivitiesByDateRange(Long userId, LocalDate startDate, LocalDate endDate);

    /**
     * 创建农事活动
     *
     * @param userId      用户ID
     * @param activityDTO 活动信息
     * @return 活动信息
     */
    FarmActivityDTO createActivity(Long userId, FarmActivityDTO activityDTO);

    /**
     * 更新农事活动
     *
     * @param userId     用户ID
     * @param activityId 活动ID
     * @param activityDTO 活动信息
     * @return 活动信息
     */
    FarmActivityDTO updateActivity(Long userId, Long activityId, FarmActivityDTO activityDTO);

    /**
     * 标记活动完成状态
     *
     * @param userId     用户ID
     * @param activityId 活动ID
     * @param completed  完成状态
     */
    void markActivityCompleted(Long userId, Long activityId, boolean completed);

    /**
     * 删除农事活动
     *
     * @param userId     用户ID
     * @param activityId 活动ID
     */
    void deleteActivity(Long userId, Long activityId);

    /**
     * 获取即将到来的活动提醒（未来N分钟内）
     * 
     * @param userId 用户ID
     * @param minutesAhead 提前多少分钟
     * @return 即将到来的活动列表
     */
    List<FarmActivityDTO> getUpcomingActivityReminders(Long userId, int minutesAhead);

    // ==================== 农事提醒管理 ====================

    /**
     * 获取用户农事提醒
     *
     * @param userId 用户ID
     * @return 提醒列表
     */
    List<FarmReminderDTO> getUserReminders(Long userId);

    /**
     * 获取用户今日提醒
     *
     * @param userId 用户ID
     * @return 今日提醒列表
     */
    List<FarmReminderDTO> getTodayReminders(Long userId);

    /**
     * 创建农事提醒
     *
     * @param userId      用户ID
     * @param reminderDTO 提醒信息
     * @return 提醒信息
     */
    FarmReminderDTO createReminder(Long userId, FarmReminderDTO reminderDTO);

    /**
     * 更新农事提醒
     *
     * @param userId     用户ID
     * @param reminderId 提醒ID
     * @param reminderDTO 提醒信息
     * @return 提醒信息
     */
    FarmReminderDTO updateReminder(Long userId, Long reminderId, FarmReminderDTO reminderDTO);

    /**
     * 切换提醒启用状态
     *
     * @param userId     用户ID
     * @param reminderId 提醒ID
     * @param enabled    启用状态
     */
    void toggleReminderEnabled(Long userId, Long reminderId, boolean enabled);

    /**
     * 标记提醒已处理
     *
     * @param userId     用户ID
     * @param reminderId 提醒ID
     */
    void markReminderCompleted(Long userId, Long reminderId);

    /**
     * 删除农事提醒
     *
     * @param userId     用户ID
     * @param reminderId 提醒ID
     */
    void deleteReminder(Long userId, Long reminderId);

}






