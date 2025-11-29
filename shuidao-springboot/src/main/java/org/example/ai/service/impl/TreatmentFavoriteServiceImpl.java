package org.example.ai.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.example.ai.dto.TreatmentFavoriteInfo;
import org.example.ai.dto.TreatmentFavoriteRequest;
import org.example.ai.dto.TreatmentFavoritePageResult;
import org.example.ai.entity.TreatmentFavorite;
import org.example.ai.mapper.TreatmentFavoriteMapper;
import org.example.ai.service.TreatmentFavoriteService;
import org.springframework.stereotype.Service;

import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 治疗措施收藏服务实现类
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class TreatmentFavoriteServiceImpl implements TreatmentFavoriteService {
    
    private final TreatmentFavoriteMapper treatmentFavoriteMapper;
    private final ObjectMapper objectMapper;
    
    private static final DateTimeFormatter DATE_TIME_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    
    @Override
    public Long addTreatmentFavorite(Long userId, TreatmentFavoriteRequest request) {
        try {
            log.info("用户{}添加治疗措施收藏: {}", userId, request.getDiseaseName());
            
            TreatmentFavorite favorite = new TreatmentFavorite();
            favorite.setUserId(userId);
            favorite.setDiseaseName(request.getDiseaseName());
            favorite.setFieldArea(request.getFieldArea());
            favorite.setBudget(request.getBudget());
            favorite.setCombinationAdvice(request.getCombinationAdvice());
            favorite.setRecommendSummary(request.getRecommendSummary());
            favorite.setTotalCost(request.getTotalCost());
            
            // 手动设置时间
            java.time.LocalDateTime now = java.time.LocalDateTime.now();
            favorite.setCreateTime(now);
            favorite.setUpdateTime(now);
            
            // 将农药列表转换为JSON字符串存储
            if (request.getPesticides() != null && !request.getPesticides().isEmpty()) {
                String pesticidesJson = objectMapper.writeValueAsString(request.getPesticides());
                favorite.setRecommendedPesticides(pesticidesJson);
            }
            
            int result = treatmentFavoriteMapper.insert(favorite);
            if (result > 0) {
                log.info("治疗措施收藏添加成功，ID: {}", favorite.getId());
                return favorite.getId();
            } else {
                log.error("添加收藏失败");
                return null;
            }
            
        } catch (JsonProcessingException e) {
            log.error("农药信息JSON序列化失败", e);
            return null;
        } catch (Exception e) {
            log.error("添加治疗措施收藏失败", e);
            return null;
        }
    }
    
    @Override
    public boolean deleteTreatmentFavorite(Long userId, Long favoriteId) {
        try {
            log.info("用户{}删除治疗措施收藏: {}", userId, favoriteId);
            
            QueryWrapper<TreatmentFavorite> queryWrapper = new QueryWrapper<>();
            queryWrapper.eq("id", favoriteId).eq("user_id", userId);
            
            int result = treatmentFavoriteMapper.delete(queryWrapper);
            if (result > 0) {
                log.info("治疗措施收藏删除成功");
                return true;
            } else {
                log.error("收藏不存在或无权限删除");
                return false;
            }
            
        } catch (Exception e) {
            log.error("删除治疗措施收藏失败", e);
            return false;
        }
    }
    
    @Override
    public TreatmentFavoritePageResult getUserTreatmentFavorites(Long userId, int page, int size) {
        try {
            log.info("查询用户{}的治疗措施收藏，页码: {}, 大小: {}", userId, page, size);
            
            // 使用MyBatis-Plus的QueryWrapper和分页
            QueryWrapper<TreatmentFavorite> queryWrapper = new QueryWrapper<>();
            queryWrapper.eq("user_id", userId)
                       .orderByDesc("create_time");
            
            Page<TreatmentFavorite> pageObj = new Page<>(page, size);
            Page<TreatmentFavorite> result = treatmentFavoriteMapper.selectPage(pageObj, queryWrapper);
            
            List<TreatmentFavoriteInfo> favorites = result.getRecords().stream()
                    .map(this::convertToInfo)
                    .collect(Collectors.toList());
            
            TreatmentFavoritePageResult pageResult = new TreatmentFavoritePageResult();
            pageResult.setFavorites(favorites);
            pageResult.setTotal(result.getTotal());
            pageResult.setPages(result.getPages());
            pageResult.setCurrent(result.getCurrent());
            pageResult.setSize(result.getSize());
            
            return pageResult;
            
        } catch (Exception e) {
            log.error("查询治疗措施收藏失败", e);
            return new TreatmentFavoritePageResult();
        }
    }
    
    @Override
    public TreatmentFavoriteInfo getTreatmentFavoriteDetail(Long userId, Long favoriteId) {
        try {
            log.info("查询用户{}的治疗措施收藏详情: {}", userId, favoriteId);
            
            QueryWrapper<TreatmentFavorite> queryWrapper = new QueryWrapper<>();
            queryWrapper.eq("id", favoriteId).eq("user_id", userId);
            
            TreatmentFavorite favorite = treatmentFavoriteMapper.selectOne(queryWrapper);
            if (favorite == null) {
                log.error("收藏不存在或无权限查看");
                return null;
            }
            
            return convertToInfo(favorite);
            
        } catch (Exception e) {
            log.error("查询治疗措施收藏详情失败", e);
            return null;
        }
    }
    
    /**
     * 转换为信息DTO
     */
    private TreatmentFavoriteInfo convertToInfo(TreatmentFavorite favorite) {
        TreatmentFavoriteInfo info = new TreatmentFavoriteInfo();
        info.setId(favorite.getId());
        info.setDiseaseName(favorite.getDiseaseName());
        info.setFieldArea(favorite.getFieldArea());
        info.setBudget(favorite.getBudget());
        info.setCombinationAdvice(favorite.getCombinationAdvice());
        info.setRecommendSummary(favorite.getRecommendSummary());
        info.setTotalCost(favorite.getTotalCost());
        
        // 格式化时间
        if (favorite.getCreateTime() != null) {
            info.setCreateTime(favorite.getCreateTime().format(DATE_TIME_FORMATTER));
        }
        
        // 解析农药JSON
        if (favorite.getRecommendedPesticides() != null && !favorite.getRecommendedPesticides().isEmpty()) {
            try {
                List<TreatmentFavoriteInfo.RecommendedPesticideInfo> pesticides = 
                    objectMapper.readValue(favorite.getRecommendedPesticides(), 
                        new TypeReference<List<TreatmentFavoriteInfo.RecommendedPesticideInfo>>() {});
                info.setPesticides(pesticides);
            } catch (JsonProcessingException e) {
                log.error("解析农药JSON失败", e);
                info.setPesticides(List.of());
            }
        }
        
        return info;
    }
}
