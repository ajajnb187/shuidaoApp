package org.example.ai.config;

import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import cn.dev33.satoken.interceptor.SaInterceptor;
import cn.dev33.satoken.router.SaRouter;
import cn.dev33.satoken.stp.StpUtil;

/**
 * SaToken 配置类
 */
@Configuration
public class SaTokenConfig implements WebMvcConfigurer {

    /**
     * 注册Sa-Token拦截器，打开注解鉴权功能
     */
    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        // 注册 Sa-Token 拦截器
        registry.addInterceptor(new SaInterceptor(handle -> {
            // 指定需要登录认证的接口（排除登录、注册等公开接口）
            SaRouter.match("/**")
                // 排除不需要认证的路径
                .notMatch(
                    "/api/user/login",         // 登录
                    "/api/user/register",      // 注册
                    "/api/user/huawei-login",  // 华为账号一键登录
                    "/api/user/status",        // 登录状态检查
                    "/api/user/avatar-proxy/**", // 🔥 头像代理接口（HarmonyOS模拟器访问MinIO）
                    "/api/health",             // 健康检查
                    "/druid/**",               // Druid监控
                    "/error",                  // 错误页面
                    "/favicon.ico",            // 网站图标
                    // Knife4j API文档相关路径
                    "/doc.html",               // Knife4j UI页面
                    "/v3/api-docs/**",         // OpenAPI文档
                    "/swagger-resources/**",   // Swagger资源
                    "/webjars/**",             // 静态资源
                    "/api/detection/image/**", // 检测图片上传
                    "/api/detection/image-proxy/**", // 🔥 图片代理接口（HarmonyOS模拟器访问MinIO）
                    "/api/app/**"              // 检查更新
                )
                // 需要认证的路径检查登录状态
                .check(r -> StpUtil.checkLogin());
        })).addPathPatterns("/**");
    }
}

