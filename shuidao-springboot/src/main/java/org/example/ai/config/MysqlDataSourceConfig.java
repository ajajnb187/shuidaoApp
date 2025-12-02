package org.example.ai.config;

import javax.sql.DataSource;

import org.apache.ibatis.plugin.Interceptor;
import org.apache.ibatis.session.SqlSessionFactory;
import org.mybatis.spring.SqlSessionTemplate;
import org.mybatis.spring.annotation.MapperScan;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;

import com.alibaba.druid.pool.DruidDataSource;
import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.extension.plugins.MybatisPlusInterceptor;
import com.baomidou.mybatisplus.extension.spring.MybatisSqlSessionFactoryBean;

import lombok.extern.slf4j.Slf4j;

/**
 * MySQL数据源配置
 * 用于现有的所有业务数据：用户、社区、农场、检测记录等
 * 设置为主数据源（@Primary）
 */
@Slf4j
@Configuration
@MapperScan(
    basePackages = "org.example.ai.mapper",
    sqlSessionFactoryRef = "mysqlSqlSessionFactory",
    excludeFilters = @org.springframework.context.annotation.ComponentScan.Filter(
        type = org.springframework.context.annotation.FilterType.REGEX,
        pattern = "org.example.ai.mapper.postgres.*"
    )
)
public class MysqlDataSourceConfig {

    /**
     * MySQL数据源配置
     * @Primary 标记为主数据源
     */
    @Primary
    @Bean(name = "mysqlDataSource")
    @ConfigurationProperties(prefix = "spring.datasource.mysql")
    public DataSource mysqlDataSource() {
        log.info("✅ 初始化MySQL数据源");
        return new DruidDataSource();
    }

    /**
     * MySQL SqlSessionFactory
     * 使用MybatisSqlSessionFactoryBean以支持MyBatis-Plus
     */
    @Primary
    @Bean(name = "mysqlSqlSessionFactory")
    public SqlSessionFactory mysqlSqlSessionFactory(
            @Qualifier("mysqlDataSource") DataSource dataSource,
            MybatisPlusInterceptor mybatisPlusInterceptor) throws Exception {
        log.info("✅ 初始化MySQL SqlSessionFactory");
        
        MybatisSqlSessionFactoryBean sessionFactory = new MybatisSqlSessionFactoryBean();
        sessionFactory.setDataSource(dataSource);
        
        // 设置MyBatis-Plus配置
        MybatisConfiguration configuration = new MybatisConfiguration();
        configuration.setMapUnderscoreToCamelCase(true);  // 下划线转驼峰
        sessionFactory.setConfiguration(configuration);
        
        // ⭐ 关键：设置MyBatis-Plus插件（包括分页插件）
        sessionFactory.setPlugins(new Interceptor[]{mybatisPlusInterceptor});
        
        return sessionFactory.getObject();
    }

    /**
     * MySQL SqlSessionTemplate
     */
    @Primary
    @Bean(name = "mysqlSqlSessionTemplate")
    public SqlSessionTemplate mysqlSqlSessionTemplate(
            @Qualifier("mysqlSqlSessionFactory") SqlSessionFactory sqlSessionFactory) {
        log.info("✅ 初始化MySQL SqlSessionTemplate");
        return new SqlSessionTemplate(sqlSessionFactory);
    }

    /**
     * MySQL事务管理器
     */
    @Primary
    @Bean(name = "mysqlTransactionManager")
    public DataSourceTransactionManager mysqlTransactionManager(
            @Qualifier("mysqlDataSource") DataSource dataSource) {
        log.info("✅ 初始化MySQL事务管理器");
        return new DataSourceTransactionManager(dataSource);
    }
}
