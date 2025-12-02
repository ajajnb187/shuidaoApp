package org.example.ai.service.impl;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.example.ai.dto.ChangePasswordRequest;
import org.example.ai.dto.HuaweiAccountLoginRequest;
import org.example.ai.dto.LoginRequest;
import org.example.ai.dto.LoginResponse;
import org.example.ai.dto.RegisterRequest;
import org.example.ai.dto.UpdateProfileRequest;
import org.example.ai.dto.UserVO;
import org.example.ai.entity.SysUser;
import org.example.ai.entity.SysUserStats;
import org.example.ai.mapper.SysUserMapper;
import org.example.ai.mapper.SysUserStatsMapper;
import org.example.ai.service.HuaweiOAuthService;
import org.example.ai.service.UserService;
import org.springframework.beans.BeanUtils;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import cn.dev33.satoken.stp.StpUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 用户服务实现类 - 使用SaToken + Redis管理
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class UserServiceImpl implements UserService {

    private final SysUserMapper userMapper;
    private final SysUserStatsMapper userStatsMapper;
    private final BCryptPasswordEncoder passwordEncoder;
    private final HuaweiOAuthService huaweiOAuthService;

    @Override
    public LoginResponse login(LoginRequest request) {
        log.info("用户登录请求: {}", request.getUsername());
        
        // 1. 查询用户
        SysUser user = getUserByUsername(request.getUsername());
        if (user == null) {
            log.warn("登录失败: 用户不存在 - {}", request.getUsername());
            throw new RuntimeException("用户名或密码错误");
        }

        // 2. 验证密码
        if (!passwordEncoder.matches(request.getPassword(), user.getPassword())) {
            log.warn("登录失败: 密码错误 - {}", request.getUsername());
            throw new RuntimeException("用户名或密码错误");
        }

        // 3. 检查用户状态
        if (user.getStatus() == 0) {
            log.warn("登录失败: 账户被禁用 - {}", request.getUsername());
            throw new RuntimeException("账户已被禁用");
        }

        // 4. 使用SaToken登录，自动生成token并存储到Redis
        StpUtil.login(user.getId());
        
        // 6. 获取SaToken生成的token
        String token = StpUtil.getTokenValue();
        
        // 7. 将用户信息存储到Session（SaToken的Session，存储在Redis中）
        // 注意：SaToken的Session不允许设置null值，需要做null检查
        StpUtil.getSession().set("userId", user.getId());
        StpUtil.getSession().set("username", user.getUsername());
        if (user.getAddress() != null) {
            StpUtil.getSession().set("address", user.getAddress());
        }
        StpUtil.getSession().set("role", user.getRole());
        
        // 8. 更新用户统计信息（登录次数和最后登录时间）
        updateUserLoginStats(user.getId());
        
        log.info("✅ 管理员登录成功: {} (角色: {}) -> Token: {}, 已存储到Redis", 
            user.getUsername(), user.getRole(), token.substring(0, 10) + "...");

        // 9. 转换为VO并返回（包含最新的统计信息）
        UserVO userVO = convertToVO(user);
        return new LoginResponse(token, userVO);
    }

    @Override
    @Transactional
    public UserVO register(RegisterRequest request) {
        log.info("用户注册请求: {}", request.getUsername());
        
        // 1. 检查用户名是否已存在
        if (getUserByUsername(request.getUsername()) != null) {
            log.warn("注册失败: 用户名已存在 - {}", request.getUsername());
            throw new RuntimeException("用户名已存在");
        }

        // 2. 检查手机号是否已存在（如果提供了手机号）
        if (request.getPhone() != null && !request.getPhone().trim().isEmpty()) {
            LambdaQueryWrapper<SysUser> phoneQuery = new LambdaQueryWrapper<>();
            phoneQuery.eq(SysUser::getPhone, request.getPhone());
            if (userMapper.selectOne(phoneQuery) != null) {
                log.warn("注册失败: 手机号已存在 - {}", request.getPhone());
                throw new RuntimeException("手机号已被注册");
            }
        }

        // 3. 创建用户
        SysUser user = new SysUser();
        user.setUsername(request.getUsername());
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setPhone(request.getPhone());
        user.setEmail(request.getEmail());
        user.setNickname(request.getUsername()); // 默认昵称为用户名
        user.setStatus(1); // 默认启用
        user.setRole("USER"); // 默认角色为普通用户
        user.setCreateTime(LocalDateTime.now());

        userMapper.insert(user);

        // 4. 创建用户统计信息
        SysUserStats stats = new SysUserStats();
        stats.setUserId(user.getId());
        stats.setLoginCount(0);
        userStatsMapper.insert(stats);

        log.info("用户注册成功: {}", user.getUsername());
        return convertToVO(user);
    }

    @Override
    @Transactional
    public LoginResponse huaweiAccountLogin(HuaweiAccountLoginRequest request) {
        log.info("华为账号登录请求: authCode={}", request.getAuthorizationCode().substring(0, 10) + "...");
        
        // 1. 验证授权码并获取真实用户信息（调用华为OAuth服务器）
        HuaweiAccountLoginRequest verifiedUserInfo = huaweiOAuthService.verifyAndGetUserInfo(request.getAuthorizationCode());
        
        // 如果验证服务返回null，表示跳过验证（开发模式），使用前端传来的数据
        if (verifiedUserInfo == null) {
            log.warn("⚠️ 授权码验证被跳过，使用前端数据（仅开发环境）");
            verifiedUserInfo = request;
        } else {
            log.info("✅ 授权码验证成功，使用华为服务器返回的用户信息");
            // 使用验证后的真实数据，但保留前端传来的授权码
            verifiedUserInfo.setAuthorizationCode(request.getAuthorizationCode());
            verifiedUserInfo.setIdToken(request.getIdToken());
        }
        
        // 2. 检查必要字段
        if (verifiedUserInfo.getOpenId() == null || verifiedUserInfo.getOpenId().isEmpty()) {
            log.error("OpenID为空，登录失败");
            throw new RuntimeException("华为账号信息异常，请重试");
        }
        
        log.info("处理华为账号登录: OpenID={}", verifiedUserInfo.getOpenId());
        
        // 3. 根据华为OpenID查询用户
        LambdaQueryWrapper<SysUser> query = new LambdaQueryWrapper<>();
        query.eq(SysUser::getHuaweiOpenId, verifiedUserInfo.getOpenId());
        SysUser user = userMapper.selectOne(query);
        
        // 4. 如果用户不存在，自动注册
        if (user == null) {
            log.info("华为账号首次登录，创建新用户: OpenID={}", verifiedUserInfo.getOpenId());
            user = createUserFromHuaweiAccount(verifiedUserInfo);
        } else {
            log.info("华为账号用户已存在: username={}", user.getUsername());
            
            // 更新用户信息（如果有变化）
            boolean needUpdate = false;
            if (verifiedUserInfo.getDisplayName() != null && !verifiedUserInfo.getDisplayName().equals(user.getNickname())) {
                user.setNickname(verifiedUserInfo.getDisplayName());
                needUpdate = true;
            }
            if (verifiedUserInfo.getAvatarUrl() != null && !verifiedUserInfo.getAvatarUrl().equals(user.getAvatar())) {
                user.setAvatar(verifiedUserInfo.getAvatarUrl());
                needUpdate = true;
            }
            if (verifiedUserInfo.getEmail() != null && !verifiedUserInfo.getEmail().equals(user.getEmail())) {
                user.setEmail(verifiedUserInfo.getEmail());
                needUpdate = true;
            }
            if (needUpdate) {
                userMapper.updateById(user);
                log.info("更新华为账号用户信息: username={}", user.getUsername());
            }
        }
        
        // 5. 检查用户状态
        if (user.getStatus() == 0) {
            log.warn("登录失败: 账户被禁用 - {}", user.getUsername());
            throw new RuntimeException("账户已被禁用");
        }
        
        // 6. 使用SaToken登录，自动生成token并存储到Redis
        StpUtil.login(user.getId());
        
        // 7. 获取SaToken生成的token
        String token = StpUtil.getTokenValue();
        
        // 8. 将用户信息存储到Session（SaToken的Session，存储在Redis中）
        // 注意：SaToken的Session不允许设置null值，需要做null检查
        StpUtil.getSession().set("userId", user.getId());
        StpUtil.getSession().set("username", user.getUsername());
        if (user.getAddress() != null) {
            StpUtil.getSession().set("address", user.getAddress());
        }
        StpUtil.getSession().set("role", user.getRole());
        
        // 9. 更新用户登录统计信息
        updateUserLoginStats(user.getId());
        
        log.info("✅ 华为账号登录成功: {} -> Token: {}, 已存储到Redis", 
            user.getUsername(), token.substring(0, 10) + "...");
        
        // 10. 转换为VO并返回
        UserVO userVO = convertToVO(user);
        return new LoginResponse(token, userVO);
    }

    /**
     * 从华为账号信息创建新用户
     */
    @Transactional
    private SysUser createUserFromHuaweiAccount(HuaweiAccountLoginRequest request) {
        // 生成唯一用户名（基于OpenID）
        String username = "huawei_" + request.getOpenId().substring(0, Math.min(12, request.getOpenId().length()));
        
        // 确保用户名唯一
        int suffix = 1;
        String finalUsername = username;
        while (getUserByUsername(finalUsername) != null) {
            finalUsername = username + "_" + suffix;
            suffix++;
        }
        
        // 创建用户
        SysUser user = new SysUser();
        user.setUsername(finalUsername);
        user.setPassword(passwordEncoder.encode("HUAWEI_ACCOUNT_" + System.currentTimeMillis())); // 随机密码
        user.setNickname(request.getDisplayName());
        user.setEmail(request.getEmail());
        user.setAvatar(request.getAvatarUrl());
        user.setHuaweiOpenId(request.getOpenId());
        user.setHuaweiUnionId(request.getUnionId());
        user.setStatus(1); // 默认启用
        user.setRole("USER"); // 默认角色为普通用户
        user.setCreateTime(LocalDateTime.now());
        
        userMapper.insert(user);
        
        // 创建用户统计信息
        SysUserStats stats = new SysUserStats();
        stats.setUserId(user.getId());
        stats.setLoginCount(0);
        userStatsMapper.insert(stats);
        
        log.info("✅ 华为账号用户创建成功: username={}, OpenID={}", finalUsername, request.getOpenId());
        return user;
    }

    @Override
    public UserVO getCurrentUser() {
        log.debug("获取当前登录用户信息");
        
        try {
            // 使用SaToken获取当前登录的用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.debug("✅ 从SaToken获取用户ID: {}", userId);
            
            // 查询用户信息
            SysUser user = userMapper.selectById(userId);
            if (user == null) {
                log.error("❌ 用户数据不一致: userId = {} 但数据库中不存在该用户", userId);
                // 清除无效的登录状态
                StpUtil.logout();
                throw new RuntimeException("用户数据异常，请重新登录");
            }

            // 检查用户状态
            if (user.getStatus() == 0) {
                log.warn("⚠️ 用户已被禁用: {}", user.getUsername());
                // 清除被禁用用户的登录状态
                StpUtil.logout();
                throw new RuntimeException("账户已被禁用");
            }

            log.debug("✅ 获取用户信息成功: {}", user.getUsername());
            return convertToVO(user);
        } catch (Exception e) {
            log.warn("❌ 获取当前用户失败: {}", e.getMessage());
            throw new RuntimeException("用户未登录");
        }
    }

    @Override
    public void logout() {
        log.info("用户登出");
        try {
            // 获取当前用户ID用于日志
            Long userId = StpUtil.getLoginIdAsLong();
            
            // 使用SaToken登出（自动清除Redis中的token和Session）
            StpUtil.logout();
            
            log.info("✅ 用户登出成功，用户ID: {}, Token已从Redis清除", userId);
        } catch (Exception e) {
            log.warn("⚠️ 登出失败或用户未登录: {}", e.getMessage());
        }
    }

    @Override
    public SysUser getUserByUsername(String username) {
        LambdaQueryWrapper<SysUser> query = new LambdaQueryWrapper<>();
        query.eq(SysUser::getUsername, username);
        return userMapper.selectOne(query);
    }

    /**
     * 更新用户登录统计信息
     * @param userId 用户ID
     */
    @Transactional
    private void updateUserLoginStats(Long userId) {
        LambdaQueryWrapper<SysUserStats> query = new LambdaQueryWrapper<>();
        query.eq(SysUserStats::getUserId, userId);
        SysUserStats stats = userStatsMapper.selectOne(query);
        
        if (stats == null) {
            // 如果不存在统计记录，创建新的
            stats = new SysUserStats();
            stats.setUserId(userId);
            stats.setLoginCount(1);
            stats.setLastLoginTime(LocalDateTime.now());
            userStatsMapper.insert(stats);
            log.info("✅ 创建用户统计记录: userId={}, loginCount=1", userId);
        } else {
            // 更新登录次数和最后登录时间
            stats.setLoginCount(stats.getLoginCount() + 1);
            stats.setLastLoginTime(LocalDateTime.now());
            userStatsMapper.updateById(stats);
            log.info("✅ 更新用户登录统计: userId={}, loginCount={}", userId, stats.getLoginCount());
        }
    }

    @Override
    public UserVO convertToVO(SysUser user) {
        if (user == null) {
            return null;
        }

        UserVO userVO = new UserVO();
        BeanUtils.copyProperties(user, userVO);

        // 查询用户统计信息
        LambdaQueryWrapper<SysUserStats> statsQuery = new LambdaQueryWrapper<>();
        statsQuery.eq(SysUserStats::getUserId, user.getId());
        SysUserStats stats = userStatsMapper.selectOne(statsQuery);

        if (stats != null) {
            UserVO.UserStatsVO statsVO = new UserVO.UserStatsVO();
            statsVO.setLoginCount(stats.getLoginCount());
            statsVO.setLastLoginTime(stats.getLastLoginTime());
            userVO.setStats(statsVO);
        }

        return userVO;
    }

    @Override
    @Transactional
    public UserVO updateProfile(UpdateProfileRequest request) {
        // 使用SaToken获取当前用户ID
        Long userId;
        try {
            userId = StpUtil.getLoginIdAsLong();
        } catch (Exception e) {
            throw new RuntimeException("用户未登录");
        }

        SysUser user = userMapper.selectById(userId);
        if (user == null) {
            throw new RuntimeException("用户不存在");
        }

        if (request.getNickname() != null) user.setNickname(request.getNickname());
        if (request.getPhone() != null) user.setPhone(request.getPhone());
        if (request.getEmail() != null) user.setEmail(request.getEmail());
        if (request.getAddress() != null) user.setAddress(request.getAddress());
        if (request.getAvatar() != null) user.setAvatar(request.getAvatar());

        userMapper.updateById(user);
        
        // 更新Redis中的用户信息
        if (user.getAddress() != null) {
            StpUtil.getSession().set("address", user.getAddress());
        }

        return convertToVO(user);
    }

    @Override
    @Transactional
    public void changePassword(ChangePasswordRequest request) {
        // 使用SaToken获取当前用户ID
        Long userId;
        try {
            userId = StpUtil.getLoginIdAsLong();
        } catch (Exception e) {
            throw new RuntimeException("用户未登录");
        }

        SysUser user = userMapper.selectById(userId);
        if (user == null) {
            throw new RuntimeException("用户不存在");
        }

        if (!passwordEncoder.matches(request.getOldPassword(), user.getPassword())) {
            throw new RuntimeException("原密码错误");
        }

        user.setPassword(passwordEncoder.encode(request.getNewPassword()));
        userMapper.updateById(user);
        
        log.info("✅ 用户密码修改成功: {}", user.getUsername());
    }

    // ============ 管理员功能实现 ============

    @Override
    public Page<UserVO> getUserListPage(int page, int size, String keyword) {
        log.info("分页查询用户列表 - 页码: {}, 大小: {}, 关键词: {}", page, size, keyword);
        
        Page<SysUser> userPage = new Page<>(page, size);
        LambdaQueryWrapper<SysUser> query = new LambdaQueryWrapper<>();
        
        // 关键词搜索
        if (keyword != null && !keyword.trim().isEmpty()) {
            query.and(wrapper -> wrapper
                .like(SysUser::getUsername, keyword)
                .or()
                .like(SysUser::getPhone, keyword)
                .or()
                .like(SysUser::getNickname, keyword)
            );
        }
        
        // 按创建时间倒序
        query.orderByDesc(SysUser::getCreateTime);
        
        Page<SysUser> resultPage = userMapper.selectPage(userPage, query);
        
        // 修正total（如果MyBatis-Plus的count查询返回0但实际有数据）
        long actualTotal = resultPage.getTotal();
        if (actualTotal == 0 && !resultPage.getRecords().isEmpty()) {
            log.warn("⚠️ count查询返回0，但实际查到了{}条记录！手动修正total值", resultPage.getRecords().size());
            Long manualCount = userMapper.selectCount(query);
            actualTotal = manualCount != null ? manualCount : resultPage.getRecords().size();
        }
        
        // 转换为VO
        Page<UserVO> voPage = new Page<>(resultPage.getCurrent(), resultPage.getSize(), actualTotal);
        voPage.setRecords(resultPage.getRecords().stream()
            .map(this::convertToVO)
            .toList());
        
        log.info("✅ 查询到 {} 条用户记录", actualTotal);
        return voPage;
    }

    @Override
    @Transactional
    public void updateUserStatus(Long userId, Integer status) {
        log.info("更新用户状态 - 用户ID: {}, 状态: {}", userId, status);
        
        SysUser user = userMapper.selectById(userId);
        if (user == null) {
            throw new RuntimeException("用户不存在");
        }
        
        user.setStatus(status);
        userMapper.updateById(user);
        
        // 如果是禁用用户，强制其下线
        if (status == 0) {
            try {
                StpUtil.kickout(userId);
                log.info("✅ 已强制用户下线: {}", userId);
            } catch (Exception e) {
                log.debug("用户可能未登录，无需下线");
            }
        }
        
        log.info("✅ 用户状态更新成功");
    }

    @Override
    @Transactional
    public void deleteUser(Long userId) {
        log.info("删除用户 - 用户ID: {}", userId);
        
        SysUser user = userMapper.selectById(userId);
        if (user == null) {
            throw new RuntimeException("用户不存在");
        }
        
        // 删除用户统计信息
        LambdaQueryWrapper<SysUserStats> statsQuery = new LambdaQueryWrapper<>();
        statsQuery.eq(SysUserStats::getUserId, userId);
        userStatsMapper.delete(statsQuery);
        
        // 删除用户
        userMapper.deleteById(userId);
        
        // 强制下线
        try {
            StpUtil.kickout(userId);
        } catch (Exception e) {
            log.debug("用户可能未登录");
        }
        
        log.info("✅ 用户删除成功");
    }

    @Override
    public Map<String, Object> getUserStats() {
        log.info("获取用户统计数据");
        
        Map<String, Object> stats = new HashMap<>();
        
        // 总用户数
        Long totalUsers = userMapper.selectCount(null);
        stats.put("totalUsers", totalUsers);
        
        // 活跃用户数（状态为1的用户）
        LambdaQueryWrapper<SysUser> activeQuery = new LambdaQueryWrapper<>();
        activeQuery.eq(SysUser::getStatus, 1);
        Long activeUsers = userMapper.selectCount(activeQuery);
        stats.put("activeUsers", activeUsers);
        
        // 今日新增用户
        LambdaQueryWrapper<SysUser> todayQuery = new LambdaQueryWrapper<>();
        LocalDateTime todayStart = LocalDateTime.now().withHour(0).withMinute(0).withSecond(0);
        todayQuery.ge(SysUser::getCreateTime, todayStart);
        Long newUsersToday = userMapper.selectCount(todayQuery);
        stats.put("newUsersToday", newUsersToday);
        
        // 本周新增用户
        LocalDateTime weekStart = LocalDateTime.now().minusDays(7).withHour(0).withMinute(0).withSecond(0);
        LambdaQueryWrapper<SysUser> weekQuery = new LambdaQueryWrapper<>();
        weekQuery.ge(SysUser::getCreateTime, weekStart);
        Long newUsersThisWeek = userMapper.selectCount(weekQuery);
        stats.put("newUsersThisWeek", newUsersThisWeek);
        
        // 计算增长率（与上周比较）
        LocalDateTime lastWeekStart = LocalDateTime.now().minusDays(14).withHour(0).withMinute(0).withSecond(0);
        LocalDateTime lastWeekEnd = LocalDateTime.now().minusDays(7).withHour(0).withMinute(0).withSecond(0);
        LambdaQueryWrapper<SysUser> lastWeekQuery = new LambdaQueryWrapper<>();
        lastWeekQuery.ge(SysUser::getCreateTime, lastWeekStart)
                     .lt(SysUser::getCreateTime, lastWeekEnd);
        Long newUsersLastWeek = userMapper.selectCount(lastWeekQuery);
        
        double growthRate = 0.0;
        if (newUsersLastWeek > 0) {
            growthRate = ((newUsersThisWeek - newUsersLastWeek) * 100.0) / newUsersLastWeek;
        }
        stats.put("growthRate", Math.round(growthRate * 100.0) / 100.0);
        
        log.info("✅ 用户统计数据: {}", stats);
        return stats;
    }

    @Override
    public Map<String, Object> getUserGrowthTrend(int days) {
        log.info("获取用户增长趋势 - 天数: {}", days);
        
        Map<String, Object> trend = new HashMap<>();
        List<String> dates = new ArrayList<>();
        List<Long> counts = new ArrayList<>();
        
        LocalDateTime now = LocalDateTime.now();
        
        for (int i = days - 1; i >= 0; i--) {
            LocalDateTime dayStart = now.minusDays(i).withHour(0).withMinute(0).withSecond(0);
            LocalDateTime dayEnd = dayStart.plusDays(1);
            
            LambdaQueryWrapper<SysUser> dayQuery = new LambdaQueryWrapper<>();
            dayQuery.ge(SysUser::getCreateTime, dayStart)
                    .lt(SysUser::getCreateTime, dayEnd);
            
            Long count = userMapper.selectCount(dayQuery);
            
            // 格式化日期
            String dateStr = dayStart.format(java.time.format.DateTimeFormatter.ofPattern("MM-dd"));
            dates.add(dateStr);
            counts.add(count);
        }
        
        trend.put("dates", dates);
        trend.put("counts", counts);
        
        log.info("✅ 用户增长趋势获取成功");
        return trend;
    }
}
