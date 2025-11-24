package org.example.ai.config;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.JdbcTemplate;

import lombok.extern.slf4j.Slf4j;

/**
 * 数据库初始化器
 * 自动执行PostgreSQL的会话表创建脚本
 * 
 * 已禁用：SQL文件不存在
 */
// @Component  // 已禁用
@Slf4j
public class DatabaseInitializer implements CommandLineRunner {

    private final JdbcTemplate postgresJdbcTemplate;

    public DatabaseInitializer(@Qualifier("postgresJdbcTemplate") JdbcTemplate postgresJdbcTemplate) {
        this.postgresJdbcTemplate = postgresJdbcTemplate;
    }

    @Override
    public void run(String... args) throws Exception {
        log.info("======================================");
        log.info("开始初始化PostgreSQL会话表");
        log.info("======================================");

        try {
            // 读取SQL脚本
            ClassPathResource resource = new ClassPathResource("sql/conversation_schema.sql");
            String sql = new BufferedReader(
                    new InputStreamReader(resource.getInputStream(), StandardCharsets.UTF_8))
                    .lines()
                    .collect(Collectors.joining("\n"));

            // 分割并执行SQL语句（按分号分割）
            String[] statements = sql.split(";");
            int successCount = 0;
            
            for (String statement : statements) {
                String trimmed = statement.trim();
                if (!trimmed.isEmpty() && !trimmed.startsWith("--")) {
                    try {
                        postgresJdbcTemplate.execute(trimmed);
                        successCount++;
                    } catch (Exception e) {
                        // 忽略"表已存在"等警告
                        if (!e.getMessage().contains("already exists")) {
                            log.warn("执行SQL语句时出现警告: {}", e.getMessage());
                        }
                    }
                }
            }

            log.info("✅ PostgreSQL会话表初始化完成，成功执行 {} 条SQL语句", successCount);
            log.info("======================================");

        } catch (Exception e) {
            log.error("❌ PostgreSQL会话表初始化失败", e);
            // 不抛出异常，允许应用继续启动
        }
    }
}
