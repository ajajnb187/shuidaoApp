package org.example.ai.service.impl;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.stream.Collectors;

import org.example.ai.dto.FarmActivityDTO;
import org.example.ai.dto.FarmReminderDTO;
import org.example.ai.entity.FarmActivity;
import org.example.ai.entity.FarmReminder;
import org.example.ai.mapper.FarmActivityMapper;
import org.example.ai.mapper.FarmReminderMapper;
import org.example.ai.service.FarmService;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.databind.ObjectMapper;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 农事管理服务实现
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class FarmServiceImpl implements FarmService {

    private final FarmActivityMapper farmActivityMapper;
    private final FarmReminderMapper farmReminderMapper;
    private final ObjectMapper objectMapper;


    // ==================== 农事活动管理 ====================

    @Override
    public Page<FarmActivityDTO> getUserActivities(Long userId, int page, int size) {
        Page<FarmActivity> activityPage = new Page<>(page, size);
        Page<FarmActivity> result = farmActivityMapper.selectPageByUserId(activityPage, userId);
        
        Page<FarmActivityDTO> dtoPage = new Page<>();
        BeanUtils.copyProperties(result, dtoPage, "records");
        dtoPage.setRecords(result.getRecords().stream()
            .map(this::convertToActivityDTO)
            .collect(Collectors.toList()));
        
        return dtoPage;
    }

    @Override
    public List<FarmActivityDTO> getUserActivitiesByDateRange(Long userId, LocalDate startDate, LocalDate endDate) {
        List<FarmActivity> activities = farmActivityMapper.selectByUserIdAndDateRange(userId, startDate, endDate);
        return activities.stream().map(this::convertToActivityDTO).collect(Collectors.toList());
    }

    @Override
    @Transactional
    public FarmActivityDTO createActivity(Long userId, FarmActivityDTO activityDTO) {
        FarmActivity activity = new FarmActivity();
        BeanUtils.copyProperties(activityDTO, activity);
        activity.setUserId(userId);
        activity.setCompleted(activityDTO.getCompleted() != null && activityDTO.getCompleted() ? 1 : 0);
        
        farmActivityMapper.insert(activity);
        return convertToActivityDTO(activity);
    }

    @Override
    @Transactional
    public FarmActivityDTO updateActivity(Long userId, Long activityId, FarmActivityDTO activityDTO) {
        FarmActivity activity = farmActivityMapper.selectOne(
            new LambdaQueryWrapper<FarmActivity>()
                .eq(FarmActivity::getId, activityId)
                .eq(FarmActivity::getUserId, userId)
        );
        
        if (activity == null) {
            throw new RuntimeException("农事活动不存在");
        }

        BeanUtils.copyProperties(activityDTO, activity, "id", "userId", "createTime");
        activity.setCompleted(activityDTO.getCompleted() != null && activityDTO.getCompleted() ? 1 : 0);
        
        farmActivityMapper.updateById(activity);
        return convertToActivityDTO(activity);
    }

    @Override
    @Transactional
    public void markActivityCompleted(Long userId, Long activityId, boolean completed) {
        LambdaUpdateWrapper<FarmActivity> wrapper = new LambdaUpdateWrapper<>();
        wrapper.eq(FarmActivity::getId, activityId)
               .eq(FarmActivity::getUserId, userId)
               .set(FarmActivity::getCompleted, completed ? 1 : 0);
        farmActivityMapper.update(null, wrapper);
    }

    @Override
    @Transactional
    public void deleteActivity(Long userId, Long activityId) {
        LambdaQueryWrapper<FarmActivity> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(FarmActivity::getId, activityId)
               .eq(FarmActivity::getUserId, userId);
        farmActivityMapper.delete(wrapper);
    }

    @Override
    public List<FarmActivityDTO> getUpcomingActivityReminders(Long userId, int minutesAhead) {
        LocalDateTime now = LocalDateTime.now();
        LocalDateTime targetTime = now.plusMinutes(minutesAhead);
        
        LambdaQueryWrapper<FarmActivity> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(FarmActivity::getUserId, userId)
               .isNotNull(FarmActivity::getReminderTime)
               .eq(FarmActivity::getCompleted, 0) // 只查询未完成的活动
               .ge(FarmActivity::getReminderTime, now)  // 提醒时间 >= 当前时间
               .le(FarmActivity::getReminderTime, targetTime)  // 提醒时间 <= 目标时间
               .orderByAsc(FarmActivity::getReminderTime);
        
        List<FarmActivity> activities = farmActivityMapper.selectList(wrapper);
        
        return activities.stream()
            .map(this::convertToActivityDTO)
            .collect(Collectors.toList());
    }

    // ==================== 农事提醒管理 ====================

    @Override
    public List<FarmReminderDTO> getUserReminders(Long userId) {
        List<FarmReminder> reminders = farmReminderMapper.selectEnabledByUserId(userId);
        return reminders.stream().map(this::convertToReminderDTO).collect(Collectors.toList());
    }

    @Override
    public List<FarmReminderDTO> getTodayReminders(Long userId) {
        List<FarmReminder> reminders = farmReminderMapper.selectTodayPendingByUserId(userId, LocalDate.now());
        return reminders.stream().map(this::convertToReminderDTO).collect(Collectors.toList());
    }

    @Override
    @Transactional
    public FarmReminderDTO createReminder(Long userId, FarmReminderDTO reminderDTO) {
        FarmReminder reminder = new FarmReminder();
        BeanUtils.copyProperties(reminderDTO, reminder);
        reminder.setUserId(userId);
        reminder.setEnabled(reminderDTO.getEnabled() != null && reminderDTO.getEnabled() ? 1 : 0);
        reminder.setIsRepeating(reminderDTO.getIsRepeating() != null && reminderDTO.getIsRepeating() ? 1 : 0);
        reminder.setIsCompleted(0);
        
        farmReminderMapper.insert(reminder);
        return convertToReminderDTO(reminder);
    }

    @Override
    @Transactional
    public FarmReminderDTO updateReminder(Long userId, Long reminderId, FarmReminderDTO reminderDTO) {
        FarmReminder reminder = farmReminderMapper.selectOne(
            new LambdaQueryWrapper<FarmReminder>()
                .eq(FarmReminder::getId, reminderId)
                .eq(FarmReminder::getUserId, userId)
        );
        
        if (reminder == null) {
            throw new RuntimeException("农事提醒不存在");
        }

        BeanUtils.copyProperties(reminderDTO, reminder, "id", "userId", "createTime");
        reminder.setEnabled(reminderDTO.getEnabled() != null && reminderDTO.getEnabled() ? 1 : 0);
        reminder.setIsRepeating(reminderDTO.getIsRepeating() != null && reminderDTO.getIsRepeating() ? 1 : 0);
        
        farmReminderMapper.updateById(reminder);
        return convertToReminderDTO(reminder);
    }

    @Override
    @Transactional
    public void toggleReminderEnabled(Long userId, Long reminderId, boolean enabled) {
        LambdaUpdateWrapper<FarmReminder> wrapper = new LambdaUpdateWrapper<>();
        wrapper.eq(FarmReminder::getId, reminderId)
               .eq(FarmReminder::getUserId, userId)
               .set(FarmReminder::getEnabled, enabled ? 1 : 0);
        farmReminderMapper.update(null, wrapper);
    }

    @Override
    @Transactional
    public void markReminderCompleted(Long userId, Long reminderId) {
        LambdaUpdateWrapper<FarmReminder> wrapper = new LambdaUpdateWrapper<>();
        wrapper.eq(FarmReminder::getId, reminderId)
               .eq(FarmReminder::getUserId, userId)
               .set(FarmReminder::getIsCompleted, 1);
        farmReminderMapper.update(null, wrapper);
    }

    @Override
    @Transactional
    public void deleteReminder(Long userId, Long reminderId) {
        LambdaQueryWrapper<FarmReminder> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(FarmReminder::getId, reminderId)
               .eq(FarmReminder::getUserId, userId);
        farmReminderMapper.delete(wrapper);
    }


    // ==================== 私有转换方法 ====================

    private FarmActivityDTO convertToActivityDTO(FarmActivity activity) {
        FarmActivityDTO dto = new FarmActivityDTO();
        BeanUtils.copyProperties(activity, dto);
        dto.setCompleted(activity.getCompleted() != null && activity.getCompleted() == 1);
        
        if (activity.getCreateTime() != null) {
            dto.setCreateTime(activity.getCreateTime().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")));
        }
        
        return dto;
    }

    private FarmReminderDTO convertToReminderDTO(FarmReminder reminder) {
        FarmReminderDTO dto = new FarmReminderDTO();
        BeanUtils.copyProperties(reminder, dto);
        dto.setEnabled(reminder.getEnabled() != null && reminder.getEnabled() == 1);
        dto.setIsRepeating(reminder.getIsRepeating() != null && reminder.getIsRepeating() == 1);
        dto.setIsCompleted(reminder.getIsCompleted() != null && reminder.getIsCompleted() == 1);
        
        if (reminder.getCreateTime() != null) {
            dto.setCreateTime(reminder.getCreateTime().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")));
        }
        return dto;
    }

}






