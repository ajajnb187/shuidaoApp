package org.example.ai.service;

import java.util.Map;

import org.example.ai.dto.ChangePasswordRequest;
import org.example.ai.dto.HuaweiAccountLoginRequest;
import org.example.ai.dto.LoginRequest;
import org.example.ai.dto.LoginResponse;
import org.example.ai.dto.RegisterRequest;
import org.example.ai.dto.UpdateProfileRequest;
import org.example.ai.dto.UserVO;
import org.example.ai.entity.SysUser;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

/**
 * 用户服务接口
 */
public interface UserService {

    /**
     * 用户登录
     * @param request 登录请求
     * @return 登录响应
     */
    LoginResponse login(LoginRequest request);

    /**
     * 华为账号登录
     * @param request 华为账号登录请求
     * @return 登录响应
     */
    LoginResponse huaweiAccountLogin(HuaweiAccountLoginRequest request);

    /**
     * 用户注册
     * @param request 注册请求
     * @return 用户信息
     */
    UserVO register(RegisterRequest request);

    /**
     * 获取当前用户信息
     * @return 用户信息
     */
    UserVO getCurrentUser();

    /**
     * 用户登出
     */
    void logout();

    /**
     * 根据用户名查询用户
     * @param username 用户名
     * @return 用户实体
     */
    SysUser getUserByUsername(String username);

    /**
     * 转换用户实体为VO
     * @param user 用户实体
     * @return 用户VO
     */
    UserVO convertToVO(SysUser user);

    /**
     * 更新当前用户资料
     */
    UserVO updateProfile(UpdateProfileRequest request);

    /**
     * 修改当前用户密码
     */
    void changePassword(ChangePasswordRequest request);

    // ============ 管理员功能 ============

    /**
     * 分页查询用户列表（管理员）
     * @param page 页码
     * @param size 每页大小
     * @param keyword 关键词（用户名/手机号）
     * @return 用户分页数据
     */
    Page<UserVO> getUserListPage(int page, int size, String keyword);

    /**
     * 更新用户状态（管理员）
     * @param userId 用户ID
     * @param status 状态
     */
    void updateUserStatus(Long userId, Integer status);

    /**
     * 删除用户（管理员）
     * @param userId 用户ID
     */
    void deleteUser(Long userId);

    /**
     * 获取用户统计数据（管理员）
     * @return 统计数据
     */
    Map<String, Object> getUserStats();

    /**
     * 获取用户增长趋势（管理员）
     * @param days 天数
     * @return 趋势数据
     */
    Map<String, Object> getUserGrowthTrend(int days);
}















