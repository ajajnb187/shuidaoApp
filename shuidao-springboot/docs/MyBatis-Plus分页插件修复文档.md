# MyBatis-Plus 分页插件修复文档

## 📋 问题描述

在多数据源环境下，MyBatis-Plus 的分页功能失效，分页查询无法正确返回 `total` 和 `pages` 等分页信息。

### 问题现象
- 分页查询返回的数据没有总记录数（total = 0）
- 分页参数（pages、size等）无法生效
- SQL查询没有自动添加 `LIMIT` 和 `OFFSET` 语句

---

## 🔍 问题根本原因

### 核心原因
在多数据源配置下，手动创建了 `SqlSessionFactory`，但**没有将 MyBatis-Plus 的分页拦截器注册到 SqlSessionFactory 中**。

### 技术细节

1. **单数据源场景**：Spring Boot 自动配置会自动注册 `MybatisPlusInterceptor`
2. **多数据源场景**：需要手动创建 `SqlSessionFactory`，必须显式调用 `setPlugins()` 方法注册插件

虽然在 `MyBatisPlusConfig.java` 中定义了分页插件 Bean：
```java
@Bean
public MybatisPlusInterceptor mybatisPlusInterceptor() {
    MybatisPlusInterceptor interceptor = new MybatisPlusInterceptor();
    interceptor.addInnerInterceptor(new PaginationInnerInterceptor(DbType.MYSQL));
    return interceptor;
}
```

但在 `MysqlDataSourceConfig.java` 中创建 `SqlSessionFactory` 时，没有将这个插件设置进去。

---

## ✅ 解决方案

### 修改文件：`MysqlDataSourceConfig.java`

#### 1. 添加必要的导入
```java
import org.apache.ibatis.plugin.Interceptor;
import com.baomidou.mybatisplus.extension.plugins.MybatisPlusInterceptor;
```

#### 2. 修改 `mysqlSqlSessionFactory` 方法

**修改前：**
```java
@Primary
@Bean(name = "mysqlSqlSessionFactory")
public SqlSessionFactory mysqlSqlSessionFactory(
        @Qualifier("mysqlDataSource") DataSource dataSource) throws Exception {
    log.info("✅ 初始化MySQL SqlSessionFactory");
    
    MybatisSqlSessionFactoryBean sessionFactory = new MybatisSqlSessionFactoryBean();
    sessionFactory.setDataSource(dataSource);
    
    // 设置MyBatis-Plus配置
    MybatisConfiguration configuration = new MybatisConfiguration();
    configuration.setMapUnderscoreToCamelCase(true);
    sessionFactory.setConfiguration(configuration);
    
    return sessionFactory.getObject();
}
```

**修改后：**
```java
@Primary
@Bean(name = "mysqlSqlSessionFactory")
public SqlSessionFactory mysqlSqlSessionFactory(
        @Qualifier("mysqlDataSource") DataSource dataSource,
        MybatisPlusInterceptor mybatisPlusInterceptor) throws Exception {  // ⭐ 注入插件
    log.info("✅ 初始化MySQL SqlSessionFactory");
    
    MybatisSqlSessionFactoryBean sessionFactory = new MybatisSqlSessionFactoryBean();
    sessionFactory.setDataSource(dataSource);
    
    // 设置MyBatis-Plus配置
    MybatisConfiguration configuration = new MybatisConfiguration();
    configuration.setMapUnderscoreToCamelCase(true);
    sessionFactory.setConfiguration(configuration);
    
    // ⭐ 关键：设置MyBatis-Plus插件（包括分页插件）
    sessionFactory.setPlugins(new Interceptor[]{mybatisPlusInterceptor});
    
    return sessionFactory.getObject();
}
```

### 关键改动说明

| 改动点 | 说明 |
|--------|------|
| **参数注入** | 在方法参数中注入 `MybatisPlusInterceptor` |
| **插件注册** | 调用 `sessionFactory.setPlugins()` 注册插件 |
| **插件类型** | 使用 `Interceptor[]` 数组传递插件 |

---

## 🏗️ 项目多数据源配置架构

### 数据源设计

项目采用**双数据源架构**：

