-- ========================================
-- 修复 ai_diagnosis 字段约束
-- 允许该字段为 NULL，因为检测记录保存时AI诊断还未生成
-- ========================================

USE aidemo1;

-- 修改 ai_diagnosis 字段，允许为 NULL
ALTER TABLE `detection_records` 
MODIFY COLUMN `ai_diagnosis` text NULL COMMENT 'AI完整诊断结果（可为空，后续AI诊断时更新）';

SELECT '✅ ai_diagnosis 字段修复完成！现在允许为 NULL' as status;
