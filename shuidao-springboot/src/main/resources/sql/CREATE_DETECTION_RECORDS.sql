-- ========================================
-- 创建 detection_records 表
-- 执行方式：在 MySQL 客户端或 Navicat 中执行此脚本
-- ========================================

USE aidemo1;

-- 创建新表 detection_records
DROP TABLE IF EXISTS `detection_records`;

CREATE TABLE `detection_records` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `conversation_id` varchar(100) DEFAULT NULL COMMENT '会话ID（用于追踪对话）',
  `image_url` varchar(500) DEFAULT NULL COMMENT '检测图片URL',
  `user_question` text COMMENT '用户提问/检测描述',
  `ai_diagnosis` text NOT NULL COMMENT 'AI完整诊断结果',
  `disease_name` varchar(100) DEFAULT NULL COMMENT '病害名称（从AI结果提取）',
  `disease_type` varchar(100) DEFAULT NULL COMMENT '病害类型（真菌/细菌/病毒等）',
  `severity` varchar(50) DEFAULT NULL COMMENT '严重程度（轻度/中度/重度）',
  `confidence_level` varchar(50) DEFAULT NULL COMMENT '置信度级别（高/中/低）',
  `detect_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '检测时间',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_conversation_id` (`conversation_id`),
  KEY `idx_detect_time` (`detect_time`),
  KEY `idx_disease_name` (`disease_name`),
  CONSTRAINT `fk_detection_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='AI病虫害检测历史记录表';

-- 插入测试数据
INSERT INTO `detection_records` 
  (`user_id`, `conversation_id`, `image_url`, `user_question`, `ai_diagnosis`, `disease_name`, `disease_type`, `severity`, `confidence_level`, `detect_time`) 
VALUES
(1, 'conv_001', '/uploads/rice_1.jpg', '检测到水稻叶片出现褐色斑点，请诊断', 
'根据您提供的症状描述，初步诊断为**稻瘟病**。\n\n**诊断分析：**\n稻瘟病是由真菌引起的水稻主要病害之一。', 
'稻瘟病', '真菌病害', '中度', '高', '2024-10-01 14:30:25'),

(1, 'conv_002', '/uploads/rice_2.jpg', '水稻茎基部有褐色病斑', 
'根据症状描述，初步诊断为**纹枯病**。', 
'纹枯病', '真菌病害', '轻度', '高', '2024-09-30 10:15:40'),

(1, 'conv_003', '/uploads/rice_3.jpg', '请帮我看看这片水稻长势如何', 
'根据您的描述，水稻生长状况良好，未发现明显病虫害症状。', 
'健康', '无病害', '无', '高', '2024-09-28 16:45:10');

SELECT '✅ detection_records 表创建成功！' as status;















