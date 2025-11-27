-- ========================================
-- 为 chat_messages 表添加 image_url 字段
-- 执行方式：在PostgreSQL客户端或Navicat中执行此脚本
-- ========================================

-- 连接到数据库
\c ai_conversation

-- 添加 image_url 字段到 chat_messages 表
ALTER TABLE chat_message
ADD COLUMN IF NOT EXISTS image_url VARCHAR(500);

-- 添加注释
COMMENT ON COLUMN chat_message.image_url IS '检测图片URL（MinIO存储）';

-- 创建索引（可选，如果需要根据image_url查询）
CREATE INDEX IF NOT EXISTS idx_messages_image_url ON chat_messages(image_url) WHERE image_url IS NOT NULL;

-- 查看表结构
\d chat_messages;

-- 验证更新
SELECT column_name, data_type, character_maximum_length, is_nullable
FROM information_schema.columns
WHERE table_name = 'chat_messages' AND table_schema = 'public'
ORDER BY ordinal_position;

SELECT '✅ image_url 字段添加成功！' as status;
