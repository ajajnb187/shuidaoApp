package org.example.ai.service.impl;

import java.time.LocalDateTime;

import org.example.ai.dto.AppVersionCreateRequest;
import org.example.ai.dto.AppVersionInfo;
import org.example.ai.entity.AppVersion;
import org.example.ai.mapper.AppVersionMapper;
import org.example.ai.service.AppVersionService;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * APP版本管理服务实现类
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AppVersionServiceImpl implements AppVersionService {
    
    private final AppVersionMapper appVersionMapper;
    
    @Override
    public AppVersion getLatestVersion(String platform) {
        return appVersionMapper.getLatestVersion(platform);
    }
    
    @Override
    public AppVersionInfo checkUpdate(Integer currentVersionCode, String platform) {
        // 获取最新版本
        AppVersion latestVersion = getLatestVersion(platform);
        
        if (latestVersion == null) {
            throw new RuntimeException("未找到可用的版本信息");
        }
        
        // 判断是否需要更新
        boolean needUpdate = currentVersionCode == null || currentVersionCode < latestVersion.getVersionCode();
        
        // 构建返回信息
        AppVersionInfo versionInfo = AppVersionInfo.builder()
                .versionName(latestVersion.getVersionName())
                .versionCode(latestVersion.getVersionCode())
                .needUpdate(needUpdate)
                .forceUpdate(latestVersion.getIsForceUpdate())
                .updateTitle(needUpdate ? latestVersion.getUpdateTitle() : "已是最新版本")
                .updateDescription(needUpdate ? latestVersion.getUpdateDescription() : "您当前使用的是最新版本，无需更新")
                .downloadUrl(latestVersion.getDownloadUrl())
                .appGalleryUrl(latestVersion.getAppGalleryUrl())
                .updateTime(latestVersion.getReleaseTime())
                .fileSize(latestVersion.getFileSize() != null ? latestVersion.getFileSize().doubleValue() : null)
                .changeLog(latestVersion.getChangeLog())
                .build();
        
        log.info("版本检查完成 - 当前版本: {}, 最新版本: {}, 需要更新: {}", 
                currentVersionCode, latestVersion.getVersionCode(), needUpdate);
        
        return versionInfo;
    }
    
    @Override
    @Transactional(rollbackFor = Exception.class)
    public AppVersion createVersion(AppVersionCreateRequest request, String creator) {
        // 检查版本代码是否已存在
        LambdaQueryWrapper<AppVersion> queryWrapper = new LambdaQueryWrapper<>();
        queryWrapper.eq(AppVersion::getVersionCode, request.getVersionCode())
                   .eq(AppVersion::getPlatform, request.getPlatform());
        
        if (appVersionMapper.selectCount(queryWrapper) > 0) {
            throw new RuntimeException("该平台的版本代码已存在");
        }
        
        // 创建版本信息
        AppVersion appVersion = new AppVersion();
        BeanUtils.copyProperties(request, appVersion);
        appVersion.setReleaseTime(LocalDateTime.now());
        appVersion.setCreator(creator);
        appVersion.setCreateTime(LocalDateTime.now());
        appVersion.setUpdateTime(LocalDateTime.now());
        
        appVersionMapper.insert(appVersion);
        
        log.info("创建版本成功 - 版本: {}, 平台: {}, 创建人: {}", 
                request.getVersionName(), request.getPlatform(), creator);
        
        return appVersion;
    }
    
    @Override
    @Transactional(rollbackFor = Exception.class)
    public AppVersion updateVersion(Long id, AppVersionCreateRequest request, String updater) {
        AppVersion appVersion = appVersionMapper.selectById(id);
        if (appVersion == null) {
            throw new RuntimeException("版本信息不存在");
        }
        
        // 如果修改了版本代码，检查是否冲突
        if (!appVersion.getVersionCode().equals(request.getVersionCode())) {
            LambdaQueryWrapper<AppVersion> queryWrapper = new LambdaQueryWrapper<>();
            queryWrapper.eq(AppVersion::getVersionCode, request.getVersionCode())
                       .eq(AppVersion::getPlatform, request.getPlatform())
                       .ne(AppVersion::getId, id);
            
            if (appVersionMapper.selectCount(queryWrapper) > 0) {
                throw new RuntimeException("该平台的版本代码已存在");
            }
        }
        
        // 更新版本信息
        BeanUtils.copyProperties(request, appVersion);
        appVersion.setUpdater(updater);
        appVersion.setUpdateTime(LocalDateTime.now());
        
        appVersionMapper.updateById(appVersion);
        
        log.info("更新版本成功 - ID: {}, 版本: {}, 更新人: {}", id, request.getVersionName(), updater);
        
        return appVersion;
    }
    
    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteVersion(Long id) {
        AppVersion appVersion = appVersionMapper.selectById(id);
        if (appVersion == null) {
            throw new RuntimeException("版本信息不存在");
        }
        
        appVersionMapper.deleteById(id);
        
        log.info("删除版本成功 - ID: {}, 版本: {}", id, appVersion.getVersionName());
    }
    
    @Override
    public Page<AppVersion> getVersionList(Integer page, Integer size, String platform) {
        Page<AppVersion> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<AppVersion> queryWrapper = new LambdaQueryWrapper<>();
        
        if (platform != null && !platform.isEmpty()) {
            queryWrapper.eq(AppVersion::getPlatform, platform);
        }
        
        queryWrapper.orderByDesc(AppVersion::getVersionCode);
        
        return appVersionMapper.selectPage(pageParam, queryWrapper);
    }
    
    @Override
    @Transactional(rollbackFor = Exception.class)
    public AppVersion toggleVersionStatus(Long id, Boolean enabled) {
        AppVersion appVersion = appVersionMapper.selectById(id);
        if (appVersion == null) {
            throw new RuntimeException("版本信息不存在");
        }
        
        appVersion.setIsEnabled(enabled);
        appVersion.setUpdateTime(LocalDateTime.now());
        
        appVersionMapper.updateById(appVersion);
        
        log.info("切换版本状态成功 - ID: {}, 版本: {}, 启用: {}", id, appVersion.getVersionName(), enabled);
        
        return appVersion;
    }
}
