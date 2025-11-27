-- APP版本管理表
CREATE TABLE IF NOT EXISTS `app_version` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `version_name` VARCHAR(50) NOT NULL COMMENT '版本名称，如：1.0.3',
  `version_code` INT NOT NULL COMMENT '版本代码，如：1000001',
  `platform` VARCHAR(20) NOT NULL DEFAULT 'harmonyos' COMMENT '平台：harmonyos/android/ios',
  `is_force_update` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否强制更新：0-否，1-是',
  `is_enabled` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '是否启用：0-禁用，1-启用',
  `update_title` VARCHAR(200) NOT NULL COMMENT '更新标题',
  `update_description` TEXT COMMENT '更新描述',
  `download_url` VARCHAR(500) COMMENT '下载地址',
  `app_gallery_url` VARCHAR(500) COMMENT 'AppGallery地址',
  `file_size` DECIMAL(10,2) COMMENT '文件大小（MB）',
  `change_log` TEXT COMMENT '更新日志',
  `min_support_version` INT COMMENT '最低支持版本代码',
  `release_time` DATETIME COMMENT '发布时间',
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `creator` VARCHAR(100) COMMENT '创建人',
  `updater` VARCHAR(100) COMMENT '更新人',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_version_platform` (`version_code`, `platform`),
  KEY `idx_version_code` (`version_code`),
  KEY `idx_platform` (`platform`),
  KEY `idx_enabled` (`is_enabled`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='APP版本管理表';

-- 插入初始数据（当前版本）
INSERT INTO `app_version` (
  `version_name`, 
  `version_code`, 
  `platform`, 
  `is_force_update`, 
  `is_enabled`,
  `update_title`, 
  `update_description`, 
  `app_gallery_url`, 
  `file_size`, 
  `change_log`,
  `release_time`,
  `creator`
) VALUES (
  '1.0.3',
  1000001,
  'harmonyos',
  0,
  1,
  '发现新版本 v1.0.3',
  '新版本已发布，建议立即更新以获得更好的体验和新功能！',
  'https://appgallery.huawei.com/app/C108948733',
  25.8,
  '【v1.0.3 更新内容】

✨ 新功能
• 新增应用版本检查和更新功能
• 优化AI诊断流式响应体验
• 新增社区话题功能

🐛 修复问题
• 修复图片上传偶尔失败的问题
• 修复会话记录显示不完整的问题
• 优化网络请求稳定性

💡 性能优化
• 优化应用启动速度
• 减少内存占用
• 提升图片加载速度',
  NOW(),
  'admin'
);
