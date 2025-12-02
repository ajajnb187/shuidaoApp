package org.example.ai.service;

import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import io.minio.BucketExistsArgs;
import io.minio.GetObjectArgs;
import io.minio.GetPresignedObjectUrlArgs;
import io.minio.ListObjectsArgs;
import io.minio.MakeBucketArgs;
import io.minio.MinioClient;
import io.minio.PutObjectArgs;
import io.minio.RemoveObjectArgs;
import io.minio.Result;
import io.minio.StatObjectArgs;
import io.minio.messages.Item;
import jakarta.annotation.PostConstruct;
import lombok.extern.slf4j.Slf4j;

/**
 * MinIO对象存储服务
 * 负责文件的上传、下载、删除等操作
 */
@Service
@Slf4j
public class MinioService {

    @Autowired
    private MinioClient minioClient;

    @Value("${spring.minio.bucket-name}")
    private String bucketName;
    
    @Value("${spring.minio.detection-bucket}")
    private String detectionBucket;
    
    @Value("${spring.minio.avatar-bucket}")
    private String avatarBucket;
    
    @Value("${spring.minio.endpoint}")
    private String internalEndpoint;
    
    @Value("${spring.minio.external-endpoint:}")
    private String externalEndpoint;

    /**
     * 初始化，确保存储桶存在
     */
    @PostConstruct
    public void init() {
        try {
            // 创建RAG文档bucket
            ensureBucketExists(bucketName);
            // 创建病虫害图片bucket
            ensureBucketExists(detectionBucket);
            // 创建用户头像bucket
            ensureBucketExists(avatarBucket);
        } catch (Exception e) {
            log.error("❌ 初始化MinIO存储桶失败", e);
        }
    }
    
    /**
     * 确保bucket存在，不存在则创建
     */
    private void ensureBucketExists(String bucket) throws Exception {
        boolean exists = minioClient.bucketExists(
                BucketExistsArgs.builder().bucket(bucket).build()
        );
        if (!exists) {
            minioClient.makeBucket(
                    MakeBucketArgs.builder().bucket(bucket).build()
            );
            log.info("✅ 创建MinIO存储桶：{}", bucket);
        } else {
            log.info("✅ MinIO存储桶已存在：{}", bucket);
        }
    }

    /**
     * 上传文件
     *
     * @param file         文件
     * @param originalName 原始文件名
     * @return 存储的对象名称（带UUID前缀）
     */
    public String uploadFile(MultipartFile file, String originalName) throws Exception {
        String objectName = generateObjectName(originalName);
        
        try (InputStream inputStream = file.getInputStream()) {
            minioClient.putObject(
                    PutObjectArgs.builder()
                            .bucket(bucketName)
                            .object(objectName)
                            .stream(inputStream, file.getSize(), -1)
                            .contentType(file.getContentType())
                            .build()
            );
            log.info("✅ 文件上传成功到MinIO：{}", objectName);
            return objectName;
        }
    }

    /**
     * 上传字节数组
     *
     * @param bytes        字节数组
     * @param objectName   对象名称
     * @param contentType  内容类型
     */
    public void uploadBytes(byte[] bytes, String objectName, String contentType) throws Exception {
        try (ByteArrayInputStream inputStream = new ByteArrayInputStream(bytes)) {
            minioClient.putObject(
                    PutObjectArgs.builder()
                            .bucket(bucketName)
                            .object(objectName)
                            .stream(inputStream, bytes.length, -1)
                            .contentType(contentType)
                            .build()
            );
            log.info("✅ 字节数组上传成功到MinIO：{}", objectName);
        }
    }

    /**
     * 下载文件
     *
     * @param objectName 对象名称
     * @return 文件输入流
     */
    public InputStream downloadFile(String objectName) throws Exception {
        return minioClient.getObject(
                GetObjectArgs.builder()
                        .bucket(bucketName)
                        .object(objectName)
                        .build()
        );
    }

    /**
     * 获取文件字节数组
     *
     * @param objectName 对象名称
     * @return 文件字节数组
     */
    public byte[] getFileBytes(String objectName) throws Exception {
        try (InputStream inputStream = downloadFile(objectName)) {
            return inputStream.readAllBytes();
        }
    }

    /**
     * 删除文件
     *
     * @param objectName 对象名称
     */
    public void deleteFile(String objectName) throws Exception {
        minioClient.removeObject(
                RemoveObjectArgs.builder()
                        .bucket(bucketName)
                        .object(objectName)
                        .build()
        );
        log.info("✅ 文件从MinIO删除：{}", objectName);
    }

