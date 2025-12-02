package org.example.ai.service.impl;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.example.ai.dto.DetectionRecordDTO;
import org.example.ai.dto.DetectionStatsDTO;
import org.example.ai.entity.DetectionRecord;
import org.example.ai.entity.SysUser;
import org.example.ai.mapper.DetectionRecordMapper;
import org.example.ai.mapper.SysUserMapper;
import org.example.ai.service.DetectionService;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 检测服务实现类
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class DetectionServiceImpl implements DetectionService {

    private final DetectionRecordMapper detectionRecordMapper;
    private final SysUserMapper userMapper;
    private final org.example.ai.service.MinioService minioService;

    @Override
    public List<DetectionRecordDTO> getUserDetectionHistory(Long userId, int page, int size) {
        log.info("获取用户检测历史, userId={}, page={}, size={}", userId, page, size);
        
        Page<DetectionRecord> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<DetectionRecord> queryWrapper = new LambdaQueryWrapper<>();
        queryWrapper.eq(DetectionRecord::getUserId, userId)
                .eq(DetectionRecord::getIsDeleted, 0)  // 只查询未删除的记录
                .orderByDesc(DetectionRecord::getDetectTime);
        
        Page<DetectionRecord> recordPage = detectionRecordMapper.selectPage(pageParam, queryWrapper);
        
        return recordPage.getRecords().stream()
                .map(this::convertToDTO)
                .collect(Collectors.toList());
    }

    @Override
    public long getUserDetectionCount(Long userId) {
        LambdaQueryWrapper<DetectionRecord> queryWrapper = new LambdaQueryWrapper<>();
        queryWrapper.eq(DetectionRecord::getUserId, userId);
        return detectionRecordMapper.selectCount(queryWrapper);
    }

    @Override
    public DetectionStatsDTO getUserDetectionStats(Long userId) {
        log.info("获取用户检测统计, userId={}", userId);
        
        Map<String, Object> statsMap = detectionRecordMapper.getUserDetectionStats(userId);
        
        DetectionStatsDTO stats = new DetectionStatsDTO();
        
        // 处理可能的 null 值（当表为空时，SUM 返回 null）
        stats.setTotalCount(statsMap.get("total_count") != null ? 
            ((Number) statsMap.get("total_count")).longValue() : 0L);
        stats.setHealthyCount(statsMap.get("healthy_count") != null ? 
            ((Number) statsMap.get("healthy_count")).longValue() : 0L);
        stats.setDiseaseCount(statsMap.get("disease_count") != null ? 
            ((Number) statsMap.get("disease_count")).longValue() : 0L);
        
        return stats;
    }

    @Override
    public DetectionRecordDTO getDetectionRecordById(Long userId, Long recordId) {
        log.info("获取检测记录详情, userId={}, recordId={}", userId, recordId);
        
        LambdaQueryWrapper<DetectionRecord> queryWrapper = new LambdaQueryWrapper<>();
        queryWrapper.eq(DetectionRecord::getId, recordId)
                .eq(DetectionRecord::getUserId, userId);
        
        DetectionRecord record = detectionRecordMapper.selectOne(queryWrapper);
        if (record == null) {
            throw new RuntimeException("检测记录不存在或无权访问");
        }
        
        return convertToDTO(record);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public DetectionRecordDTO createDetectionRecord(Long userId, DetectionRecordDTO recordDTO) {
        log.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
        log.info("🔥 DetectionService.createDetectionRecord 开始");
        log.info("🔍 userId: [{}]", userId);
        log.info("🔍 DTO病害名称: [{}]", recordDTO.getDiseaseName());
        log.info("🔍 DTO置信度: [{}]", recordDTO.getConfidence());
        log.info("🔍 DTO严重程度: [{}]", recordDTO.getSeverity());
        log.info("🔍 DTO图片URL: [{}]", recordDTO.getImageUrl());
        
        DetectionRecord record = new DetectionRecord();
        BeanUtils.copyProperties(recordDTO, record);
        record.setUserId(userId);
        
        log.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
        log.info("� BeanUtils.copyProperties 完成后，Entity字段:");
        log.info("🔍 Entity.userId: [{}]", record.getUserId());
        log.info("🔍 Entity.userQuestion: [{}]", record.getUserQuestion());
        log.info("🔍 Entity.aiDiagnosis: [{}]", record.getAiDiagnosis());
        log.info("🔍 Entity.diseaseName: [{}] ⬅️⬅️⬅️ 关键字段", record.getDiseaseName());
        log.info("🔍 Entity.diseaseType: [{}]", record.getDiseaseType());
        log.info("🔍 Entity.severity: [{}]", record.getSeverity());
        log.info("🔍 Entity.confidence: [{}]", record.getConfidenceLevel());
        log.info("🔍 Entity.imageUrl: [{}]", record.getImageUrl());
        log.info("🔍 Entity.detectTime: [{}]", record.getDetectTime());
        
        if (record.getDetectTime() == null) {
            record.setDetectTime(LocalDateTime.now());
        }
        
        log.info("🔍 准备插入数据库，最终Entity: {}", record);
        detectionRecordMapper.insert(record);
        log.info("✅ 数据库插入成功，记录ID: {}", record.getId());
        
        return convertToDTO(record);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteDetectionRecord(Long userId, Long recordId) {
        log.info("🗑️ 用户软删除检测记录, userId={}, recordId={}", userId, recordId);
        
        // 查询记录是否存在且属于该用户
        LambdaQueryWrapper<DetectionRecord> queryWrapper = new LambdaQueryWrapper<>();
        queryWrapper.eq(DetectionRecord::getId, recordId)
                .eq(DetectionRecord::getUserId, userId)
                .eq(DetectionRecord::getIsDeleted, 0);
        
        DetectionRecord record = detectionRecordMapper.selectOne(queryWrapper);
        if (record == null) {
            throw new RuntimeException("检测记录不存在或无权删除");
        }
        
        // 软删除：设置is_deleted=1
        record.setIsDeleted(1);
        int rows = detectionRecordMapper.updateById(record);
        log.info("✅ 软删除成功，影响行数: {}", rows);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void batchDeleteDetectionRecords(Long userId, List<Long> recordIds) {
        log.info("🗑️ 用户批量软删除检测记录, userId={}, recordIds={}", userId, recordIds);
        
        if (recordIds == null || recordIds.isEmpty()) {
            return;
        }
        
        // 批量更新is_deleted=1
        LambdaUpdateWrapper<DetectionRecord> updateWrapper = new LambdaUpdateWrapper<>();
        updateWrapper.eq(DetectionRecord::getUserId, userId)
                .in(DetectionRecord::getId, recordIds)
                .eq(DetectionRecord::getIsDeleted, 0)
                .set(DetectionRecord::getIsDeleted, 1);
        
        int rows = detectionRecordMapper.update(null, updateWrapper);
        log.info("✅ 批量软删除成功，影响行数: {}", rows);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void clearUserDetectionHistory(Long userId) {
        log.info("🗑️ 清空用户检测历史（软删除）, userId={}", userId);
        
        // 软删除：将该用户所有未删除记录设置为已删除
        LambdaUpdateWrapper<DetectionRecord> updateWrapper = new LambdaUpdateWrapper<>();
        updateWrapper.eq(DetectionRecord::getUserId, userId)
                .eq(DetectionRecord::getIsDeleted, 0)
                .set(DetectionRecord::getIsDeleted, 1);
        
        int rows = detectionRecordMapper.update(null, updateWrapper);
        log.info("✅ 清空历史成功，软删除行数: {}", rows);
    }

    /**
     * 实体转DTO
     * 将数据库实体转换为前端DTO
     */
    private DetectionRecordDTO convertToDTO(DetectionRecord record) {
        DetectionRecordDTO dto = new DetectionRecordDTO();
        
        // 直接复制所有字段
        BeanUtils.copyProperties(record, dto);
        
        // 设置检测时间（会自动格式化为字符串）
        dto.setDetectTimeRaw(record.getDetectTime());
        
        // 查询用户名（管理员查看时需要）
        if (record.getUserId() != null) {
            try {
                SysUser user = userMapper.selectById(record.getUserId());
                if (user != null) {
                    dto.setUserName(user.getUsername());
                }
            } catch (Exception e) {
                log.warn("查询用户名失败, userId={}", record.getUserId());
            }
        }
        
        log.info("🔄 转换DTO完成 - 记录ID: {}, 病害名称: {}, 病害类型: {}, 严重程度: {}, 用户: {}", 
            dto.getId(), dto.getDiseaseName(), dto.getDiseaseType(), dto.getSeverity(), dto.getUserName());
        
        return dto;
    }

    // ============ 管理员功能实现 ============

    @Override
    public Page<DetectionRecordDTO> getAllDetectionRecords(int page, int size, String diseaseName, String startDate, String endDate, Boolean showDeleted) {
        log.info("管理员获取所有检测记录 - 页码: {}, 大小: {}, 病虫害: {}, 日期范围: {} - {}, 显示已删除: {}", 
            page, size, diseaseName, startDate, endDate, showDeleted);
        
        Page<DetectionRecord> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<DetectionRecord> queryWrapper = new LambdaQueryWrapper<>();
        
        // is_deleted筛选（管理员可选择是否查看已删除记录）
        if (showDeleted != null && !showDeleted) {
            // 只查看未删除的记录
            queryWrapper.eq(DetectionRecord::getIsDeleted, 0);
        } else if (showDeleted != null && showDeleted) {
            // 只查看已删除的记录
            queryWrapper.eq(DetectionRecord::getIsDeleted, 1);
        }
        // showDeleted为null时查询所有记录（包括已删除和未删除）
        
        // 病虫害名称筛选
        if (diseaseName != null && !diseaseName.isEmpty()) {
            queryWrapper.eq(DetectionRecord::getDiseaseName, diseaseName);
        }
        
        // 日期筛选
        if (startDate != null && !startDate.isEmpty()) {
            LocalDateTime startDateTime = LocalDateTime.parse(startDate + "T00:00:00");
            queryWrapper.ge(DetectionRecord::getDetectTime, startDateTime);
        }
        if (endDate != null && !endDate.isEmpty()) {
            LocalDateTime endDateTime = LocalDateTime.parse(endDate + "T23:59:59");
            queryWrapper.le(DetectionRecord::getDetectTime, endDateTime);
        }
        
        queryWrapper.orderByDesc(DetectionRecord::getDetectTime);
        
        Page<DetectionRecord> recordPage = detectionRecordMapper.selectPage(pageParam, queryWrapper);
        
        log.info("🔍 MyBatis-Plus查询结果:");
        log.info("   - recordPage.getCurrent() = {}", recordPage.getCurrent());
        log.info("   - recordPage.getSize() = {}", recordPage.getSize());
        log.info("   - recordPage.getTotal() = {}", recordPage.getTotal());
        log.info("   - recordPage.getRecords().size() = {}", recordPage.getRecords().size());
        log.info("   - recordPage.getPages() = {}", recordPage.getPages());
        
        // 🔍 DEBUG: 打印每条记录的病害名称
        log.info("🔍 查询到的记录详情:");
        for (int i = 0; i < recordPage.getRecords().size(); i++) {
            DetectionRecord record = recordPage.getRecords().get(i);
            log.info("   记录[{}] - ID: {}, 病害名称(diseaseName): {}, 病害类型(diseaseType): {}, 严重程度: {}", 
                i + 1, record.getId(), record.getDiseaseName(), record.getDiseaseType(), record.getSeverity());
        }
        
        // 手动计算总数（如果MyBatis-Plus的count有问题）
        long actualTotal = recordPage.getRecords().size();
        if (recordPage.getTotal() == 0 && actualTotal > 0) {
            log.warn("⚠️ 检测到count查询返回0，但实际查到了{}条记录！手动修正total值", actualTotal);
            // 手动查询总数
            Long manualCount = detectionRecordMapper.selectCount(queryWrapper);
            log.info("🔧 手动count查询结果: {}", manualCount);
            actualTotal = manualCount != null ? manualCount : actualTotal;
        }
        
        // 转换为DTO
        Page<DetectionRecordDTO> dtoPage = new Page<>(recordPage.getCurrent(), recordPage.getSize(), actualTotal);
        List<DetectionRecordDTO> dtoList = recordPage.getRecords().stream()
            .map(this::convertToDTO)
            .collect(Collectors.toList());
        dtoPage.setRecords(dtoList);
        
        log.info("✅ Service返回分页对象:");
        log.info("   - dtoPage.getTotal() = {}", dtoPage.getTotal());
        log.info("   - dtoPage.getRecords().size() = {}", dtoPage.getRecords().size());
        
        return dtoPage;
    }

    @Override
    public java.util.Map<String, Object> getGlobalDetectionStats() {
        log.info("管理员获取全局检测统计");
        
        java.util.Map<String, Object> stats = new java.util.HashMap<>();
        
        // 总检测数
        Long totalDetections = detectionRecordMapper.selectCount(null);
        stats.put("totalDetections", totalDetections);
        
        // 今日检测数
        LocalDateTime todayStart = LocalDateTime.now().withHour(0).withMinute(0).withSecond(0);
        LambdaQueryWrapper<DetectionRecord> todayQuery = new LambdaQueryWrapper<>();
        todayQuery.ge(DetectionRecord::getDetectTime, todayStart);
        Long todayDetections = detectionRecordMapper.selectCount(todayQuery);
        stats.put("todayDetections", todayDetections);
        
        // 本周检测数
        LocalDateTime weekStart = LocalDateTime.now().minusDays(7);
        LambdaQueryWrapper<DetectionRecord> weekQuery = new LambdaQueryWrapper<>();
        weekQuery.ge(DetectionRecord::getDetectTime, weekStart);
        Long thisWeekDetections = detectionRecordMapper.selectCount(weekQuery);
        stats.put("thisWeekDetections", thisWeekDetections);
        
        // 本月检测数
        LocalDateTime monthStart = LocalDateTime.now().minusDays(30);
        LambdaQueryWrapper<DetectionRecord> monthQuery = new LambdaQueryWrapper<>();
        monthQuery.ge(DetectionRecord::getDetectTime, monthStart);
        Long thisMonthDetections = detectionRecordMapper.selectCount(monthQuery);
        stats.put("thisMonthDetections", thisMonthDetections);
        
        // 病害名称分布（按病害名称统计，如"稻瘟病"、"东格鲁病毒病"等）
        java.util.Map<String, Long> diseaseDistribution = new java.util.HashMap<>();
        List<DetectionRecord> allRecords = detectionRecordMapper.selectList(null);
        for (DetectionRecord record : allRecords) {
            String diseaseName = record.getDiseaseName() != null ? record.getDiseaseName() : "未知";
            diseaseDistribution.put(diseaseName, diseaseDistribution.getOrDefault(diseaseName, 0L) + 1);
        }
        stats.put("diseaseDistribution", diseaseDistribution);
        
        log.info("✅ 全局检测统计: {}", stats);
        return stats;
    }

    @Override
    public java.util.Map<String, Object> getDetectionTrend(int days) {
        log.info("管理员获取检测趋势 - 天数: {}", days);
        
        java.util.Map<String, Object> trend = new java.util.HashMap<>();
        List<String> dates = new java.util.ArrayList<>();
        List<Long> counts = new java.util.ArrayList<>();
        
        LocalDateTime now = LocalDateTime.now();
        
        for (int i = days - 1; i >= 0; i--) {
            LocalDateTime dayStart = now.minusDays(i).withHour(0).withMinute(0).withSecond(0);
            LocalDateTime dayEnd = dayStart.plusDays(1);
            
            LambdaQueryWrapper<DetectionRecord> dayQuery = new LambdaQueryWrapper<>();
            dayQuery.ge(DetectionRecord::getDetectTime, dayStart)
                    .lt(DetectionRecord::getDetectTime, dayEnd);
            
            Long count = detectionRecordMapper.selectCount(dayQuery);
            
            // 格式化日期
            String dateStr = dayStart.format(java.time.format.DateTimeFormatter.ofPattern("MM-dd"));
            dates.add(dateStr);
            counts.add(count);
        }
        
        trend.put("dates", dates);
        trend.put("counts", counts);
        
        log.info("✅ 检测趋势获取成功");
        return trend;
    }
    
    @Override
    public List<String> getAllDiseaseNames() {
        log.info("📋 获取所有病虫害名称列表");
        
        // 查询所有不同的病虫害名称（去重）
        LambdaQueryWrapper<DetectionRecord> queryWrapper = new LambdaQueryWrapper<>();
        queryWrapper.select(DetectionRecord::getDiseaseName)
                .isNotNull(DetectionRecord::getDiseaseName)
                .groupBy(DetectionRecord::getDiseaseName);
        
        List<DetectionRecord> records = detectionRecordMapper.selectList(queryWrapper);
        List<String> diseaseNames = records.stream()
                .map(DetectionRecord::getDiseaseName)
                .filter(name -> name != null && !name.isEmpty())
                .distinct()
                .sorted()
                .collect(Collectors.toList());
        
        log.info("✅ 找到 {} 个不同的病虫害名称", diseaseNames.size());
        return diseaseNames;
    }
    
    @Override
    public void exportDataset(String diseaseName, List<Long> recordIds, java.io.OutputStream outputStream) throws Exception {
        log.info("📦 开始导出数据集 - 病虫害: {}, 记录IDs: {}", diseaseName, recordIds);
        
        // 查询需要导出的检测记录
        LambdaQueryWrapper<DetectionRecord> queryWrapper = new LambdaQueryWrapper<>();
        
        if (recordIds != null && !recordIds.isEmpty()) {
            // 按指定ID列表查询
            queryWrapper.in(DetectionRecord::getId, recordIds);
        } else if (diseaseName != null && !diseaseName.isEmpty()) {
            // 按病虫害名称查询
            queryWrapper.eq(DetectionRecord::getDiseaseName, diseaseName);
        }
        // 如果都为空，则查询所有
        
        queryWrapper.isNotNull(DetectionRecord::getImageUrl);
        List<DetectionRecord> records = detectionRecordMapper.selectList(queryWrapper);
        
        if (records.isEmpty()) {
            log.warn("⚠️ 没有找到符合条件的检测记录");
            throw new RuntimeException("没有找到符合条件的检测记录");
        }
        
        log.info("✅ 找到 {} 条检测记录，开始并行下载图片", records.size());
        
        // 创建线程池用于并行下载（限制并发数为10，避免资源耗尽）
        int poolSize = Math.min(10, records.size());
        java.util.concurrent.ExecutorService executor = java.util.concurrent.Executors.newFixedThreadPool(poolSize);
        
        try {
            // 并行下载所有图片到内存
            List<java.util.concurrent.CompletableFuture<ImageDownloadResult>> futures = new java.util.ArrayList<>();
            
            for (int i = 0; i < records.size(); i++) {
                final int index = i;
                final DetectionRecord record = records.get(i);
                
                java.util.concurrent.CompletableFuture<ImageDownloadResult> future = 
                    java.util.concurrent.CompletableFuture.supplyAsync(() -> {
                        try {
                            String imageUrl = record.getImageUrl();
                            String objectName = extractObjectNameFromUrl(imageUrl);
                            
                            if (objectName == null || objectName.isEmpty()) {
                                log.warn("⚠️ 无法从URL提取对象名: {}", imageUrl);
                                return new ImageDownloadResult(index, null, null, false);
                            }
                            
                            log.info("📥 并行下载图片 {}/{}: {}", index + 1, records.size(), objectName);
                            
                            // 生成随机文件名（UUID + 扩展名）
                            String originalName = extractOriginalFileName(objectName);
                            String extension = originalName.contains(".") 
                                ? originalName.substring(originalName.lastIndexOf(".")) 
                                : ".jpg";
                            String fileName = java.util.UUID.randomUUID().toString() + extension;
                            
                            // 从MinIO下载图片到字节数组
                            try (java.io.InputStream imageStream = minioService.downloadDetectionImage(objectName);
                                 java.io.ByteArrayOutputStream baos = new java.io.ByteArrayOutputStream()) {
                                
                                byte[] buffer = new byte[8192];
                                int bytesRead;
                                while ((bytesRead = imageStream.read(buffer)) != -1) {
                                    baos.write(buffer, 0, bytesRead);
                                }
                                
                                byte[] imageData = baos.toByteArray();
                                log.info("✅ 图片下载成功: {} ({} bytes)", fileName, imageData.length);
                                
                                return new ImageDownloadResult(index, fileName, imageData, true);
                            }
                            
                        } catch (Exception e) {
                            log.error("❌ 下载图片失败", e);
                            return new ImageDownloadResult(index, null, null, false);
                        }
                    }, executor);
                
                futures.add(future);
            }
            
            // 等待所有下载完成
            log.info("⏳ 等待所有图片下载完成...");
            java.util.concurrent.CompletableFuture<Void> allFutures = 
                java.util.concurrent.CompletableFuture.allOf(futures.toArray(new java.util.concurrent.CompletableFuture[0]));
            allFutures.get(5, java.util.concurrent.TimeUnit.MINUTES); // 最多等待5分钟
            
            // 收集下载结果并按序号排序
            List<ImageDownloadResult> results = futures.stream()
                .map(java.util.concurrent.CompletableFuture::join)
                .sorted(java.util.Comparator.comparingInt(ImageDownloadResult::getIndex))
                .collect(Collectors.toList());
            
            // 创建ZIP并写入所有图片
            log.info("📦 开始创建ZIP文件...");
            java.util.zip.ZipOutputStream zipOut = new java.util.zip.ZipOutputStream(outputStream);
            zipOut.setLevel(java.util.zip.Deflater.DEFAULT_COMPRESSION);
            
            int successCount = 0;
            int failCount = 0;
            
            for (ImageDownloadResult result : results) {
                if (result.isSuccess() && result.getImageData() != null) {
                    try {
                        // 添加到ZIP
                        java.util.zip.ZipEntry zipEntry = new java.util.zip.ZipEntry(result.getFileName());
                        zipEntry.setSize(result.getImageData().length);
                        zipOut.putNextEntry(zipEntry);
                        zipOut.write(result.getImageData());
                        zipOut.closeEntry();
                        
                        successCount++;
                        log.info("📝 已写入ZIP: {} ({} bytes)", result.getFileName(), result.getImageData().length);
                    } catch (Exception e) {
                        log.error("❌ 写入ZIP失败: {}", result.getFileName(), e);
                        failCount++;
                    }
                } else {
                    failCount++;
                }
            }
            
            // 完成ZIP写入（不要close，让Controller层的ServletOutputStream自己管理）
            zipOut.finish();
            zipOut.flush();
            log.info("🎉 数据集导出完成！成功: {}, 失败: {}", successCount, failCount);
            
        } finally {
            executor.shutdown();
            try {
                if (!executor.awaitTermination(10, java.util.concurrent.TimeUnit.SECONDS)) {
                    executor.shutdownNow();
                }
            } catch (InterruptedException e) {
                executor.shutdownNow();
                Thread.currentThread().interrupt();
            }
        }
    }
    
    /**
     * 图片下载结果内部类
     */
    private static class ImageDownloadResult {
        private final int index;
        private final String fileName;
        private final byte[] imageData;
        private final boolean success;
        
        public ImageDownloadResult(int index, String fileName, byte[] imageData, boolean success) {
            this.index = index;
            this.fileName = fileName;
            this.imageData = imageData;
            this.success = success;
        }
        
        public int getIndex() { return index; }
        public String getFileName() { return fileName; }
        public byte[] getImageData() { return imageData; }
        public boolean isSuccess() { return success; }
    }
    
    /**
     * 从预签名URL中提取objectName
     */
    private String extractObjectNameFromUrl(String url) {
        if (url == null || url.isEmpty()) {
            return null;
        }
        
        // 预签名URL格式: http://localhost:9000/rice-disease-images/xxxxx_filename.jpg?X-Amz-...
        try {
            int queryIndex = url.indexOf('?');
            String pathPart = queryIndex > 0 ? url.substring(0, queryIndex) : url;
            
            // 找到最后一个/后面的内容
            int lastSlash = pathPart.lastIndexOf('/');
            if (lastSlash > 0 && lastSlash < pathPart.length() - 1) {
                return pathPart.substring(lastSlash + 1);
            }
        } catch (Exception e) {
            log.error("解析URL失败: {}", url, e);
        }
        
        return null;
    }
    
    /**
     * 从objectName中提取原始文件名（去除UUID前缀）
     */
    private String extractOriginalFileName(String objectName) {
        if (objectName == null || !objectName.contains("_")) {
            return objectName;
        }
        
        // objectName格式: uuid_originalname.jpg
        int underscoreIndex = objectName.indexOf('_');
        return objectName.substring(underscoreIndex + 1);
    }

    // ============ 管理员硬删除和恢复功能 ============

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void adminBatchDeleteRecords(List<Long> recordIds) {
        log.info("🗑️ 管理员批量物理删除检测记录, recordIds={}", recordIds);
        
        if (recordIds == null || recordIds.isEmpty()) {
            return;
        }
        
        // 物理删除：直接从数据库删除
        int rows = detectionRecordMapper.deleteBatchIds(recordIds);
        log.info("✅ 管理员物理删除成功，删除行数: {}", rows);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void restoreDeletedRecords(List<Long> recordIds) {
        log.info("♻️ 管理员恢复已删除记录, recordIds={}", recordIds);
        
        if (recordIds == null || recordIds.isEmpty()) {
            return;
        }
        
        // 恢复：将is_deleted设置为0
        LambdaUpdateWrapper<DetectionRecord> updateWrapper = new LambdaUpdateWrapper<>();
        updateWrapper.in(DetectionRecord::getId, recordIds)
                .eq(DetectionRecord::getIsDeleted, 1)
                .set(DetectionRecord::getIsDeleted, 0);
        
        int rows = detectionRecordMapper.update(null, updateWrapper);
        log.info("✅ 恢复记录成功，影响行数: {}", rows);
    }
}

