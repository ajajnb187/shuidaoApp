-- 社区功能数据库设计
USE `aidemo1`;

-- 社区帖子表
DROP TABLE IF EXISTS `community_posts`;
CREATE TABLE `community_posts` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '帖子ID',
  `user_id` bigint NOT NULL COMMENT '发布用户ID',
  `type` varchar(20) NOT NULL COMMENT '帖子类型：experience经验分享,question问题求助,discussion讨论,news资讯',
  `title` varchar(200) NOT NULL COMMENT '帖子标题',
  `content` text NOT NULL COMMENT '帖子内容',
  `images` json DEFAULT NULL COMMENT '图片URL列表（JSON数组）',
  `tags` json DEFAULT NULL COMMENT '标签列表（JSON数组）',
  `location` varchar(200) DEFAULT NULL COMMENT '发布地点',
  `likes_count` int DEFAULT 0 COMMENT '点赞数',
  `comments_count` int DEFAULT 0 COMMENT '评论数（前端维护）',
  `views_count` int DEFAULT 0 COMMENT '浏览量',
  `status` tinyint DEFAULT 1 COMMENT '状态：1正常，0隐藏，-1删除',
  `is_featured` tinyint DEFAULT 0 COMMENT '是否精华：1是，0否',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_type` (`type`),
  KEY `idx_status` (`status`),
  KEY `idx_create_time` (`create_time`),
  KEY `idx_likes_count` (`likes_count`),
  CONSTRAINT `fk_community_posts_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='社区帖子表';

-- 社区点赞表
DROP TABLE IF EXISTS `community_likes`;
CREATE TABLE `community_likes` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '点赞ID',
  `user_id` bigint NOT NULL COMMENT '点赞用户ID',
  `post_id` bigint NOT NULL COMMENT '帖子ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '点赞时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_post` (`user_id`, `post_id`),
  KEY `idx_post_id` (`post_id`),
  CONSTRAINT `fk_community_likes_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_community_likes_post_id` FOREIGN KEY (`post_id`) REFERENCES `community_posts` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='社区点赞表';

-- 社区收藏表
DROP TABLE IF EXISTS `community_bookmarks`;
CREATE TABLE `community_bookmarks` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '收藏ID',
  `user_id` bigint NOT NULL COMMENT '收藏用户ID',
  `post_id` bigint NOT NULL COMMENT '帖子ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '收藏时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_post` (`user_id`, `post_id`),
  KEY `idx_post_id` (`post_id`),
  CONSTRAINT `fk_community_bookmarks_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_community_bookmarks_post_id` FOREIGN KEY (`post_id`) REFERENCES `community_posts` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='社区收藏表';

-- 社区话题标签表（用于板块管理）
DROP TABLE IF EXISTS `community_topics`;
CREATE TABLE `community_topics` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '话题ID',
  `name` varchar(50) NOT NULL COMMENT '话题名称',
  `description` varchar(200) DEFAULT NULL COMMENT '话题描述',
  `color` varchar(10) DEFAULT '#1976D2' COMMENT '话题颜色',
  `post_count` int DEFAULT 0 COMMENT '帖子数量',
  `follower_count` int DEFAULT 0 COMMENT '关注数量',
  `status` tinyint DEFAULT 1 COMMENT '状态：1正常，0禁用',
  `sort_order` int DEFAULT 0 COMMENT '排序顺序',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_name` (`name`),
  KEY `idx_status` (`status`),
  KEY `idx_sort_order` (`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='社区话题标签表';

-- 用户社区活跃度统计表
DROP TABLE IF EXISTS `user_community_stats`;
CREATE TABLE `user_community_stats` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '统计ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `posts_count` int DEFAULT 0 COMMENT '发帖数量',
  `likes_received` int DEFAULT 0 COMMENT '获得点赞数',
  `likes_given` int DEFAULT 0 COMMENT '给出点赞数',
  `bookmarks_count` int DEFAULT 0 COMMENT '收藏数量',
  `views_received` int DEFAULT 0 COMMENT '获得浏览量',
  `last_post_time` datetime DEFAULT NULL COMMENT '最后发帖时间',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_id` (`user_id`),
  CONSTRAINT `fk_user_community_stats_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户社区活跃度统计表';

-- 社区评论表
DROP TABLE IF EXISTS `community_comments`;
CREATE TABLE `community_comments` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '评论ID',
  `post_id` bigint NOT NULL COMMENT '帖子ID',
  `user_id` bigint NOT NULL COMMENT '评论用户ID',
  `parent_id` bigint DEFAULT NULL COMMENT '父评论ID（回复评论时使用）',
  `content` text NOT NULL COMMENT '评论内容',
  `likes_count` int DEFAULT 0 COMMENT '点赞数',
  `status` tinyint DEFAULT 1 COMMENT '状态：1正常，0隐藏，-1删除',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '评论时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_post_id` (`post_id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_parent_id` (`parent_id`),
  KEY `idx_create_time` (`create_time`),
  CONSTRAINT `fk_community_comments_post_id` FOREIGN KEY (`post_id`) REFERENCES `community_posts` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_community_comments_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='社区评论表';

