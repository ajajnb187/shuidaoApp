-- 农事管理系统数据库设计（简化版）
USE `aidemo1`;

-- 农事活动表（简化版）
DROP TABLE IF EXISTS `farm_activities`;
CREATE TABLE `farm_activities` (
                                   `id` bigint NOT NULL AUTO_INCREMENT COMMENT '活动ID',
                                   `user_id` bigint NOT NULL COMMENT '用户ID',
                                   `type` varchar(20) NOT NULL COMMENT '活动类型：seeding播种,fertilizing施肥,watering浇水,spraying喷药,harvesting收获,weeding除草,other其他',
                                   `title` varchar(200) NOT NULL COMMENT '活动标题',
                                   `description` text NOT NULL COMMENT '活动描述',
                                   `activity_date` date NOT NULL COMMENT '活动日期',
                                   `location` varchar(200) DEFAULT NULL COMMENT '活动地点',
                                   `cost` decimal(10, 2) DEFAULT NULL COMMENT '费用',
                                   `notes` text DEFAULT NULL COMMENT '备注',
                                   `completed` tinyint DEFAULT 0 COMMENT '是否完成：1已完成，0进行中',
                                   `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
                                   `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
                                   PRIMARY KEY (`id`),
                                   KEY `idx_user_id` (`user_id`),
                                   KEY `idx_activity_date` (`activity_date`),
                                   KEY `idx_type` (`type`),
                                   CONSTRAINT `fk_farm_activities_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='农事活动表';

-- 农事提醒表（简化版）
DROP TABLE IF EXISTS `farm_reminders`;
CREATE TABLE `farm_reminders` (
                                  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '提醒ID',
                                  `user_id` bigint NOT NULL COMMENT '用户ID',
                                  `activity_type` varchar(20) NOT NULL COMMENT '关联活动类型',
                                  `title` varchar(200) NOT NULL COMMENT '提醒标题',
                                  `description` text NOT NULL COMMENT '提醒描述',
                                  `scheduled_date` date NOT NULL COMMENT '提醒日期',
                                  `is_repeating` tinyint DEFAULT 0 COMMENT '是否重复：1是，0否',
                                  `repeat_interval` varchar(10) DEFAULT NULL COMMENT '重复间隔：daily每日,weekly每周,monthly每月',
                                  `enabled` tinyint DEFAULT 1 COMMENT '是否启用：1启用，0禁用',
                                  `is_completed` tinyint DEFAULT 0 COMMENT '是否已处理：1已处理，0待处理',
                                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
                                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
                                  PRIMARY KEY (`id`),
                                  KEY `idx_user_id` (`user_id`),
                                  KEY `idx_scheduled_date` (`scheduled_date`),
                                  KEY `idx_activity_type` (`activity_type`),
                                  CONSTRAINT `fk_farm_reminders_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='农事提醒表';

-- 插入测试数据（简化版）
-- 农事活动
INSERT INTO `farm_activities` (`user_id`, `type`, `title`, `description`, `activity_date`, `location`, `cost`, `completed`, `notes`) VALUES
                                                                                                                                         (1, 'seeding', '水稻播种', '进行水稻播种作业，使用优质稻种', '2024-03-15', '1号稻田', 500.00, 1, '播种顺利完成，出苗率良好'),
                                                                                                                                         (1, 'fertilizing', '第一次追肥', '施用尿素进行第一次追肥', '2024-04-10', '1号稻田', 200.00, 1, '肥料用量充足'),
                                                                                                                                         (1, 'spraying', '病虫害防治', '喷施农药防治稻瘟病', '2024-04-25', '1号稻田', 150.00, 0, '需要观察防治效果'),
                                                                                                                                         (1, 'watering', '灌溉浇水', '检查田间水位，进行灌溉', '2024-05-01', '1号稻田', 50.00, 1, '水位恢复正常'),
                                                                                                                                         (1, 'weeding', '除草作业', '清除田间杂草，保持作物生长环境', '2024-05-15', '1号稻田', 100.00, 0, '计划除草面积5亩');

-- 农事提醒
INSERT INTO `farm_reminders` (`user_id`, `activity_type`, `title`, `description`, `scheduled_date`, `is_repeating`, `enabled`) VALUES
                                                                                                                                   (1, 'fertilizing', '第二次追肥提醒', '该进行第二次追肥了，建议使用复合肥', '2024-05-15', 0, 1),
                                                                                                                                   (1, 'spraying', '病虫害检查', '定期检查水稻病虫害情况', '2024-05-01', 1, 1),
                                                                                                                                   (1, 'watering', '灌溉提醒', '检查田间水位，适时灌溉', '2024-04-30', 0, 1),
                                                                                                                                   (2, 'fertilizing', '试验田施肥', '试验田需要施用有机肥', '2024-04-20', 0, 1);






