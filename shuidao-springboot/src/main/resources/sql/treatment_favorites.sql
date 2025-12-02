-- 治疗措施收藏表
CREATE TABLE IF NOT EXISTS `treatment_favorites` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `disease_name` varchar(100) NOT NULL COMMENT '病虫害名称',
  `field_area` decimal(10,2) DEFAULT NULL COMMENT '农田面积（亩）',
  `budget` decimal(10,2) DEFAULT NULL COMMENT '预算（元）',
  `recommended_pesticides` text COMMENT 'AI推荐的农药信息（JSON格式）',
  `combination_advice` text COMMENT '配合使用建议',
  `recommend_summary` text COMMENT '推荐总结',
  `total_cost` decimal(10,2) DEFAULT NULL COMMENT '总成本（元）',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_disease_name` (`disease_name`),
  KEY `idx_create_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='治疗措施收藏表';
