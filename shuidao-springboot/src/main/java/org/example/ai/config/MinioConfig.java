package org.example.ai.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import io.minio.MinioClient;
import lombok.Data;

/**
 * MinIO配置类
 * 用于配置MinIO客户端连接
 */
@Configuration
@ConfigurationProperties(prefix = "spring.minio")
@Data
public class MinioConfig {

    /**
     * MinIO服务地址（内部访问，容器间通信）
     */
    private String endpoint;

    /**
     * MinIO外部访问地址（给客户端生成预签名URL）
     */
    private String externalEndpoint;

    /**
     * 访问密钥
     */
    private String accessKey;

    /**
     * 密钥
     */
    private String secretKey;

    /**
     * 存储桶名称
     */
    private String bucketName;

    /**
     * 创建MinIO客户端Bean
     */
    @Bean
    public MinioClient minioClient() {
        return MinioClient.builder()
                .endpoint(endpoint)
                .credentials(accessKey, secretKey)
                .build();
    }
}
