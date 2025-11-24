package org.example.ai.service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;

import org.example.ai.entity.Pesticide;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.baomidou.mybatisplus.extension.service.IService;

/**
 * 农药信息Service接口
 */
public interface PesticideService extends IService<Pesticide> {

    /**
     * 分页查询农药列表
     * @param current 当前页
     * @param size 每页大小
     * @param keyword 搜索关键词（可选）
     * @param type 农药类型（可选）
     * @return 分页结果
     */
    Page<Pesticide> getPesticideList(int current, int size, String keyword, String type);

    /**
     * 获取农药统计数据
     * @return 统计数据Map（total总数、insecticideCount杀虫剂、fungicideCount杀菌剂、herbicideCount除草剂）
     */
    Map<String, Object> getStatistics();

    /**
     * 根据病虫害名称查找推荐农药
     * @param pestName 病虫害名称
     * @return 农药列表
     */
    List<Pesticide> findByTargetPest(String pestName);

    /**
     * AI智能推荐农药并计算成本
     * @param diseaseOrPest 病虫害名称
     * @param fieldArea 农田面积（亩）
     * @param budget 预算（元）可选
     * @return 推荐结果和成本计算
     */
    Map<String, Object> aiRecommendPesticides(String diseaseOrPest, BigDecimal fieldArea, BigDecimal budget);

    /**
     * AI智能推荐农药（异步版本，支持中断）
     * @param diseaseOrPest 病虫害名称
     * @param fieldArea 农田面积（亩）
     * @param budget 预算（元）可选
     * @return 异步推荐结果
     */
    CompletableFuture<Map<String, Object>> aiRecommendPesticidesAsync(String diseaseOrPest, BigDecimal fieldArea, BigDecimal budget);

    /**
     * 计算农药使用成本
     * @param pesticideId 农药ID
     * @param fieldArea 农田面积（亩）
     * @return 成本详情
     */
    Map<String, Object> calculateCost(Long pesticideId, BigDecimal fieldArea);
}
