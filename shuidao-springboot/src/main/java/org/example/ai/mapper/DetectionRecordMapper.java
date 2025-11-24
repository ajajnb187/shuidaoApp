package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.example.ai.entity.DetectionRecord;

import java.util.Map;

/**
 * 检测历史记录Mapper
 */
@Mapper
public interface DetectionRecordMapper extends BaseMapper<DetectionRecord> {

    /**
     * 获取用户检测统计信息
     * 根据disease_name字段判断是否健康
     * 使用 COALESCE 确保不返回 NULL
     */
    @Select("SELECT " +
            "COUNT(*) as total_count, " +
            "COALESCE(SUM(CASE WHEN disease_name = '健康' OR disease_name = '正常' THEN 1 ELSE 0 END), 0) as healthy_count, " +
            "COALESCE(SUM(CASE WHEN disease_name != '健康' AND disease_name != '正常' AND disease_name IS NOT NULL THEN 1 ELSE 0 END), 0) as disease_count " +
            "FROM detection_records " +
            "WHERE user_id = #{userId}")
    Map<String, Object> getUserDetectionStats(@Param("userId") Long userId);
}