```
┌─────────────────────────────────────────────────────────┐
│                    Spring Boot 应用                      │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  ┌──────────────────────┐    ┌──────────────────────┐  │
│  │   MySQL 数据源        │    │  PostgreSQL 数据源    │  │
│  │   (@Primary)         │    │                      │  │
│  ├──────────────────────┤    ├──────────────────────┤  │
│  │ • 用户数据           │    │ • AI会话存储         │  │
│  │ • 社区数据           │    │ • 向量数据库         │  │
│  │ • 农场数据           │    │ • (pgvector)         │  │
│  │ • 检测记录           │    │                      │  │
│  ├──────────────────────┤    ├──────────────────────┤  │
│  │ MyBatis-Plus        │    │ 原生 MyBatis         │  │
│  │ + 分页插件           │    │ (无分页插件)         │  │
│  │ + 自动填充           │    │                      │  │
│  └──────────────────────┘    └──────────────────────┘  │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

### 1. MySQL 数据源（主数据源）

**配置文件：** `MysqlDataSourceConfig.java`

**特性：**
- 标记为 `@Primary`（主数据源）
- 使用 **MyBatis-Plus**（功能增强）
- 支持分页插件
- 支持自动填充（createTime、updateTime）
- Mapper 包：`org.example.ai.mapper`（排除 postgres 子包）

**关键配置：**
```java
@Configuration
@MapperScan(
    basePackages = "org.example.ai.mapper",
    sqlSessionFactoryRef = "mysqlSqlSessionFactory",
    excludeFilters = @ComponentScan.Filter(
        type = FilterType.REGEX,
        pattern = "org.example.ai.mapper.postgres.*"
    )
)
```

### 2. PostgreSQL 数据源

**配置文件：** `PostgresDataSourceConfig.java`

**特性：**
- 专用于 AI 会话存储和向量数据库
- 使用**原生 MyBatis**（非 MyBatis-Plus）
- 不需要分页插件
- Mapper 包：`org.example.ai.mapper.postgres`

**关键配置：**
```java
@Configuration
@MapperScan(
    basePackages = "org.example.ai.mapper.postgres",
    sqlSessionFactoryRef = "postgresSqlSessionFactory"
)
```

### 3. MyBatis-Plus 全局配置

**配置文件：** `MyBatisPlusConfig.java`

**功能：**
- 配置分页插件（仅用于 MySQL）
- 配置自动填充处理器

**分页插件配置：**
```java
@Bean
public MybatisPlusInterceptor mybatisPlusInterceptor() {
    MybatisPlusInterceptor interceptor = new MybatisPlusInterceptor();
    
    // 配置MySQL分页插件
    PaginationInnerInterceptor paginationInterceptor = 
        new PaginationInnerInterceptor(DbType.MYSQL);
    
    // 设置分页参数
    paginationInterceptor.setOverflow(false);        // 超过最大页不回到首页
    paginationInterceptor.setMaxLimit(500L);         // 单页最大条数限制
    paginationInterceptor.setOptimizeJoin(false);    // 禁用COUNT优化
    
    interceptor.addInnerInterceptor(paginationInterceptor);
    return interceptor;
}
```

---

## 📝 配置文件说明

### application.yml 数据源配置

```yaml
spring:
  datasource:
    # MySQL主数据源配置
    mysql:
      driver-class-name: com.mysql.cj.jdbc.Driver
      url: jdbc:mysql://localhost:3306/aidemo1?useSSL=false&serverTimezone=UTC
      username: root
      password: 123456
      type: com.alibaba.druid.pool.DruidDataSource
      initial-size: 5
      min-idle: 5
      max-active: 20
    
    # PostgreSQL数据源配置
    postgres:
      driver-class-name: org.postgresql.Driver
      url: jdbc:postgresql://localhost:15432/pg
      username: postgres
      password: 123456
      type: com.alibaba.druid.pool.DruidDataSource

# MyBatis-Plus 配置
mybatis-plus:
  mapper-locations: classpath:mapper/**/*.xml
  type-aliases-package: org.example.ai.entity
  configuration:
    map-underscore-to-camel-case: true
    log-impl: org.apache.ibatis.logging.stdout.StdOutImpl
