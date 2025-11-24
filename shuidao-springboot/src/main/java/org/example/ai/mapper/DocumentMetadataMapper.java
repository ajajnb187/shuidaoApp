package org.example.ai.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.example.ai.entity.DocumentMetadata;

/**
 * 文档元数据Mapper接口
 */
@Mapper
public interface DocumentMetadataMapper extends BaseMapper<DocumentMetadata> {
}
