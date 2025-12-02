package org.example.ai.mapper;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Select;
import org.example.ai.entity.AppVersion;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;

/**
 * APP版本管理Mapper
 */
@Mapper
public interface AppVersionMapper extends BaseMapper<AppVersion> {
    
    /**
     * 获取指定平台的最新启用版本
     * @param platform 平台名称
     * @return 最新版本信息
     */
    @Select("SELECT * FROM app_version " +
            "WHERE platform = #{platform} AND is_enabled = 1 " +
            "ORDER BY version_code DESC LIMIT 1")
    AppVersion getLatestVersion(String platform);
}
