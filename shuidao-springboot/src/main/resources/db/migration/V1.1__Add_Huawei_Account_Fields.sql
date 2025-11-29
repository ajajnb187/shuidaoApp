ALTER TABLE `community_posts`
    ADD COLUMN `detection_result` TEXT NULL COMMENT '检测结果原始文本（AI检测输出的病虫害名称和置信度信息）'
        AFTER `location`;