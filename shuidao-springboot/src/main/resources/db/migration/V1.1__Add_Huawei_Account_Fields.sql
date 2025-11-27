-- 为sys_user表添加华为账号登录字段
-- 执行时间: 2024年

-- 添加华为账号OpenID字段
ALTER TABLE sys_user ADD COLUMN huawei_open_id VARCHAR(255) NULL COMMENT '华为账号OpenID';

-- 添加华为账号UnionID字段
ALTER TABLE sys_user ADD COLUMN huawei_union_id VARCHAR(255) NULL COMMENT '华为账号UnionID';

-- 为OpenID添加唯一索引（防止重复绑定）
CREATE UNIQUE INDEX idx_huawei_open_id ON sys_user(huawei_open_id);

-- 为UnionID添加索引
CREATE INDEX idx_huawei_union_id ON sys_user(huawei_union_id);
