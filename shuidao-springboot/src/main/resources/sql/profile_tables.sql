-- ================================
-- 用户个人资料相关表
-- ================================

-- 用户头像历史表（可选，用于保存用户更换头像的历史记录）
DROP TABLE IF EXISTS `sys_user_avatar_history`;
CREATE TABLE `sys_user_avatar_history` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '历史记录ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `avatar_url` varchar(255) NOT NULL COMMENT '头像URL',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  CONSTRAINT `fk_avatar_history_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户头像历史表';

-- 用户登录日志表（可选，用于记录登录历史）
DROP TABLE IF EXISTS `sys_user_login_log`;
CREATE TABLE `sys_user_login_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `login_ip` varchar(50) DEFAULT NULL COMMENT '登录IP',
  `login_device` varchar(100) DEFAULT NULL COMMENT '登录设备',
  `login_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '登录时间',
  `login_status` tinyint DEFAULT 1 COMMENT '登录状态：1成功，0失败',
  `login_message` varchar(200) DEFAULT NULL COMMENT '登录消息',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_login_time` (`login_time`),
  CONSTRAINT `fk_login_log_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户登录日志表';

-- 用户收藏表（可选，用于收藏帖子、诊断记录等）
DROP TABLE IF EXISTS `sys_user_favorites`;
CREATE TABLE `sys_user_favorites` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '收藏ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `favorite_type` varchar(20) NOT NULL COMMENT '收藏类型：post-帖子，diagnosis-诊断',
  `target_id` bigint NOT NULL COMMENT '目标ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '收藏时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_type_target` (`user_id`, `favorite_type`, `target_id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_target` (`favorite_type`, `target_id`),
  CONSTRAINT `fk_favorites_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户收藏表';

-- 用户活动统计扩展表（可选，用于更详细的用户行为统计）
DROP TABLE IF EXISTS `sys_user_activity_stats`;
CREATE TABLE `sys_user_activity_stats` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '统计ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `post_count` int DEFAULT 0 COMMENT '发帖数',
  `comment_count` int DEFAULT 0 COMMENT '评论数',
  `like_count` int DEFAULT 0 COMMENT '点赞数',
  `diagnosis_count` int DEFAULT 0 COMMENT '诊断次数',
  `farm_activity_count` int DEFAULT 0 COMMENT '农事活动数',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_id` (`user_id`),
  CONSTRAINT `fk_activity_stats_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户活动统计扩展表';

-- 初始化活动统计数据（为现有用户）
INSERT INTO `sys_user_activity_stats` (`user_id`, `post_count`, `comment_count`, `like_count`, `diagnosis_count`, `farm_activity_count`)
SELECT id, 0, 0, 0, 0, 0 FROM `sys_user`
ON DUPLICATE KEY UPDATE user_id = user_id;


