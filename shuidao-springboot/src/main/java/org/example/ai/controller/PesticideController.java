package org.example.ai.controller;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CancellationException;
import java.util.concurrent.CompletableFuture;

import org.example.ai.dto.ApiResponse;
import org.example.ai.entity.Pesticide;
import org.example.ai.service.PesticideService;
import org.springframework.beans.factory.annotation.Autowired;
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
import org.springframework.web.context.request.async.DeferredResult;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;

/**
 * 农药管理Controller
 */
@Tag(name = "农药管理", description = "农药信息查询、成本计算和使用记录管理")
@Slf4j
@RestController
@RequestMapping("/api/pesticides")
@CrossOrigin(origins = "*", maxAge = 3600)
public class PesticideController {

    @Autowired
    private PesticideService pesticideService;

    /**
     * 分页查询农药列表
     */
    @Operation(summary = "查询农药列表", description = "分页查询农药信息，支持关键字和类型筛选")
    @GetMapping
    public ApiResponse<Page<Pesticide>> getPesticideList(
            @Parameter(description = "页码", example = "1") @RequestParam(defaultValue = "1") int current,
            @Parameter(description = "每页数量", example = "20") @RequestParam(defaultValue = "20") int size,
            @Parameter(description = "关键字", example = "杀虫剂") @RequestParam(required = false) String keyword,
            @Parameter(description = "农药类型", example = "杀虫剂") @RequestParam(required = false) String type) {
        
        log.info("查询农药列表 - current: {}, size: {}, keyword: {}, type: {}", current, size, keyword, type);
        
        try {
            Page<Pesticide> page = pesticideService.getPesticideList(current, size, keyword, type);
            return ApiResponse.success(page);
        } catch (Exception e) {
            log.error("查询农药列表失败", e);
            return ApiResponse.error("查询失败: " + e.getMessage());
        }
    }

    /**
     * 获取农药统计数据
     */
    @Operation(summary = "农药统计", description = "获取农药库统计信息")
    @GetMapping("/statistics")
    public ApiResponse<Map<String, Object>> getStatistics() {
        log.info("查询农药统计数据");
        
        try {
            Map<String, Object> stats = pesticideService.getStatistics();
            return ApiResponse.success(stats);
        } catch (Exception e) {
            log.error("查询统计数据失败", e);
            return ApiResponse.error("查询失败: " + e.getMessage());
        }
    }

    /**
     * 根据ID查询农药详情
     */
    @Operation(summary = "农药详情", description = "根据农药ID查询详细信息")
    @GetMapping("/{id}")
    public ApiResponse<Pesticide> getPesticideById(
            @Parameter(description = "农药ID", example = "1") @PathVariable Long id) {
        log.info("查询农药详情 - id: {}", id);
        
        try {
            Pesticide pesticide = pesticideService.getById(id);
            if (pesticide == null) {
                return ApiResponse.error("农药不存在");
            }
            return ApiResponse.success(pesticide);
        } catch (Exception e) {
            log.error("查询农药详情失败", e);
            return ApiResponse.error("查询失败: " + e.getMessage());
        }
    }

    /**
     * 根据病虫害名称查找推荐农药
     */
    @Operation(summary = "查找适用农药", description = "根据病虫害名称查找适用的农药")
    @GetMapping("/find-by-pest")
    public ApiResponse<List<Pesticide>> findByTargetPest(
            @Parameter(description = "病虫害名称", example = "稻瘟病") @RequestParam String pestName) {
        log.info("根据病虫害查找农药 - pestName: {}", pestName);
        
        try {
            List<Pesticide> pesticides = pesticideService.findByTargetPest(pestName);
            return ApiResponse.success(pesticides);
        } catch (Exception e) {
            log.error("查找农药失败", e);
            return ApiResponse.error("查找失败: " + e.getMessage());
        }
    }

    /**
     * 计算农药使用成本
     */
    @Operation(summary = "计算农药成本", description = "根据农药ID和田地面积计算使用成本")
    @PostMapping("/calculate-cost")
    public ApiResponse<Map<String, Object>> calculateCost(
            @Parameter(description = "农药ID", example = "1") @RequestParam Long pesticideId,
            @Parameter(description = "田地面积(亩)", example = "10.5") @RequestParam BigDecimal fieldArea) {
        
        log.info("计算农药成本 - pesticideId: {}, fieldArea: {}亩", pesticideId, fieldArea);
        
        try {
            Map<String, Object> costInfo = pesticideService.calculateCost(pesticideId, fieldArea);
            
            if (costInfo.containsKey("error")) {
                return ApiResponse.error((String) costInfo.get("error"));
            }
            
            return ApiResponse.success(costInfo);
        } catch (Exception e) {
            log.error("计算成本失败", e);
            return ApiResponse.error("计算失败: " + e.getMessage());
        }
    }

