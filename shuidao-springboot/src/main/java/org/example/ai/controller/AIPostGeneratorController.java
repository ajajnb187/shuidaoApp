package org.example.ai.controller;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.PostGenerateRequest;
import org.example.ai.dto.PostGenerateResponse;

import org.example.ai.service.AIPostGeneratorService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;

/**
 * AI帖子生成控制器
 */
@Tag(name = "AI帖子生成", description = "AI智能生成社区帖子标题和内容")
@Slf4j
@RestController
@RequestMapping("/api/ai")
public class AIPostGeneratorController {

    @Autowired
    private AIPostGeneratorService aiPostGeneratorService;

    /**
     * AI生成帖子内容
     * 
     * @param request 生成请求（包含检测结果）
     * @return 生成的标题和多种风格的内容
     */
    @Operation(summary = "AI生成帖子", description = "根据检测结果智能生成帖子标题和内容")
    @PostMapping("/generate-post")
    public ApiResponse<PostGenerateResponse> generatePost(@RequestBody PostGenerateRequest request) {
        log.info("AI生成帖子请求: {}", request);
        
        try {
            PostGenerateResponse response = aiPostGeneratorService.generatePost(request);
            return ApiResponse.success(response);
        } catch (Exception e) {
            log.error("AI生成帖子失败", e);
            return ApiResponse.error("生成失败：" + e.getMessage());
        }
    }
}
