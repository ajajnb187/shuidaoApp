package org.example.ai.service;

import org.example.ai.dto.TreatmentFavoriteInfo;
import org.example.ai.dto.TreatmentFavoritePageResult;
import org.example.ai.dto.TreatmentFavoriteRequest;

/**
 * 治疗措施收藏服务接口
 */
public interface TreatmentFavoriteService {
    
    /**
     * 添加治疗措施收藏
     * @return 收藏ID，失败返回null
     */
    Long addTreatmentFavorite(Long userId, TreatmentFavoriteRequest request);
    
    /**
     * 删除治疗措施收藏
     */
    boolean deleteTreatmentFavorite(Long userId, Long favoriteId);
    
    /**
     * 分页查询用户的治疗措施收藏
     */
    TreatmentFavoritePageResult getUserTreatmentFavorites(Long userId, int page, int size);
    
    /**
     * 获取治疗措施收藏详情
     */
    TreatmentFavoriteInfo getTreatmentFavoriteDetail(Long userId, Long favoriteId);
}
