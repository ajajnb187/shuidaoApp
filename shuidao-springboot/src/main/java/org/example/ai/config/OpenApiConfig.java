package org.example.ai.config;

import org.springdoc.core.customizers.GlobalOpenApiCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpHeaders;

import com.github.xiaoymin.knife4j.spring.annotations.EnableKnife4j;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Contact;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;

/**
 * OpenAPI (Knife4j) 配置类
 * 配置API文档和SaToken全局认证
 */
@Configuration
@EnableKnife4j  // 启用Knife4j增强功能
public class OpenApiConfig {

    @Bean
    public OpenAPI customOpenAPI() {
        return new OpenAPI()
                .info(new Info()
                        .title("水稻病虫害AI诊断系统 API")
                        .description("提供AI诊断、知识库管理、文档管理等功能的RESTful API")
                        .version("1.0.0")
                        .contact(new Contact()
                                .name("开发团队")
                                .email("dev@example.com")))
                // 配置全局鉴权参数 - 使用标准的Authorization header
                .components(new Components()
                        .addSecuritySchemes(HttpHeaders.AUTHORIZATION, new SecurityScheme()
                                .name(HttpHeaders.AUTHORIZATION)
                                .type(SecurityScheme.Type.APIKEY)
                                .in(SecurityScheme.In.HEADER)
                                .description("请输入SaToken令牌，格式：token值（不需要Bearer前缀），可通过 /api/user/login 接口获取")));
    }

    /**
     * 全局自定义扩展 - 为所有接口自动添加Authorization认证要求
     * 这样每个接口在Knife4j界面都会显示Authorization输入框
     */
    @Bean
    public GlobalOpenApiCustomizer authGlobalOpenApiCustomizer() {
        return openApi -> {
            // 为所有接口添加Authorization鉴权参数
            if (openApi.getPaths() != null) {
                openApi.getPaths().forEach((path, pathItem) -> {
                    pathItem.readOperations().forEach(operation -> {
                        // 为每个Operation添加Authorization要求
                        operation.addSecurityItem(new SecurityRequirement().addList(HttpHeaders.AUTHORIZATION));
                    });
                });
            }
        };
    }
}
