package org.example.ai.dto;

import java.util.List;

import lombok.Data;

/**
 * AI生成帖子响应DTO
 */
@Data
public class PostGenerateResponse {
    
    /**
     * 推荐的帖子类型
     */
    private String recommendedType;
    
    /**
     * 生成的标题
     */
    private String title;
    
    /**
     * 多种风格的内容选项
     */
    private List<ContentOption> contentOptions;
    
    /**
     * 内容选项
     */
    @Data
    public static class ContentOption {
        /**
         * 风格名称
         */
        private String style;
        
        /**
         * 风格描述
         */
        private String styleDescription;
        
        /**
         * 生成的内容
         */
        private String content;
    }
}
