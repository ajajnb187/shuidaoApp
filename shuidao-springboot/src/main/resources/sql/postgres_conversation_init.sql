-- ============================================
-- PostgreSQL数据库初始化脚本
-- 用途：AI会话存储和向量数据库
-- ============================================

-- 创建数据库（如果不存在）
-- 注意：需要使用psql或pgAdmin执行此命令
-- CREATE DATABASE ai_conversation WITH ENCODING 'UTF8';

-- 连接到数据库后执行以下脚本
-- \c ai_conversation

-- ============================================
-- 1. 启用pgvector扩展（用于向量存储）
-- ============================================
CREATE EXTENSION IF NOT EXISTS vector;

-- ============================================
-- 2. 创建会话表
-- ============================================
CREATE TABLE IF NOT EXISTS chat_conversations (
    conversation_id VARCHAR(64) PRIMARY KEY,
    user_id BIGINT NOT NULL,
    title VARCHAR(255) NOT NULL DEFAULT '新对话',
    type VARCHAR(32) NOT NULL DEFAULT 'chat',  -- diagnosis=诊断, chat=普通聊天
    detection_id VARCHAR(64),                  -- 关联的检测ID（可选）
    message_count INTEGER NOT NULL DEFAULT 0,
    last_message TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_active_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    deleted BOOLEAN NOT NULL DEFAULT FALSE
);

-- 创建索引
CREATE INDEX idx_conversations_user_id ON chat_conversations(user_id);
CREATE INDEX idx_conversations_created_at ON chat_conversations(created_at DESC);
CREATE INDEX idx_conversations_last_active ON chat_conversations(last_active_at DESC);
CREATE INDEX idx_conversations_deleted ON chat_conversations(deleted);

-- ============================================
-- 3. 创建消息表
-- ============================================
CREATE TABLE IF NOT EXISTS chat_messages (
    message_id VARCHAR(64) PRIMARY KEY,
    conversation_id VARCHAR(64) NOT NULL REFERENCES chat_conversations(conversation_id) ON DELETE CASCADE,
    message_type VARCHAR(16) NOT NULL,  -- user=用户, ai=AI, system=系统
    content TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    deleted BOOLEAN NOT NULL DEFAULT FALSE
);

-- 创建索引
CREATE INDEX idx_messages_conversation_id ON chat_messages(conversation_id);
CREATE INDEX idx_messages_created_at ON chat_messages(created_at);
CREATE INDEX idx_messages_deleted ON chat_messages(deleted);

-- ============================================
-- 4. 向量存储表（Spring AI自动创建，但可以手动创建）
-- ============================================
-- Spring AI会自动创建此表，这里仅作为参考
-- CREATE TABLE IF NOT EXISTS ai_knowledge_vectors (
--     id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
--     content TEXT,
--     metadata JSON,
--     embedding vector(1536)  -- 1536维向量
-- );

-- ============================================
-- 5. 插入测试数据（可选）
-- ============================================
-- INSERT INTO chat_conversations (conversation_id, user_id, title, type, message_count, last_message)
-- VALUES ('conv_test_001', 1, '测试对话', 'chat', 2, '你好，我是AI助手');

-- INSERT INTO chat_messages (message_id, conversation_id, message_type, content)
-- VALUES 
--     ('msg_test_001', 'conv_test_001', 'user', '你好'),
--     ('msg_test_002', 'conv_test_001', 'ai', '你好，我是AI助手，有什么可以帮助你的吗？');

-- ============================================
-- 6. 查询统计
-- ============================================
-- 查看会话数量
-- SELECT COUNT(*) FROM chat_conversations WHERE deleted = FALSE;

-- 查看消息数量
-- SELECT COUNT(*) FROM chat_messages WHERE deleted = FALSE;

-- 查看向量数量
-- SELECT COUNT(*) FROM ai_knowledge_vectors;

DROP TABLE IF EXISTS ai_knowledge_vectors;

-- 2. 重新创建表（1024维）
CREATE TABLE ai_knowledge_vectors (
                                      id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
                                      content text,
                                      metadata jsonb,
                                      embedding vector(1024)  -- 修改为1024维
);

-- 3. 创建HNSW索引
CREATE INDEX ON ai_knowledge_vectors
    USING hnsw (embedding vector_cosine_ops);