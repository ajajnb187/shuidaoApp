-- 修复 avatar 字段长度不足的问题
-- MinIO 预签名 URL 长度通常超过 255 字符

USE `aidemo1`;

-- 修改 avatar 字段长度从 255 增加到 500
ALTER TABLE `sys_user` 
MODIFY COLUMN `avatar` varchar(500) DEFAULT NULL COMMENT '头像URL';

-- 验证修改
SHOW FULL COLUMNS FROM `sys_user` WHERE Field = 'avatar';
