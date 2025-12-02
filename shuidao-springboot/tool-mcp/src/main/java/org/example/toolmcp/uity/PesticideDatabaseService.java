package org.example.toolmcp.uity;

import lombok.extern.slf4j.Slf4j;
import org.example.toolmcp.entity.Pesticide;
import org.example.toolmcp.mapper.PesticideMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * 农药数据库服务 - 内部服务
 * 供优化工具调用，不直接暴露给AI
 */
@Slf4j
@Service
public class PesticideDatabaseService {

    @Autowired
    private PesticideMapper pesticideMapper;

    /**
     * 根据病虫害名称搜索农药
     */
    public List<Pesticide> searchPesticidesByDisease(String diseaseOrPestName) {
        log.info("[内部服务] 搜索针对病虫害的农药: {}", diseaseOrPestName);
        
        try {
            List<Pesticide> pesticides = pesticideMapper.findByTargetPest(diseaseOrPestName);
            log.info("[内部服务] 找到 {} 条相关农药", pesticides.size());
            return pesticides;
        } catch (Exception e) {
            log.error("[内部服务] 搜索农药失败", e);
            throw new RuntimeException("搜索失败: " + e.getMessage(), e);
        }
    }

    /**
     * 查询所有推荐的农药
     */
    public List<Pesticide> getAllRecommendedPesticides() {
        log.info("[内部服务] 查询所有推荐的农药");
        
        try {
            List<Pesticide> pesticides = pesticideMapper.getAllRecommended();
            log.info("[内部服务] 查询到 {} 条农药记录", pesticides.size());
            return pesticides;
        } catch (Exception e) {
            log.error("[内部服务] 查询农药失败", e);
            throw new RuntimeException("查询失败: " + e.getMessage(), e);
        }
    }

    /**
     * 根据ID获取农药详情
     */
    public Pesticide getPesticideById(Long id) {
        log.info("[内部服务] 查询农药详情 - ID: {}", id);
        
        try {
            Pesticide pesticide = pesticideMapper.selectById(id);
            if (pesticide == null) {
                throw new RuntimeException("未找到ID为 " + id + " 的农药");
            }
            return pesticide;
        } catch (Exception e) {
            log.error("[内部服务] 查询农药详情失败", e);
            throw new RuntimeException("查询失败: " + e.getMessage(), e);
        }
    }
}
