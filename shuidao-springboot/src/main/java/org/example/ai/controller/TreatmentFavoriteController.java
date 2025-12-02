package org.example.ai.controller;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.TreatmentFavoriteInfo;
import org.example.ai.dto.TreatmentFavoritePageResult;
import org.example.ai.dto.TreatmentFavoriteRequest;
import org.example.ai.service.TreatmentFavoriteService;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import cn.dev33.satoken.stp.StpUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 治疗措施收藏控制器
 */
@Slf4j
@RestController
@RequestMapping("/api/treatment-favorites")
@RequiredArgsConstructor
public class TreatmentFavoriteController {
    
    private final TreatmentFavoriteService treatmentFavoriteService;
    
    /**
     * 添加治疗措施收藏
     */
    @PostMapping
    public ApiResponse<Long> addTreatmentFavorite(@RequestBody TreatmentFavoriteRequest request) {
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("用户{}添加治疗措施收藏", userId);
        Long favoriteId = treatmentFavoriteService.addTreatmentFavorite(userId, request);
        return favoriteId != null ? ApiResponse.success(favoriteId) : ApiResponse.error("添加收藏失败");
    }
    
    /**
     * 删除治疗措施收藏
     */
    @DeleteMapping("/{favoriteId}")
    public ApiResponse<Void> deleteTreatmentFavorite(@PathVariable Long favoriteId) {
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("用户{}删除治疗措施收藏: {}", userId, favoriteId);
        boolean success = treatmentFavoriteService.deleteTreatmentFavorite(userId, favoriteId);
        return success ? ApiResponse.success() : ApiResponse.error("删除收藏失败");
    }
    
    /**
     * 分页查询用户的治疗措施收藏
     */
    @GetMapping
    public ApiResponse<TreatmentFavoritePageResult> getUserTreatmentFavorites(
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size) {
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("查询用户{}的治疗措施收藏", userId);
        TreatmentFavoritePageResult result = treatmentFavoriteService.getUserTreatmentFavorites(userId, page, size);
        return ApiResponse.success(result);
    }
    
    /**
     * 获取治疗措施收藏详情
     */
    @GetMapping("/{favoriteId}")
    public ApiResponse<TreatmentFavoriteInfo> getTreatmentFavoriteDetail(@PathVariable Long favoriteId) {
        Long userId = StpUtil.getLoginIdAsLong();
        log.info("查询用户{}的治疗措施收藏详情: {}", userId, favoriteId);
        TreatmentFavoriteInfo info = treatmentFavoriteService.getTreatmentFavoriteDetail(userId, favoriteId);
        return info != null ? ApiResponse.success(info) : ApiResponse.error("收藏不存在");
    }
}
