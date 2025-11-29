# 数据库迁移说明 - 社区帖子添加检测结果字段

## 迁移日期
2025-11-28

## 变更说明
为支持从检测页面分享检测结果到社区功能，需要在 `community_posts` 表中添加 `detection_result` 字段。

## SQL 迁移脚本

### MySQL 5.7.0+

```sql
-- 添加检测结果字段
ALTER TABLE `community_posts` 
ADD COLUMN `detection_result` TEXT NULL COMMENT '检测结果原始文本（AI检测输出的病虫害名称和置信度信息）' 
AFTER `location`;

-- 查看表结构确认
DESC `community_posts`;
```

## 字段说明

| 字段名 | 类型 | 是否可空 | 默认值 | 说明 |
|--------|------|----------|--------|------|
| detection_result | TEXT | YES | NULL | 检测结果原始文本，存储从检测页面分享过来的AI病虫害检测信息（病害名称和置信度） |

## 使用场景

1. 用户在检测页面完成病虫害检测后，点击图片右下角的分享按钮
2. 系统自动携带检测图片URL和检测结果跳转到社区Tab
3. 自动打开发布框，预填充标题、内容、图片和检测结果
4. 用户可修改后发布，检测结果存储在 `detection_result` 字段中

## 数据格式示例

```json
{
  "diseases": ["稻瘟病（疑似）", "纹枯病（疑似）"],
  "detectionId": "det_20251128_001",
  "confidence": ["74.8%", "65.2%"]
}
```

## 回滚脚本

如需回滚此次变更：

```sql
-- 删除检测结果字段
ALTER TABLE `community_posts` 
DROP COLUMN `detection_result`;
```

## 注意事项

1. 执行前请先备份数据库
2. 建议在非高峰期执行迁移
3. 字段可为空，不影响现有数据
4. 前端已实现相应功能，后端实体类已更新

## 相关代码变更

- 后端实体: `org.example.ai.entity.CommunityPost`
- 前端模型: `CommunityModel.ets`
- 前端页面: `Detection.ets`, `Community.ets`