    /**
     * 检查文件是否存在
     *
     * @param objectName 对象名称
     * @return 是否存在
     */
    public boolean fileExists(String objectName) {
        try {
            minioClient.statObject(
                    StatObjectArgs.builder()
                            .bucket(bucketName)
                            .object(objectName)
                            .build()
            );
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    /**
     * 列出所有文件
     *
     * @return 文件对象名称列表
     */
    public List<String> listFiles() {
        List<String> files = new ArrayList<>();
        try {
            Iterable<Result<Item>> results = minioClient.listObjects(
                    ListObjectsArgs.builder()
                            .bucket(bucketName)
                            .build()
            );
            
            for (Result<Item> result : results) {
                Item item = result.get();
                files.add(item.objectName());
            }
        } catch (Exception e) {
            log.error("❌ 列出MinIO文件失败", e);
        }
        return files;
    }

    /**
     * 获取文件访问URL（预签名URL，临时访问）
     *
     * @param objectName 对象名称
     * @param expiry     过期时间（秒）
     * @return 预签名URL
     */
    public String getPresignedUrl(String objectName, int expiry) throws Exception {
        String url = minioClient.getPresignedObjectUrl(
                GetPresignedObjectUrlArgs.builder()
                        .bucket(bucketName)
                        .object(objectName)
                        .expiry(expiry)
                        .method(io.minio.http.Method.GET)  // 指定HTTP方法为GET
                        .build()
        );
        
        // 如果配置了外部访问地址，替换URL中的内部地址
        if (externalEndpoint != null && !externalEndpoint.isEmpty()) {
            url = url.replace(internalEndpoint, externalEndpoint);
            log.debug("预签名URL地址替换: {} -> {}", internalEndpoint, externalEndpoint);
        }
        
        return url;
    }

    /**
     * 生成唯一的对象名称
     *
     * @param originalName 原始文件名
     * @return UUID前缀 + 原始文件名
     */
    private String generateObjectName(String originalName) {
        String uuid = UUID.randomUUID().toString().replace("-", "");
        return uuid + "_" + originalName;
    }

    /**
     * 从对象名称中提取原始文件名
     *
     * @param objectName 对象名称
     * @return 原始文件名
     */
    public String extractOriginalName(String objectName) {
        if (objectName == null || !objectName.contains("_")) {
            return objectName;
        }
        return objectName.substring(objectName.indexOf("_") + 1);
    }
    
    /**
     * 上传检测图片到专用bucket
     *
     * @param file         文件
     * @param originalName 原始文件名
     * @return 存储的对象名称（带UUID前缀）
     */
    public String uploadDetectionImage(MultipartFile file, String originalName) throws Exception {
        String objectName = generateObjectName(originalName);
        
        try (InputStream inputStream = file.getInputStream()) {
            minioClient.putObject(
                    PutObjectArgs.builder()
                            .bucket(detectionBucket)  // 使用检测图片专用bucket
                            .object(objectName)
                            .stream(inputStream, file.getSize(), -1)
                            .contentType(file.getContentType())
                            .build()
            );
            log.info("✅ 检测图片上传成功到MinIO：{}", objectName);
            return objectName;
        }
    }
    
    /**
     * 上传检测图片字节数组到专用bucket
     *
     * @param imageBytes   图片字节数组
     * @param originalName 原始文件名
     * @return 存储的对象名称（带UUID前缀）
     */
    public String uploadDetectionImageBytes(byte[] imageBytes, String originalName) throws Exception {
        String objectName = generateObjectName(originalName);
        
        log.info("🔍 准备上传图片到MinIO:");
        log.info("   - 对象名: {}", objectName);
        log.info("   - 图片大小: {} bytes", imageBytes.length);
        log.info("   - Bucket: {}", detectionBucket);
        
        // 检测Content-Type（根据文件头魔数）
        String contentType = detectContentType(imageBytes, originalName);
        log.info("   - Content-Type: {}", contentType);
        
        try (ByteArrayInputStream inputStream = new ByteArrayInputStream(imageBytes)) {
            minioClient.putObject(
                    PutObjectArgs.builder()
                            .bucket(detectionBucket)
                            .object(objectName)
                            .stream(inputStream, imageBytes.length, -1)
                            .contentType(contentType)  // 🔥 关键：设置正确的Content-Type
                            .build()
            );
            log.info("✅ 检测图片（字节数组）上传成功到MinIO：{}", objectName);
            return objectName;
        }
    }
    
    /**
     * 根据文件头魔数检测Content-Type
     */
    private String detectContentType(byte[] imageBytes, String fileName) {
        // 检查文件头魔数
        if (imageBytes.length >= 4) {
            String fileHeader = String.format("%02X%02X%02X%02X", 
                imageBytes[0], imageBytes[1], imageBytes[2], imageBytes[3]);
            
            if (fileHeader.startsWith("FFD8")) {
                return "image/jpeg";
            } else if (fileHeader.startsWith("8950")) {
                return "image/png";
            } else if (fileHeader.startsWith("4749")) {
                return "image/gif";
            }
        }
        
        // 根据文件扩展名推断
        if (fileName != null) {
            String lowerName = fileName.toLowerCase();
            if (lowerName.endsWith(".jpg") || lowerName.endsWith(".jpeg")) {
                return "image/jpeg";
            } else if (lowerName.endsWith(".png")) {
                return "image/png";
            } else if (lowerName.endsWith(".gif")) {
                return "image/gif";
            }
        }
        
        // 默认返回 image/jpeg
        return "image/jpeg";
    }
    
    /**
     * 获取检测图片的访问URL（预签名URL）
     *
     * @param objectName 对象名称
     * @param expiry     过期时间（秒）
     * @return 预签名URL
     */
    public String getDetectionImageUrl(String objectName, int expiry) throws Exception {
        String url = minioClient.getPresignedObjectUrl(
                GetPresignedObjectUrlArgs.builder()
                        .bucket(detectionBucket)
                        .object(objectName)
                        .expiry(expiry)
                        .method(io.minio.http.Method.GET)
                        .build()
        );
        
        // 替换为外部访问地址
        if (externalEndpoint != null && !externalEndpoint.isEmpty()) {
            url = url.replace(internalEndpoint, externalEndpoint);
        }
        
        return url;
    }
    
    /**
     * 下载检测图片
     *
     * @param objectName 对象名称
     * @return 文件输入流
     */
    public InputStream downloadDetectionImage(String objectName) throws Exception {
        log.info("📥 从检测bucket下载图片: {}", objectName);
        return minioClient.getObject(
                GetObjectArgs.builder()
                        .bucket(detectionBucket)
                        .object(objectName)
                        .build()
        );
    }
    
    /**
     * 上传用户头像（字节数组）到专用bucket
     *
     * @param imageBytes   图片字节数组
     * @param originalName 原始文件名
     * @return 存储的对象名称（带UUID前缀）
     */
    public String uploadAvatarBytes(byte[] imageBytes, String originalName) throws Exception {
        String objectName = generateObjectName(originalName);
        
        log.info("🔍 准备上传头像到MinIO:");
        log.info("   - 对象名: {}", objectName);
        log.info("   - 图片大小: {} bytes", imageBytes.length);
        log.info("   - Bucket: {}", avatarBucket);
        
        // 检测Content-Type（根据文件头魔数）
        String contentType = detectContentType(imageBytes, originalName);
        log.info("   - Content-Type: {}", contentType);
        
        try (ByteArrayInputStream inputStream = new ByteArrayInputStream(imageBytes)) {
            minioClient.putObject(
                    PutObjectArgs.builder()
                            .bucket(avatarBucket)
                            .object(objectName)
                            .stream(inputStream, imageBytes.length, -1)
                            .contentType(contentType)
                            .build()
            );
            log.info("✅ 用户头像上传成功到MinIO：{}", objectName);
            return objectName;
        }
    }
    
    /**
     * 获取用户头像的访问URL（预签名URL）
     *
     * @param objectName 对象名称
     * @param expiry     过期时间（秒）
     * @return 预签名URL
     */
    public String getAvatarUrl(String objectName, int expiry) throws Exception {
        String url = minioClient.getPresignedObjectUrl(
                GetPresignedObjectUrlArgs.builder()
                        .bucket(avatarBucket)
                        .object(objectName)
                        .expiry(expiry)
                        .method(io.minio.http.Method.GET)
                        .build()
        );
        
        // 替换为外部访问地址
        if (externalEndpoint != null && !externalEndpoint.isEmpty()) {
            url = url.replace(internalEndpoint, externalEndpoint);
        }
        
        return url;
    }
    
    /**
     * 下载用户头像
     *
     * @param objectName 对象名称
     * @return 文件输入流
     */
    public InputStream downloadAvatar(String objectName) throws Exception {
        log.info("📥 从头像bucket下载图片: {}", objectName);
        return minioClient.getObject(
                GetObjectArgs.builder()
                        .bucket(avatarBucket)
                        .object(objectName)
                        .build()
        );
    }
}