    /**
     * AI智能推荐农药并计算成本
     */
    @Operation(summary = "AI农药推荐", description = "AI智能分析并推荐适用农药，自动计算成本")
    @PostMapping("/ai-recommend")
    public DeferredResult<ApiResponse<Map<String, Object>>> aiRecommendPesticides(
            @Parameter(description = "病虫害名称", example = "稻瘟病") @RequestParam String diseaseOrPest,
            @RequestParam BigDecimal fieldArea,
            @RequestParam(required = false) BigDecimal budget) {
        
        log.info("🤖 AI推荐农药 - 病虫害: {}, 面积: {}亩, 预算: {}元", diseaseOrPest, fieldArea, budget);
        
        // 创建DeferredResult，设置60秒超时
        DeferredResult<ApiResponse<Map<String, Object>>> deferredResult = new DeferredResult<>(60000L);
        
        // 创建可中断的AI任务
        CompletableFuture<Map<String, Object>> future = pesticideService.aiRecommendPesticidesAsync(
            diseaseOrPest, fieldArea, budget
        );
        
        // 当客户端断开连接时取消任务
        deferredResult.onTimeout(() -> {
            log.warn("⏱️ AI推荐超时，取消任务");
            future.cancel(true);  // 中断任务
            deferredResult.setResult(ApiResponse.error("AI推荐超时"));
        });
        
        // 当客户端断开连接时取消任务
        deferredResult.onCompletion(() -> {
            if (!future.isDone()) {
                log.warn("🛑 客户端断开连接，取消AI推荐任务");
                future.cancel(true);  // 中断正在运行的任务
            }
        });
        
        // AI任务完成后设置结果
        future.whenComplete((result, ex) -> {
            if (ex != null) {
                if (ex instanceof CancellationException) {
                    log.info("✅ AI推荐任务已被取消");
                    deferredResult.setResult(ApiResponse.error("任务已取消"));
                } else {
                    log.error("❌ AI推荐失败", ex);
                    deferredResult.setResult(ApiResponse.error("推荐失败: " + ex.getMessage()));
                }
            } else {
                if (Boolean.FALSE.equals(result.get("success"))) {
                    deferredResult.setResult(ApiResponse.error((String) result.get("message")));
                } else {
                    log.info("✅ AI推荐成功");
                    deferredResult.setResult(ApiResponse.success(result));
                }
            }
        });
        
        return deferredResult;
    }

    /**
     * 添加农药（管理员功能）
     */
    @PostMapping
    public ApiResponse<String> addPesticide(@RequestBody Pesticide pesticide) {
        log.info("添加农药 - name: {}", pesticide.getName());
        
        try {
            pesticideService.save(pesticide);
            return ApiResponse.success("添加成功", null);
        } catch (Exception e) {
            log.error("添加农药失败", e);
            return ApiResponse.error("添加失败: " + e.getMessage());
        }
    }

    /**
     * 更新农药（管理员功能）
     */
    @PutMapping("/{id}")
    public ApiResponse<String> updatePesticide(@PathVariable Long id, @RequestBody Pesticide pesticide) {
        log.info("更新农药 - id: {}, name: {}", id, pesticide.getName());
        
        try {
            pesticide.setId(id);
            pesticideService.updateById(pesticide);
            return ApiResponse.success("更新成功", null);
        } catch (Exception e) {
            log.error("更新农药失败", e);
            return ApiResponse.error("更新失败: " + e.getMessage());
        }
    }

    /**
     * 删除农药（管理员功能）
     */
    @DeleteMapping("/{id}")
    public ApiResponse<String> deletePesticide(@PathVariable Long id) {
        log.info("删除农药 - id: {}", id);
        
        try {
            pesticideService.removeById(id);
            return ApiResponse.success("删除成功", null);
        } catch (Exception e) {
            log.error("删除农药失败", e);
            return ApiResponse.error("删除失败: " + e.getMessage());
        }
    }
}
