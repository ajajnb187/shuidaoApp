package org.example.ai.service;

import java.util.List;
import java.util.Map;

import org.example.ai.dto.DetectionRecordDTO;
import org.example.ai.dto.DetectionStatsDTO;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

/**
 * 检测服务接口
 */
public interface DetectionService {

    /**
     * 获取用户检测历史列表（分页）
     */
    List<DetectionRecordDTO> getUserDetectionHistory(Long userId, int page, int size);

    /**
     * 获取用户检测历史总数
     */
    long getUserDetectionCount(Long userId);

    /**
     * 获取用户检测统计信息
     */
    DetectionStatsDTO getUserDetectionStats(Long userId);

    /**
     * 根据ID获取检测记录
     */
    DetectionRecordDTO getDetectionRecordById(Long userId, Long recordId);

    /**
     * 创建检测记录
     */
    DetectionRecordDTO createDetectionRecord(Long userId, DetectionRecordDTO recordDTO);

    /**
     * 删除检测记录
     */
    void deleteDetectionRecord(Long userId, Long recordId);

    /**
     * 清空用户检测历史
     */
    void clearUserDetectionHistory(Long userId);

    // ============ 管理员功能 ============

    /**
     * 获取所有检测记录（分页，管理员）
     */
    Page<DetectionRecordDTO> getAllDetectionRecords(int page, int size, String diseaseName, String startDate, String endDate);

    /**
     * 获取全局检测统计（管理员）
     */
    Map<String, Object> getGlobalDetectionStats();

    /**
     * 获取检测趋势（管理员）
     */
    Map<String, Object> getDetectionTrend(int days);
    
    /**
     * 获取所有出现过的病虫害名称列表
     */
    List<String> getAllDiseaseNames();
    
    /**
     * 导出检测图片数据集为zip文件
     * @param diseaseName 病虫害名称（可选，不传则导出所有）
     * @param recordIds 检测记录ID列表（可选，不传则按diseaseName导出所有）
     * @param outputStream 输出流
     */
    void exportDataset(String diseaseName, List<Long> recordIds, java.io.OutputStream outputStream) throws Exception;
}