-- 社区评论点赞表
DROP TABLE IF EXISTS `community_comment_likes`;
CREATE TABLE `community_comment_likes` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '点赞ID',
  `user_id` bigint NOT NULL COMMENT '点赞用户ID',
  `comment_id` bigint NOT NULL COMMENT '评论ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '点赞时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_comment` (`user_id`, `comment_id`),
  KEY `idx_comment_id` (`comment_id`),
  CONSTRAINT `fk_community_comment_likes_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_community_comment_likes_comment_id` FOREIGN KEY (`comment_id`) REFERENCES `community_comments` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='社区评论点赞表';

-- 插入测试数据

-- 话题标签
INSERT INTO `community_topics` (`name`, `description`, `color`, `post_count`, `sort_order`) VALUES
('水稻种植', '水稻种植相关经验和技术交流', '#4CAF50', 0, 1),
('病虫害防治', '农作物病虫害防治方法和案例分享', '#FF5722', 0, 2),
('施肥技术', '肥料使用和施肥技术讨论', '#2196F3', 0, 3),
('农机使用', '农业机械使用维护经验分享', '#FF9800', 0, 4),
('市场行情', '农产品市场价格和销售经验', '#9C27B0', 0, 5),
('政策解读', '农业政策和补贴政策解读', '#795548', 0, 6);

-- 社区帖子测试数据
INSERT INTO `community_posts` (`user_id`, `type`, `title`, `content`, `tags`, `location`, `likes_count`, `comments_count`, `views_count`) VALUES
(1, 'experience', '水稻高产种植技术分享', '经过多年实践，我总结了一套水稻高产种植技术。首先是品种选择，要选择适合当地气候的优质品种；其次是田间管理，要做好水肥管理和病虫害防治；最后是收获时机的把握，适时收获能确保品质和产量。详细方法如下：\n\n1. 播种前准备：选择饱满种子，进行浸种催芽\n2. 田间管理：合理密植，科学施肥\n3. 病虫害防治：预防为主，综合防治\n4. 水分管理：浅水勤灌，适时烤田', '["水稻种植", "高产技术", "田间管理"]', '湖南省长沙市', 25, 8, 156),
(2, 'question', '水稻叶片发黄是什么原因？', '最近发现我家稻田里的水稻叶片开始发黄，主要集中在下部叶片。请问这是什么原因造成的？是缺肥还是有病害？该如何处理？\n\n现状描述：\n- 发黄从下部叶片开始\n- 叶片边缘有些褐色斑点\n- 植株生长缓慢\n- 田间积水较多\n\n希望有经验的朋友给点建议，谢谢！', '["病害诊断", "叶片发黄", "求助"]', '江西省南昌市', 12, 15, 89),
(1, 'discussion', '有机肥与化肥搭配使用的心得', '关于肥料使用，我想和大家分享一下有机肥和化肥搭配使用的经验。单纯使用化肥虽然见效快，但长期使用会导致土壤板结；而单纯使用有机肥，肥效又不够快。\n\n我的搭配方案：\n- 基肥：以有机肥为主，配合少量复合肥\n- 追肥：根据生长期需要，适量使用速效肥\n- 比例：有机肥70%，化肥30%\n\n这样既保证了营养供应，又维护了土壤健康。大家觉得这个比例合理吗？', '["施肥技术", "有机肥", "化肥搭配"]', '湖南省株洲市', 18, 12, 134),
(3, 'news', '2024年农业补贴政策解读', '根据最新发布的政策文件，2024年农业补贴政策有以下几个重要变化：\n\n1. 种粮补贴标准提高\n- 每亩补贴从120元提高到150元\n- 优质稻额外补贴50元/亩\n\n2. 新增绿色种植补贴\n- 使用生物农药补贴200元/亩\n- 测土配方施肥补贴100元/亩\n\n3. 农机购置补贴\n- 补贴比例提高到40%\n- 新增智能农机补贴项目\n\n具体申请流程和注意事项，建议大家关注当地农业部门通知。', '["政策解读", "农业补贴", "2024年"]', '北京市', 32, 25, 278);

-- 点赞测试数据
INSERT INTO `community_likes` (`user_id`, `post_id`) VALUES
(2, 1), (3, 1), (1, 2), (3, 2), (2, 3), (1, 4), (2, 4);

-- 收藏测试数据
INSERT INTO `community_bookmarks` (`user_id`, `post_id`) VALUES
(2, 1), (3, 1), (1, 4), (2, 4);

-- 用户社区统计数据
INSERT INTO `user_community_stats` (`user_id`, `posts_count`, `likes_received`, `likes_given`, `bookmarks_count`, `views_received`, `last_post_time`) VALUES
(1, 2, 37, 2, 1, 290, '2024-03-20 10:00:00'),
(2, 1, 12, 3, 2, 89, '2024-03-19 14:30:00'),
(3, 1, 32, 2, 1, 278, '2024-03-18 09:15:00');


