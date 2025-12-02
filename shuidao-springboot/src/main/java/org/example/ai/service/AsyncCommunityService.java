package org.example.ai.service;

import org.example.ai.entity.CommunityPost;
import org.example.ai.mapper.CommunityPostMapper;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;

import com.baomidou.mybatisplus.core.conditions.update.UpdateWrapper;

import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 社区异步处理服务
 * 用于异步执行耗时操作，避免阻塞用户请求
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AsyncCommunityService {

    private final AIContentModerationService aiModerationService;
    private final GeocodingService geocodingService;
    private final CommunityPostMapper postMapper;

    /**
     * 异步处理帖子的AI审核和定位
     * 
     * @param postId 帖子ID
     * @param title 帖子标题
     * @param content 帖子内容
     * @param frontendLocation 前端传来的定位（可能为空）
     * @param clientIp 客户端IP地址（用于IP定位）
     */
    @Async
    public void processPostModeration(Long postId, String title, String content, 
                                      String frontendLocation, String clientIp) {
        log.info("🔄 [异步] 开始处理帖子审核和定位 - 帖子ID: {}", postId);
        
        try {
            // 1. AI内容审核（耗时操作）
            log.info("🤖 [异步] 开始AI内容审核...");
            AIContentModerationService.ModerationResult moderationResult = 
                aiModerationService.moderateContent(title, content);
            
            int isPrivate = moderationResult.isPrivate() ? 1 : 0;
            
            if (!moderationResult.isSafe()) {
                log.warn("🚫 [异步] AI检测到不安全内容 - 帖子ID: {}, 风险等级: {}, 类别: {}", 
                    postId, moderationResult.getRiskLevel(), moderationResult.getRiskCategory());
            } else {
                log.info("✅ [异步] AI审核通过 - 帖子ID: {}", postId);
            }
            
            // 2. 处理定位信息（耗时操作）
            String finalLocation = determineFinalLocation(frontendLocation, clientIp);
            
            // 3. 更新帖子的审核状态和定位信息
            UpdateWrapper<CommunityPost> updateWrapper = new UpdateWrapper<>();
            updateWrapper.eq("id", postId)
                        .set("is_private", isPrivate);
            
            // 如果定位成功且前端未提供定位，则更新
            if (finalLocation != null && !finalLocation.isEmpty() && 
                (frontendLocation == null || frontendLocation.trim().isEmpty())) {
                updateWrapper.set("location", finalLocation);
                log.info("📍 [异步] 更新后端定位信息: {}", finalLocation);
            }
            
            postMapper.update(null, updateWrapper);
            
            log.info("✅ [异步] 帖子审核和定位处理完成 - 帖子ID: {}", postId);
            
        } catch (Exception e) {
            log.error("❌ [异步] 处理帖子审核和定位失败 - 帖子ID: {}", postId, e);
            // 异步处理失败不影响帖子发布，只记录日志
        }
    }
    
    /**
     * 确定最终位置信息（前端GPS优先，后端IP备选）
     * @param frontendLocation 前端提供的定位
     * @param clientIp 客户端IP地址
     */
    private String determineFinalLocation(String frontendLocation, String clientIp) {
        log.info("📍 [异步-定位] 开始处理定位信息...");
        
        // 1. 优先使用前端传来的定位
        if (frontendLocation != null && !frontendLocation.trim().isEmpty()) {
            log.info("✅ [异步-定位] 使用前端GPS定位: {}", frontendLocation);
            return frontendLocation.trim();
        }
        
        // 2. 前端未提供定位，使用后端IP定位备选方案
        log.info("⚠️ [异步-定位] 前端未提供定位，尝试后端IP定位...");
        
        // 检查IP是否有效
        if (clientIp == null || clientIp.trim().isEmpty()) {
            log.warn("⚠️ [异步-定位] 客户端IP为空，无法进行IP定位");
            return null;
        }
        
        try {
            String ipLocation = geocodingService.getLocationByIP(clientIp);
            if (ipLocation != null && !"未知位置".equals(ipLocation)) {
                log.info("✅ [异步-定位] 后端IP定位成功: {}", ipLocation);
                return ipLocation;
            } else {
                log.warn("⚠️ [异步-定位] 后端IP定位失败");
            }
        } catch (Exception e) {
            log.error("❌ [异步-定位] 后端IP定位异常: {}", e.getMessage());
        }
        
        // 3. 所有定位方式都失败，返回空
        log.warn("❌ [异步-定位] 所有定位方式都失败，不设置位置信息");
        return null;
    }
}
