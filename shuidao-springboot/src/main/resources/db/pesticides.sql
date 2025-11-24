-- 农药信息表
CREATE TABLE IF NOT EXISTS `pesticides` (
    `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '农药ID',
    `name` VARCHAR(100) NOT NULL COMMENT '农药名称',
    `type` VARCHAR(50) DEFAULT NULL COMMENT '农药类型：杀虫剂、杀菌剂、除草剂、植物生长调节剂',
    `ingredient` VARCHAR(200) DEFAULT NULL COMMENT '主要成分',
    `target_pests` TEXT DEFAULT NULL COMMENT '适用病虫害（多个用逗号分隔）',
    `unit_price` DECIMAL(10,2) NOT NULL COMMENT '单价（元）',
    `specification` VARCHAR(50) DEFAULT NULL COMMENT '规格（如500ml、1kg等）',
    `dosage` VARCHAR(100) DEFAULT NULL COMMENT '用法用量（每亩用量）',
    `usage_method` VARCHAR(100) DEFAULT NULL COMMENT '使用方法（喷雾、灌根等）',
    `safety_interval` INT DEFAULT NULL COMMENT '安全间隔期（天）',
    `manufacturer` VARCHAR(200) DEFAULT NULL COMMENT '厂家',
    `description` TEXT DEFAULT NULL COMMENT '农药描述',
    `precautions` TEXT DEFAULT NULL COMMENT '注意事项',
    `recommended` TINYINT DEFAULT 1 COMMENT '是否推荐：1推荐，0不推荐',
    `in_stock` TINYINT DEFAULT 1 COMMENT '库存状态：1有货，0缺货',
    `create_time` TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    `update_time` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    PRIMARY KEY (`id`),
    INDEX `idx_name` (`name`),
    INDEX `idx_type` (`type`),
    INDEX `idx_recommended` (`recommended`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='农药信息表';

-- 插入示例数据
INSERT INTO `pesticides` (`name`, `type`, `ingredient`, `target_pests`, `unit_price`, `specification`, `dosage`, `usage_method`, `safety_interval`, `manufacturer`, `description`, `precautions`, `recommended`, `in_stock`) VALUES
('稻瘟灵可湿性粉剂', '杀菌剂', '三环唑', '稻瘟病,稻曲病', 28.00, '500g', '75-100g/亩', '喷雾', 14, '江苏农药厂', '预防和治疗水稻稻瘟病的高效杀菌剂，对稻曲病也有较好防效', '施药时佩戴防护用具，避免接触皮肤和眼睛', 1, 1),
('氯虫苯甲酰胺', '杀虫剂', '氯虫苯甲酰胺', '二化螟,三化螟,稻纵卷叶螟', 45.00, '200ml', '10-15ml/亩', '喷雾', 21, '美国杜邦', '新型酰胺类杀虫剂，对鳞翅目害虫特效', '高温时段避免施药，注意防护', 1, 1),
('噻虫嗪', '杀虫剂', '噻虫嗪', '稻飞虱,稻蓟马', 32.00, '250g', '5-8g/亩', '喷雾', 14, '瑞士先正达', '新烟碱类杀虫剂，对刺吸式口器害虫效果显著', '对蜜蜂有毒，花期禁用', 1, 1),
('吡蚜酮', '杀虫剂', '吡蚜酮', '褐飞虱,白背飞虱', 38.00, '200g', '20-30g/亩', '喷雾', 15, '日本农药株式会社', '对飞虱类害虫有特效，持效期长', '避免在风大时施药', 1, 1),
('苯醚甲环唑', '杀菌剂', '苯醚甲环唑', '纹枯病,稻曲病', 52.00, '300ml', '30-40ml/亩', '喷雾', 21, '德国拜耳', '三唑类杀菌剂，对多种真菌病害有效', '不可与碱性农药混用', 1, 1),
('己唑醇', '杀菌剂', '己唑醇', '稻瘟病,纹枯病', 36.00, '400ml', '40-50ml/亩', '喷雾', 14, '中国农药公司', '广谱性杀菌剂，兼具保护和治疗作用', '孕妇及过敏体质者避免接触', 1, 1),
('丁草胺', '除草剂', '丁草胺', '稗草,千金子,牛毛毡', 24.00, '1000ml', '150-200ml/亩', '毒土法', 0, '江苏快达', '封闭式除草剂，播后苗前使用效果最佳', '施药后保持田间湿润', 1, 1),
('双草醚', '除草剂', '双草醚', '稗草,马唐,鸭舌草', 42.00, '500ml', '20-30ml/亩', '喷雾', 0, '陕西美邦', '茎叶处理除草剂，对多种禾本科及阔叶杂草有效', '水稻3叶期后使用', 1, 1),
('甲维盐', '杀虫剂', '甲氨基阿维菌素苯甲酸盐', '稻纵卷叶螟,二化螟', 55.00, '100ml', '8-10ml/亩', '喷雾', 14, '河北威远', '生物源杀虫剂，对鳞翅目害虫特效', '对鱼类高毒，远离水源', 1, 1),
('三环唑', '杀菌剂', '三环唑', '稻瘟病', 26.00, '600g', '100-120g/亩', '喷雾', 21, '湖南化工', '内吸性杀菌剂，预防稻瘟病效果好', '分蘖末期至孕穗期施用', 1, 1),
('吡虫啉', '杀虫剂', '吡虫啉', '稻飞虱,蚜虫', 28.00, '200g', '10-15g/亩', '喷雾', 14, '江苏克胜', '烟碱类杀虫剂，对刺吸式害虫效果好', '避免在高温时段施药', 1, 1),
('井冈霉素', '杀菌剂', '井冈霉素', '纹枯病,稻曲病', 18.00, '500g', '150-200g/亩', '喷雾', 7, '浙江钱江', '生物源杀菌剂，环保安全', '可与多数农药混用', 1, 1);


-- 修改 ai_diagnosis 字段，允许为 NULL
ALTER TABLE `detection_records`
    MODIFY COLUMN `ai_diagnosis` text NULL COMMENT 'AI完整诊断结果（可为空，后续AI诊断时更新）';

SELECT '✅ ai_diagnosis 字段修复完成！现在允许为 NULL' as status;
