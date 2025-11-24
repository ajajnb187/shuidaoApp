package org.example.ai.controller;

import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.example.ai.dto.FarmActivityDTO;
import org.example.ai.dto.FarmReminderDTO;
import org.example.ai.service.FarmService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 农事管理控制器
 */
@Tag(name = "农场管理", description = "用户农场信息、农事活动、作物管理接口")
@Slf4j
@RestController
@RequestMapping("/api/farm")
@RequiredArgsConstructor
@CrossOrigin(origins = "*", maxAge = 3600)
public class FarmController {

    private final FarmService farmService;


    // ==================== 农事活动管理 ====================

    /**
     * 分页获取用户农事活动
     */
    @Operation(summary = "获取农事活动列表", 
               description = "分页获取当前用户的农事活动记录，通过请求头携带satoken进行认证")
    @GetMapping("/activities")
    public ResponseEntity<Map<String, Object>> getUserActivities(
            HttpServletRequest request,
            @Parameter(description = "页码", example = "1") @RequestParam(defaultValue = "1") int page,
            @Parameter(description = "每页数量", example = "20") @RequestParam(defaultValue = "20") int size) {
        try {
            Long userId = getCurrentUserId(request);
            Page<FarmActivityDTO> result = farmService.getUserActivities(userId, page, size);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", result);
            response.put("message", "获取农事活动成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("获取农事活动失败", e);
            return createErrorResponse("获取农事活动失败：" + e.getMessage());
        }
    }

    /**
     * 根据日期范围获取农事活动
     */
    @Operation(summary = "按日期查询农事活动", 
               description = "根据起止日期范围获取农事活动，通过请求头携带satoken进行认证")
    @GetMapping("/activities/range")
    public ResponseEntity<Map<String, Object>> getUserActivitiesByDateRange(
            HttpServletRequest request,
            @Parameter(description = "开始日期", example = "2024-01-01") @RequestParam @DateTimeFormat(pattern = "yyyy-MM-dd") LocalDate startDate,
            @Parameter(description = "结束日期", example = "2024-12-31") @RequestParam @DateTimeFormat(pattern = "yyyy-MM-dd") LocalDate endDate) {
        try {
            Long userId = getCurrentUserId(request);
            List<FarmActivityDTO> activities = farmService.getUserActivitiesByDateRange(userId, startDate, endDate);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", activities);
            response.put("message", "获取农事活动成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("根据日期范围获取农事活动失败", e);
            return createErrorResponse("获取农事活动失败：" + e.getMessage());
        }
    }

    /**
     * 创建农事活动
     */
    @Operation(summary = "创建农事活动", 
               description = "创建新的农事活动记录，包括活动类型、时间、备注等，通过请求头携带satoken进行认证")
    @PostMapping("/activities")
    public ResponseEntity<Map<String, Object>> createActivity(
            HttpServletRequest request,
            @Validated @RequestBody FarmActivityDTO activityDTO) {
        try {
            Long userId = getCurrentUserId(request);
            FarmActivityDTO result = farmService.createActivity(userId, activityDTO);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", result);
            response.put("message", "创建农事活动成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("创建农事活动失败", e);
            return createErrorResponse("创建农事活动失败：" + e.getMessage());
        }
    }

    /**
     * 更新农事活动
     */
    @Operation(summary = "更新农事活动", 
               description = "更新指定农事活动的信息，通过请求头携带satoken进行认证")
    @PutMapping("/activities/{activityId}")
    public ResponseEntity<Map<String, Object>> updateActivity(
            HttpServletRequest request,
            @Parameter(description = "活动ID", example = "1") @PathVariable Long activityId,
            @io.swagger.v3.oas.annotations.parameters.RequestBody(description = "农事活动数据", required = true) @Validated @RequestBody FarmActivityDTO activityDTO) {
        try {
            Long userId = getCurrentUserId(request);
            FarmActivityDTO result = farmService.updateActivity(userId, activityId, activityDTO);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", result);
            response.put("message", "更新农事活动成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("更新农事活动失败", e);
            return createErrorResponse("更新农事活动失败：" + e.getMessage());
        }
    }

    /**
     * 标记活动完成状态
     */
    @Operation(summary = "标记活动完成", 
               description = "标记农事活动的完成状态，通过请求头携带satoken进行认证")
    @PutMapping("/activities/{activityId}/completed")
    public ResponseEntity<Map<String, Object>> markActivityCompleted(
            HttpServletRequest request,
            @Parameter(description = "活动ID", example = "1") @PathVariable Long activityId,
            @Parameter(description = "是否完成", example = "true") @RequestParam boolean completed) {
        try {
            Long userId = getCurrentUserId(request);
            farmService.markActivityCompleted(userId, activityId, completed);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", completed ? "标记活动已完成" : "标记活动未完成");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("标记活动完成状态失败", e);
            return createErrorResponse("操作失败：" + e.getMessage());
        }
    }

    /**
     * 删除农事活动
     */
    @Operation(summary = "删除农事活动", 
               description = "删除指定的农事活动记录，通过请求头携带satoken进行认证")
    @DeleteMapping("/activities/{activityId}")
    public ResponseEntity<Map<String, Object>> deleteActivity(
            HttpServletRequest request,
            @Parameter(description = "活动ID", example = "1") @PathVariable Long activityId) {
        try {
            Long userId = getCurrentUserId(request);
            farmService.deleteActivity(userId, activityId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "删除农事活动成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("删除农事活动失败", e);
            return createErrorResponse("删除农事活动失败：" + e.getMessage());
        }
    }

    // ==================== 农事提醒管理 ====================

    /**
     * 获取用户农事提醒
     */
    @Operation(summary = "获取农事提醒", 
               description = "获取当前用户的所有农事提醒信息，通过请求头携带satoken进行认证")
    @GetMapping("/reminders")
    public ResponseEntity<Map<String, Object>> getUserReminders(HttpServletRequest request) {
        try {
            Long userId = getCurrentUserId(request);
            List<FarmReminderDTO> reminders = farmService.getUserReminders(userId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", reminders);
            response.put("message", "获取农事提醒成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("获取农事提醒失败", e);
            return createErrorResponse("获取农事提醒失败：" + e.getMessage());
        }
    }

    /**
     * 获取今日提醒
     */
    @Operation(summary = "获取今日提醒", 
               description = "获取当前用户今日的农事提醒，通过请求头携带satoken进行认证")
    @GetMapping("/reminders/today")
    public ResponseEntity<Map<String, Object>> getTodayReminders(HttpServletRequest request) {
        try {
            Long userId = getCurrentUserId(request);
            List<FarmReminderDTO> reminders = farmService.getTodayReminders(userId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", reminders);
            response.put("message", "获取今日提醒成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("获取今日提醒失败", e);
            return createErrorResponse("获取今日提醒失败：" + e.getMessage());
        }
    }

    /**
     * 获取即将到来的活动提醒（未来N分钟内）
     * 用于鸿蒙端定时查询
     */
    @Operation(summary = "获取即将到来的提醒", 
               description = "获取未来N分钟内的农事活动提醒，用于定时查询，通过请求头携带satoken进行认证")
    @GetMapping("/activities/upcoming-reminders")
    public ResponseEntity<Map<String, Object>> getUpcomingActivityReminders(
            HttpServletRequest request,
            @Parameter(description = "提前分钟数", example = "5") @RequestParam(defaultValue = "5") int minutesAhead) {
        try {
            Long userId = getCurrentUserId(request);
            List<FarmActivityDTO> upcomingActivities = farmService.getUpcomingActivityReminders(userId, minutesAhead);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", upcomingActivities);
            response.put("message", "获取即将到来的提醒成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("获取即将到来的提醒失败", e);
            return createErrorResponse("获取提醒失败：" + e.getMessage());
        }
    }

    /**
     * 创建农事提醒
     */
    @Operation(summary = "创建农事提醒", 
               description = "创建新的农事提醒，设置提醒时间和内容，通过请求头携带satoken进行认证")
    @PostMapping("/reminders")
    public ResponseEntity<Map<String, Object>> createReminder(
            HttpServletRequest request,
            @io.swagger.v3.oas.annotations.parameters.RequestBody(description = "农事提醒数据", required = true) @Validated @RequestBody FarmReminderDTO reminderDTO) {
        try {
            Long userId = getCurrentUserId(request);
            FarmReminderDTO result = farmService.createReminder(userId, reminderDTO);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", result);
            response.put("message", "创建农事提醒成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("创建农事提醒失败", e);
            return createErrorResponse("创建农事提醒失败：" + e.getMessage());
        }
    }

    /**
     * 更新农事提醒
     */
    @Operation(summary = "更新农事提醒", 
               description = "更新指定农事提醒的信息，通过请求头携带satoken进行认证")
    @PutMapping("/reminders/{reminderId}")
    public ResponseEntity<Map<String, Object>> updateReminder(
            HttpServletRequest request,
            @Parameter(description = "提醒ID", example = "1") @PathVariable Long reminderId,
            @io.swagger.v3.oas.annotations.parameters.RequestBody(description = "农事提醒数据", required = true) @Validated @RequestBody FarmReminderDTO reminderDTO) {
        try {
            Long userId = getCurrentUserId(request);
            FarmReminderDTO result = farmService.updateReminder(userId, reminderId, reminderDTO);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("data", result);
            response.put("message", "更新农事提醒成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("更新农事提醒失败", e);
            return createErrorResponse("更新农事提醒失败：" + e.getMessage());
        }
    }

    /**
     * 切换提醒启用状态
     */
    @Operation(summary = "切换提醒状态", 
               description = "启用或禁用指定的农事提醒，通过请求头携带satoken进行认证")
    @PutMapping("/reminders/{reminderId}/toggle")
    public ResponseEntity<Map<String, Object>> toggleReminderEnabled(
            HttpServletRequest request,
            @Parameter(description = "提醒ID", example = "1") @PathVariable Long reminderId,
            @Parameter(description = "是否启用", example = "true") @RequestParam boolean enabled) {
        try {
            Long userId = getCurrentUserId(request);
            farmService.toggleReminderEnabled(userId, reminderId, enabled);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", enabled ? "已启用提醒" : "已禁用提醒");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("切换提醒状态失败", e);
            return createErrorResponse("操作失败：" + e.getMessage());
        }
    }

    /**
     * 标记提醒已处理
     */
    @Operation(summary = "标记提醒已处理", 
               description = "标记指定农事提醒为已处理，通过请求头携带satoken进行认证")
    @PutMapping("/reminders/{reminderId}/completed")
    public ResponseEntity<Map<String, Object>> markReminderCompleted(
            HttpServletRequest request,
            @Parameter(description = "提醒ID", example = "1") @PathVariable Long reminderId) {
        try {
            Long userId = getCurrentUserId(request);
            farmService.markReminderCompleted(userId, reminderId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "已标记提醒为已处理");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("标记提醒已处理失败", e);
            return createErrorResponse("操作失败：" + e.getMessage());
        }
    }

    /**
     * 删除农事提醒
     */
    @Operation(summary = "删除农事提醒", 
               description = "删除指定的农事提醒，通过请求头携带satoken进行认证")
    @DeleteMapping("/reminders/{reminderId}")
    public ResponseEntity<Map<String, Object>> deleteReminder(
            HttpServletRequest request,
            @Parameter(description = "提醒ID", example = "1") @PathVariable Long reminderId) {
        try {
            Long userId = getCurrentUserId(request);
            farmService.deleteReminder(userId, reminderId);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "删除农事提醒成功");
            
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            log.error("删除农事提醒失败", e);
            return createErrorResponse("删除农事提醒失败：" + e.getMessage());
        }
    }


    // ==================== 私有方法 ====================

    /**
     * 获取当前用户ID（从请求头获取）
     */
    private Long getCurrentUserId(HttpServletRequest request) {
        // 简化版本：从请求参数或请求头获取用户ID
        // 在实际项目中，这里应该从JWT token或session中解析用户ID
        String userIdStr = request.getParameter("userId");
        if (userIdStr == null) {
            userIdStr = request.getHeader("userId");
        }
        if (userIdStr == null) {
            userIdStr = "1"; // 默认用户ID，仅用于测试
        }
        return Long.parseLong(userIdStr);
    }

    /**
     * 创建错误响应
     */
    private ResponseEntity<Map<String, Object>> createErrorResponse(String message) {
        Map<String, Object> response = new HashMap<>();
        response.put("success", false);
        response.put("message", message);
        return ResponseEntity.badRequest().body(response);
    }
}




