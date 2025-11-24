package org.example.ai.config;

import javax.sql.DataSource;

import org.apache.ibatis.session.SqlSessionFactory;
import org.mybatis.spring.SqlSessionFactoryBean;
import org.mybatis.spring.SqlSessionTemplate;
import org.mybatis.spring.annotation.MapperScan;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;

import com.alibaba.druid.pool.DruidDataSource;

import lombok.extern.slf4j.Slf4j;

/**
 * PostgreSQL数据源配置
 * 用于AI会话存储和向量数据库（pgvector）
 * 
 * 注意：此配置不使用MyBatis-Plus，使用原生MyBatis
 */
@Slf4j
@Configuration
@MapperScan(
    basePackages = "org.example.ai.mapper.postgres",
    sqlSessionFactoryRef = "postgresSqlSessionFactory"
)
public class PostgresDataSourceConfig {

    /**
     * PostgreSQL数据源配置
     */
    @Bean(name = "postgresDataSource")
    @ConfigurationProperties(prefix = "spring.datasource.postgres")
    public DataSource postgresDataSource() {
        log.info("✅ 初始化PostgreSQL数据源");
        return new DruidDataSource();
    }

    /**
     * PostgreSQL SqlSessionFactory
     * 使用原生SqlSessionFactoryBean（不使用MyBatis-Plus）
     */
    @Bean(name = "postgresSqlSessionFactory")
    public SqlSessionFactory postgresSqlSessionFactory(
            @Qualifier("postgresDataSource") DataSource dataSource) throws Exception {
        log.info("✅ 初始化PostgreSQL SqlSessionFactory");
        
        SqlSessionFactoryBean sessionFactory = new SqlSessionFactoryBean();
        sessionFactory.setDataSource(dataSource);
        
        // 设置MyBatis配置
        org.apache.ibatis.session.Configuration configuration = new org.apache.ibatis.session.Configuration();
        configuration.setMapUnderscoreToCamelCase(true);  // 下划线转驼峰
        sessionFactory.setConfiguration(configuration);
        
        return sessionFactory.getObject();
    }

    /**
     * PostgreSQL SqlSessionTemplate
     */
    @Bean(name = "postgresSqlSessionTemplate")
    public SqlSessionTemplate postgresSqlSessionTemplate(
            @Qualifier("postgresSqlSessionFactory") SqlSessionFactory sqlSessionFactory) {
        log.info("✅ 初始化PostgreSQL SqlSessionTemplate");
        return new SqlSessionTemplate(sqlSessionFactory);
    }

    /**
     * PostgreSQL事务管理器
     */
    @Bean(name = "postgresTransactionManager")
    public DataSourceTransactionManager postgresTransactionManager(
            @Qualifier("postgresDataSource") DataSource dataSource) {
        log.info("✅ 初始化PostgreSQL事务管理器");
        return new DataSourceTransactionManager(dataSource);
    }

    /**
     * PostgreSQL JdbcTemplate
     * 用于执行原生SQL脚本和查询
     */
    @Bean(name = "postgresJdbcTemplate")
    public JdbcTemplate postgresJdbcTemplate(
            @Qualifier("postgresDataSource") DataSource dataSource) {
        log.info("✅ 初始化PostgreSQL JdbcTemplate");
        return new JdbcTemplate(dataSource);
    }
}