```

---

## 🔧 项目自动配置管理

### 启动类：`AiDemo1Application.java`

```java
@SpringBootApplication
@EnableConfigurationProperties
@MapperScan("org.example.ai.mapper")  // 全局扫描
@EnableAsync
@EnableScheduling
public class AiDemo1Application {
    public static void main(String[] args) {
        SpringApplication.run(AiDemo1Application.class, args);
    }
}
```

### 自动配置状态

**未禁用任何自动配置**

项目使用 Spring Boot 的默认自动配置策略：
- ✅ 数据源自动配置（被手动配置覆盖）
- ✅ MyBatis-Plus 自动配置（被手动配置增强）
- ✅ Druid 监控自动配置

**为什么不需要禁用？**
- Spring Boot 的 `@ConditionalOnMissingBean` 机制会自动检测手动配置的 Bean
- 当存在自定义的 `DataSource` 和 `SqlSessionFactory` 时，自动配置会自动退让

---

## 📦 Maven 依赖

```xml
<!-- MyBatis-Plus -->
<dependency>
    <groupId>com.baomidou</groupId>
    <artifactId>mybatis-plus-spring-boot3-starter</artifactId>
    <version>3.5.9</version>
</dependency>

<!-- MyBatis Plus JSQLParser (分页插件必需) -->
<dependency>
    <groupId>com.baomidou</groupId>
    <artifactId>mybatis-plus-jsqlparser</artifactId>
    <version>3.5.9</version>
</dependency>

<!-- MySQL驱动 -->
<dependency>
    <groupId>com.mysql</groupId>
    <artifactId>mysql-connector-j</artifactId>
    <scope>runtime</scope>
</dependency>

<!-- PostgreSQL驱动 -->
<dependency>
    <groupId>org.postgresql</groupId>
    <artifactId>postgresql</artifactId>
    <scope>runtime</scope>
</dependency>

<!-- Druid连接池 -->
<dependency>
    <groupId>com.alibaba</groupId>
    <artifactId>druid-spring-boot-3-starter</artifactId>
    <version>1.2.23</version>
</dependency>
```

---

## ⚠️ 常见问题和注意事项

### 1. 为什么 PostgreSQL 不使用 MyBatis-Plus？

**原因：**
- PostgreSQL 主要用于向量数据库（pgvector）和 AI 会话存储
- 这些场景不需要复杂的 CRUD 操作和分页
- 使用原生 MyBatis 更轻量，避免不必要的依赖

### 2. 如何确认分页插件生效？

**验证方法：**

1. **查看日志**
   - 启动时应看到：`✅ 初始化MySQL SqlSessionFactory`
   - SQL 日志中应出现 `LIMIT` 子句

2. **测试代码**
```java
@Test
public void testPagination() {
    Page<User> page = new Page<>(1, 10);
    Page<User> result = userMapper.selectPage(page, null);
    
    System.out.println("总记录数: " + result.getTotal());
    System.out.println("总页数: " + result.getPages());
    System.out.println("当前页: " + result.getCurrent());
}
```

3. **SQL 输出示例**
```sql
SELECT ... FROM user LIMIT 10 OFFSET 0
SELECT COUNT(*) FROM user
```

### 3. 多数据源环境下的事务管理

**注意事项：**
- MySQL 和 PostgreSQL 各自有独立的事务管理器
- 使用 `@Transactional` 时需指定 `transactionManager`

**示例：**
```java
// MySQL事务
@Transactional(transactionManager = "mysqlTransactionManager")
public void saveMysqlData() { }

// PostgreSQL事务
@Transactional(transactionManager = "postgresTransactionManager")
public void savePostgresData() { }
```

### 4. Mapper 扫描路径冲突

**解决方案：**
- MySQL Mapper 使用排除过滤器：排除 `org.example.ai.mapper.postgres.*`
- PostgreSQL Mapper 使用独立包：`org.example.ai.mapper.postgres`

---

## ✅ 验证清单

修复完成后，请验证以下项目：

- [ ] 项目能正常启动，无错误日志
- [ ] 分页查询返回正确的 `total` 和 `pages`
- [ ] SQL 日志中包含 `LIMIT` 和 `OFFSET`
- [ ] MySQL 的分页功能正常
- [ ] PostgreSQL 的查询功能正常
- [ ] 两个数据源不互相干扰

---

## 📚 参考文档

- [MyBatis-Plus 官方文档 - 分页插件](https://mybatis.plus/guide/interceptor-pagination.html)
- [MyBatis-Plus 多数据源配置](https://mybatis.plus/guide/dynamic-datasource.html)
- [Spring Boot 多数据源配置最佳实践](https://spring.io/guides/gs/accessing-data-mysql/)

---

## 📅 文档信息

- **创建日期：** 2025-11-25
- **最后更新：** 2025-11-25
- **版本：** 1.0
- **作者：** Cascade AI Assistant
- **项目：** 水稻病虫害检测系统 (shuidao-springboot)
