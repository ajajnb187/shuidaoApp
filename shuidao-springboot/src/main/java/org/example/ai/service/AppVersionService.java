package org.example.ai.service;

import org.example.ai.dto.AppVersionCreateRequest;
import org.example.ai.dto.AppVersionInfo;
import org.example.ai.entity.AppVersion;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

/**
 * APP版本管理服务接口
 */
public interface AppVersionService {
    
    /**
     * 获取最新版本信息
     * @param platform 平台名称
     * @return 最新版本信息
     */
    AppVersion getLatestVersion(String platform);
    
    /**
     * 检查更新
     * @param currentVersionCode 当前版本代码
     * @param platform 平台名称
     * @return 版本信息
     */
    AppVersionInfo checkUpdate(Integer currentVersionCode, String platform);
    
    /**
     * 创建版本
     * @param request 创建请求
     * @param creator 创建人
     * @return 版本信息
     */
    AppVersion createVersion(AppVersionCreateRequest request, String creator);
    
    /**
     * 更新版本
     * @param id 版本ID
     * @param request 更新请求
     * @param updater 更新人
     * @return 版本信息
     */
    AppVersion updateVersion(Long id, AppVersionCreateRequest request, String updater);
    
    /**
     * 删除版本
     * @param id 版本ID
     */
    void deleteVersion(Long id);
    
    /**
     * 获取版本列表（分页）
     * @param page 页码
     * @param size 每页大小
     * @param platform 平台（可选）
     * @return 版本列表
     */
    Page<AppVersion> getVersionList(Integer page, Integer size, String platform);
    
    /**
     * 启用/禁用版本
     * @param id 版本ID
     * @param enabled 是否启用
     * @return 版本信息
     */
    AppVersion toggleVersionStatus(Long id, Boolean enabled);
}
