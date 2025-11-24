package org.example.ai.config;

import javax.sql.DataSource;

import org.springframework.ai.embedding.EmbeddingModel;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.ai.vectorstore.pgvector.PgVectorStore;
import static org.springframework.ai.vectorstore.pgvector.PgVectorStore.PgDistanceType.COSINE_DISTANCE;
import static org.springframework.ai.vectorstore.pgvector.PgVectorStore.PgIndexType.HNSW;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.JdbcTemplate;

import lombok.extern.slf4j.Slf4j;

/**
 * 向量存储配置类
 * 配置PGVector作为向量数据库（使用PostgreSQL）
 */
@Configuration
@Slf4j
public class VectorStoreConfig {

    @Value("${spring.ai.vectorstore.pgvector.table-name:ai_knowledge_vectors}")
    private String tableName;

    @Value("${spring.ai.vectorstore.pgvector.dimensions:1024}")
    private int dimensions;
    
    @Value("${spring.ai.vectorstore.pgvector.initialize-schema:true}")
    private boolean initializeSchema;
    
    @Value("${spring.ai.vectorstore.pgvector.distance-type:COSINE_DISTANCE}")
    private String distanceType;

    /**
     * 配置向量存储 - 使用PostgreSQL的PgVectorStore
     * 
     * @param embeddingModel 嵌入模型
     * @param dataSource PostgreSQL数据源
     * @return PgVectorStore实例
     */
    @Bean
    public VectorStore vectorStore(
            EmbeddingModel embeddingModel,
            @Qualifier("postgresDataSource") DataSource dataSource) {
        
        log.info("======================================");
        log.info("🔍 开始配置PgVector向量存储");
        log.info("======================================");
        
        // 检查EmbeddingModel类型
        log.info("📊 EmbeddingModel详细信息：");
        log.info("  - 实际类名: {}", embeddingModel.getClass().getName());
        log.info("  - 简单类名: {}", embeddingModel.getClass().getSimpleName());
        log.info("  - 向量维度: {}", embeddingModel.dimensions());
        
        String className = embeddingModel.getClass().getName();
        if (className.contains("DashScope") || className.contains("dashscope")) {
            log.info("✅ 使用的是阿里云DashScope Embedding模型");
        } else if (className.contains("Mock")) {
            log.error("❌ 使用的是Mock模型 - 这会导致检索失败！");
        } else {
            log.warn("⚠️ 使用的是未知类型的模型: {}", className);
        }
        
        // 检查PostgreSQL数据源
        log.info("📊 PostgreSQL数据源信息：");
        log.info("  - DataSource类型: {}", dataSource.getClass().getName());
        
        // PgVector配置
        log.info("📊 PgVector配置：");
        log.info("  - 表名: {}", tableName);
        log.info("  - 向量维度: {}", dimensions);
        log.info("  - 初始化Schema: {}", initializeSchema);
        log.info("  - 距离算法: {}", distanceType);
        log.info("======================================");
        
        try {
            // 创建JdbcTemplate
            JdbcTemplate jdbcTemplate = new JdbcTemplate(dataSource);
            
            // 使用Builder模式构建PgVectorStore
            VectorStore store = PgVectorStore.builder(jdbcTemplate, embeddingModel)
                    .dimensions(dimensions)
                    .distanceType(COSINE_DISTANCE)
                    .indexType(HNSW)
                    .initializeSchema(initializeSchema)
                    .schemaName("public")
                    .vectorTableName(tableName)
                    .maxDocumentBatchSize(10000)
                    .build();
            
            log.info("✅ PgVectorStore向量存储配置成功");
            log.info("  - 使用PostgreSQL数据库存储向量");
            log.info("  - 表名: {}", tableName);
            log.info("  - 索引类型: HNSW");
            log.info("  - 距离算法: COSINE_DISTANCE");
            log.info("  - 向量将持久化到数据库，重启不丢失");
            
            return store;
            
        } catch (Exception e) {
            log.error("❌ PgVectorStore配置失败", e);
            throw new RuntimeException("PgVectorStore配置失败: " + e.getMessage(), e);
        }
    }

    /**
     * 配置嵌入模型
     * ⚠️ 注释掉此Bean，使用Spring AI Alibaba的自动配置
     * Spring Boot会自动根据application.yml中的配置创建DashScopeEmbeddingModel
     * 
     * 配置路径：spring.ai.dashscope.embedding.options.model = text-embedding-v4
     */
    // @Bean  // 已注释：让Spring AI Alibaba自动配置真正的DashScope模型
    // public EmbeddingModel embeddingModel() {
    //     // Spring AI Alibaba会自动创建DashScopeEmbeddingModel
    //     // 不需要手动创建Bean
    // }
}
