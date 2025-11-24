package org.example.ai.service.impl;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.example.ai.entity.Pesticide;
import org.example.ai.mapper.PesticideMapper;
import org.example.ai.service.PesticideService;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.model.ChatResponse;
import org.springframework.ai.tool.ToolCallbackProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;

/**
 * 农药信息Service实现类
 */
@Slf4j
@Service
public class PesticideServiceImpl extends ServiceImpl<PesticideMapper, Pesticide> implements PesticideService {

    /**
     * 农药智能推荐专用系统提示词
     */
    private static final String PESTICIDE_RECOMMEND_SYSTEM_PROMPT = 
            "你是一位资深的水稻病虫害防治和农药应用专家。\n\n" +
            
            "## 你的专业工具\n" +
            "你拥有以下数据库查询工具来辅助推荐：\n\n" +
            
            "1. **searchPesticidesByDisease** - 搜索针对特定病虫害的农药\n" +
            "2. **calculatePesticideCost** - 计算农药在指定面积下的使用成本\n" +
            "3. **getPesticideDetails** - 获取农药的详细信息\n\n" +
            
            "## 推荐流程\n" +
            "① 使用工具查询数据库中针对该病虫害的农药\n" +
            "② 对每种农药计算实际使用成本\n" +
            "③ 根据预算筛选合适的选项\n" +
            "④ 综合分析防治效果、安全性、成本，推荐2-3种最佳方案\n\n" +
            
            "## 输出格式要求（重要！）\n" +
            "你必须按照以下JSON格式返回推荐结果：\n\n" +
            "{\n" +
            "  \"pesticides\": [\n" +
            "    {\n" +
            "      \"pesticideId\": 农药ID,\n" +
            "      \"name\": \"农药名称\",\n" +
            "      \"reason\": \"推荐理由（简洁说明防治效果）\",\n" +
            "      \"usage\": \"使用方法（用量、使用时期）\",\n" +
            "      \"costPerMu\": 每亩成本,\n" +
            "      \"totalCost\": 总成本,\n" +
            "      \"safetyNote\": \"安全注意事项\"\n" +
            "    }\n" +
            "  ],\n" +
            "  \"combination\": \"如果多个农药可配合使用，说明配合方案\",\n" +
            "  \"summary\": \"总结推荐方案的优势\"\n" +
            "}\n\n" +
            
            "## 重要原则\n" +
            "- 优先推荐高效、低毒、环保的农药\n" +
            "- 控制在预算范围内\n" +
            "- 如果预算充足，可以推荐2-3种农药配合使用\n" +
            "- 确保返回的是有效的JSON格式";

    @Autowired
    private PesticideMapper pesticideMapper;

    /**
     * 注入对话专用ChatClient（用于AI智能推荐）
     */
    @Autowired
    @Qualifier("conversationChatClient")
    private ChatClient chatClient;

    /**
     * 注入工具回调提供者（包含PesticideDatabaseTool）
     */
    @Resource
    private ToolCallbackProvider toolCallbackProvider;

    @Override
    public Page<Pesticide> getPesticideList(int current, int size, String keyword, String type) {
        log.info("🔍 分页查询参数 - current: {}, size: {}, keyword: {}, type: {}", current, size, keyword, type);
        
        Page<Pesticide> page = new Page<>(current, size);
        log.info("📄 创建分页对象 - 当前页: {}, 每页大小: {}", page.getCurrent(), page.getSize());
        
        // 构建查询条件
        com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<Pesticide> queryWrapper = 
            new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<>();
        
        // 按类型筛选
        if (type != null && !type.trim().isEmpty()) {
            queryWrapper.eq("type", type);
            log.info("按类型筛选: {}", type);
        }
        
        // 按关键词搜索
        if (keyword != null && !keyword.trim().isEmpty()) {
            queryWrapper.and(wrapper -> wrapper
                .like("name", keyword)
                .or()
                .like("target_pests", keyword)
                .or()
                .like("ingredient", keyword)
            );
            log.info("按关键词搜索: {}", keyword);
        }
        
        // 执行查询（使用baseMapper确保分页插件生效）
        page = baseMapper.selectPage(page, queryWrapper);
        
        log.info("📊 查询后分页信息:");
        log.info("   - page.getCurrent() = {}", page.getCurrent());
        log.info("   - page.getSize() = {}", page.getSize());
        log.info("   - page.getTotal() = {}", page.getTotal());
        log.info("   - page.getRecords().size() = {}", page.getRecords().size());
        log.info("   - page.getPages() = {}", page.getPages());
        
        // 修正total（如果MyBatis-Plus的count查询返回0但实际有数据）
        long actualTotal = page.getTotal();
        if (actualTotal == 0 && !page.getRecords().isEmpty()) {
            log.warn("⚠️ count查询返回0，但实际查到了{}条记录！手动修正total值", page.getRecords().size());
            long manualCount = this.count(queryWrapper);
            actualTotal = manualCount > 0 ? manualCount : page.getRecords().size();
            // 创建新的Page对象，设置正确的total
            Page<Pesticide> correctedPage = new Page<>(page.getCurrent(), page.getSize(), actualTotal);
            correctedPage.setRecords(page.getRecords());
            page = correctedPage;
        }
        
        log.info("✅ 最终返回: 当前页={}, 每页大小={}, 总记录数={}, 实际返回记录数={}", 
            page.getCurrent(), page.getSize(), page.getTotal(), page.getRecords().size());
        return page;
    }

    @Override
    public Map<String, Object> getStatistics() {
        Map<String, Object> stats = new HashMap<>();
        
        // 统计总数
        long total = this.count();
        stats.put("total", total);
        
        // 统计杀虫剂数量
        long insecticideCount = this.count(
            new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<Pesticide>()
                .eq("type", "杀虫剂")
        );
        stats.put("insecticideCount", insecticideCount);
        
        // 统计杀菌剂数量
        long fungicideCount = this.count(
            new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<Pesticide>()
                .eq("type", "杀菌剂")
        );
        stats.put("fungicideCount", fungicideCount);
        
        // 统计除草剂数量
        long herbicideCount = this.count(
            new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<Pesticide>()
                .eq("type", "除草剂")
        );
        stats.put("herbicideCount", herbicideCount);
        
        log.info("农药统计: 总数={}, 杀虫剂={}, 杀菌剂={}, 除草剂={}", 
                 total, insecticideCount, fungicideCount, herbicideCount);
        
        return stats;
    }

    @Override
    public List<Pesticide> findByTargetPest(String pestName) {
        return pesticideMapper.findByTargetPest(pestName);
    }

    @Override
    public Map<String, Object> aiRecommendPesticides(String diseaseOrPest, BigDecimal fieldArea, BigDecimal budget) {
        log.info("🤖 AI智能推荐农药 - 病虫害: {}, 面积: {}亩, 预算: {}元", diseaseOrPest, fieldArea, budget);
        
        Map<String, Object> result = new HashMap<>();
        
        try {
            // 构建简洁的用户消息
            String userMessage = buildUserMessage(diseaseOrPest, fieldArea, budget);
            
            log.info("📤 发送AI请求: {}", userMessage);
            
            // 调用AI，AI会自动使用tool-mcp中的PesticideDatabaseTool
            ChatResponse chatResponse = chatClient
                    .prompt()
                    .system(PESTICIDE_RECOMMEND_SYSTEM_PROMPT)
                    .user(userMessage)
                    .toolCallbacks(toolCallbackProvider)
                    .call()
                    .chatResponse();
            
            String aiResponse = chatResponse.getResult().getOutput().getText();
            
            log.info("✅ AI响应完成，响应长度: {} 字符", aiResponse.length());
            log.info("AI原始响应: {}", aiResponse);
            
            // 解析JSON响应
            List<Map<String, Object>> pesticides = parseAIRecommendation(aiResponse);
            
            result.put("success", true);
            result.put("pesticides", pesticides);
            result.put("combination", extractField(aiResponse, "combination"));
            result.put("summary", extractField(aiResponse, "summary"));
            result.put("diseaseOrPest", diseaseOrPest);
            result.put("fieldArea", fieldArea);
            result.put("budget", budget);
            
        } catch (Exception e) {
            log.error("❌ AI推荐农药失败", e);
            result.put("success", false);
            result.put("message", "AI推荐失败: " + e.getMessage());
            result.put("error", e.getClass().getSimpleName());
        }
        
        return result;
    }
    
    /**
     * 解析AI推荐的JSON响应
     */
    private List<Map<String, Object>> parseAIRecommendation(String aiResponse) {
        List<Map<String, Object>> result = new ArrayList<>();
        
        try {
            // 提取JSON部分（AI可能返回文本+JSON）
            String jsonString = extractJSON(aiResponse);
            
            if (jsonString == null) {
                log.warn("未找到有效JSON，尝试解析文本格式");
                return result;
            }
            
            ObjectMapper mapper = new ObjectMapper();
            JsonNode rootNode = mapper.readTree(jsonString);
            JsonNode pesticidesNode = rootNode.get("pesticides");
            
            if (pesticidesNode != null && pesticidesNode.isArray()) {
                for (JsonNode pesticideNode : pesticidesNode) {
                    Map<String, Object> pesticideInfo = new HashMap<>();
                    
                    Long pesticideId = pesticideNode.get("pesticideId").asLong();
                    pesticideInfo.put("pesticideId", pesticideId);
                    pesticideInfo.put("name", pesticideNode.get("name").asText());
                    pesticideInfo.put("reason", pesticideNode.get("reason").asText());
                    pesticideInfo.put("usage", pesticideNode.get("usage").asText());
                    pesticideInfo.put("costPerMu", pesticideNode.get("costPerMu").asDouble());
                    pesticideInfo.put("totalCost", pesticideNode.get("totalCost").asDouble());
                    pesticideInfo.put("safetyNote", pesticideNode.get("safetyNote").asText());
                    
                    // 查询完整的农药信息
                    Pesticide pesticide = pesticideMapper.selectById(pesticideId);
                    if (pesticide != null) {
                        pesticideInfo.put("type", pesticide.getType());
                        pesticideInfo.put("ingredient", pesticide.getIngredient());
                        pesticideInfo.put("targetPests", pesticide.getTargetPests());
                        pesticideInfo.put("unitPrice", pesticide.getUnitPrice());
                        pesticideInfo.put("specification", pesticide.getSpecification());
                        pesticideInfo.put("dosage", pesticide.getDosage());
                        pesticideInfo.put("usageMethod", pesticide.getUsageMethod());
                        pesticideInfo.put("safetyInterval", pesticide.getSafetyInterval());
                        pesticideInfo.put("manufacturer", pesticide.getManufacturer());
                        pesticideInfo.put("description", pesticide.getDescription());
                        pesticideInfo.put("precautions", pesticide.getPrecautions());
                    }
                    
                    result.add(pesticideInfo);
                }
            }
            
        } catch (Exception e) {
            log.error("解析AI响应JSON失败", e);
        }
        
        return result;
    }
    
    /**
     * 从AI响应中提取JSON字符串
     */
    private String extractJSON(String text) {
        // 尝试匹配JSON代码块
        Pattern codeBlockPattern = Pattern.compile("```json\\s*([\\s\\S]*?)```", Pattern.CASE_INSENSITIVE);
        Matcher matcher = codeBlockPattern.matcher(text);
        if (matcher.find()) {
            return matcher.group(1).trim();
        }
        
        // 尝试匹配纯JSON（以{开始，以}结束）
        Pattern jsonPattern = Pattern.compile("\\{[\\s\\S]*\\}", Pattern.MULTILINE);
        matcher = jsonPattern.matcher(text);
        if (matcher.find()) {
            return matcher.group(0);
        }
        
        return null;
    }
    
    /**
     * 从JSON响应中提取字段
     */
    private String extractField(String aiResponse, String fieldName) {
        try {
            String jsonString = extractJSON(aiResponse);
            if (jsonString != null) {
                ObjectMapper mapper = new ObjectMapper();
                JsonNode rootNode = mapper.readTree(jsonString);
                JsonNode fieldNode = rootNode.get(fieldName);
                if (fieldNode != null) {
                    return fieldNode.asText();
                }
            }
        } catch (Exception e) {
            log.warn("提取字段{}失败", fieldName, e);
        }
        return "";
    }

    /**
     * AI智能推荐农药（异步版本，支持中断）
     */
    @Override
    @Async
    public CompletableFuture<Map<String, Object>> aiRecommendPesticidesAsync(String diseaseOrPest, BigDecimal fieldArea, BigDecimal budget) {
        return CompletableFuture.supplyAsync(() -> {
            log.info("🚀 异步AI推荐任务开始 - 病虫害: {}, 面积: {}亩, 预算: {}元", diseaseOrPest, fieldArea, budget);
            
            Map<String, Object> result = new HashMap<>();
            
            try {
                // 检查线程是否被中断
                if (Thread.currentThread().isInterrupted()) {
                    log.warn("⚠️ AI推荐任务在开始前被中断");
                    throw new InterruptedException("任务已被取消");
                }
                
                // 构建简洁的用户消息
                String userMessage = buildUserMessage(diseaseOrPest, fieldArea, budget);
                log.info("📤 发送AI请求: {}", userMessage);
                
                // 再次检查中断状态
                if (Thread.currentThread().isInterrupted()) {
                    log.warn("⚠️ AI推荐任务在发送请求前被中断");
                    throw new InterruptedException("任务已被取消");
                }
                
                // 调用AI，AI会自动使用tool-mcp中的PesticideDatabaseTool
                ChatResponse chatResponse = chatClient
                        .prompt()
                        .system(PESTICIDE_RECOMMEND_SYSTEM_PROMPT)
                        .user(userMessage)
                        .toolCallbacks(toolCallbackProvider)
                        .call()
                        .chatResponse();
                
                // AI调用完成后检查中断状态
                if (Thread.currentThread().isInterrupted()) {
                    log.warn("⚠️ AI推荐任务在AI响应后被中断");
                    throw new InterruptedException("任务已被取消");
                }
                
                String aiResponse = chatResponse.getResult().getOutput().getText();
                log.info("✅ 异步AI响应完成，响应长度: {} 字符", aiResponse.length());
                log.info("AI原始响应: {}", aiResponse);
                
                // 解析JSON响应
                List<Map<String, Object>> pesticides = parseAIRecommendation(aiResponse);
                
                result.put("success", true);
                result.put("pesticides", pesticides);
                result.put("combination", extractField(aiResponse, "combination"));
                result.put("summary", extractField(aiResponse, "summary"));
                result.put("diseaseOrPest", diseaseOrPest);
                result.put("fieldArea", fieldArea);
                result.put("budget", budget);
                
            } catch (InterruptedException e) {
                log.warn("🛑 AI推荐任务被中断: {}", e.getMessage());
                result.put("success", false);
                result.put("message", "任务已取消");
                result.put("cancelled", true);
                Thread.currentThread().interrupt(); // 恢复中断状态
            } catch (Exception e) {
                log.error("❌ 异步AI推荐失败", e);
                result.put("success", false);
                result.put("message", "AI推荐失败: " + e.getMessage());
                result.put("error", e.getClass().getSimpleName());
            }
            
            return result;
        });
    }

    /**
     * 构建简洁的用户消息
     */
    private String buildUserMessage(String diseaseOrPest, BigDecimal fieldArea, BigDecimal budget) {
        StringBuilder msg = new StringBuilder();
        msg.append("我的水稻田出现了").append(diseaseOrPest).append("，");
        msg.append("田地面积").append(fieldArea).append("亩");
        
        if (budget != null && budget.compareTo(BigDecimal.ZERO) > 0) {
            msg.append("，预算").append(budget).append("元");
        }
        
        msg.append("。请帮我推荐合适的农药方案。");
        
        return msg.toString();
    }

    @Override
    public Map<String, Object> calculateCost(Long pesticideId, BigDecimal fieldArea) {
        Map<String, Object> costInfo = new HashMap<>();
        
        Pesticide pesticide = this.getById(pesticideId);
        if (pesticide == null) {
            costInfo.put("error", "农药不存在");
            return costInfo;
        }
        
        // 解析用法用量（假设格式为 "50-100ml/亩" 或 "0.5kg/亩"）
        String dosage = pesticide.getDosage();
        BigDecimal dosagePerMu = parseDosage(dosage);
        
        // 计算总用量
        BigDecimal totalDosage = dosagePerMu.multiply(fieldArea);
        
        // 解析规格（假设格式为 "500ml" 或 "1kg"）
        BigDecimal specValue = parseSpecification(pesticide.getSpecification());
        
        // 计算需要购买的数量（向上取整）
        BigDecimal quantity = totalDosage.divide(specValue, 0, RoundingMode.UP);
        
        // 计算总成本
        BigDecimal totalCost = pesticide.getUnitPrice().multiply(quantity);
        
        costInfo.put("pesticideId", pesticideId);
        costInfo.put("pesticideName", pesticide.getName());
        costInfo.put("unitPrice", pesticide.getUnitPrice());
        costInfo.put("specification", pesticide.getSpecification());
        costInfo.put("dosagePerMu", dosagePerMu);
        costInfo.put("fieldArea", fieldArea);
        costInfo.put("totalDosage", totalDosage);
        costInfo.put("quantity", quantity);
        costInfo.put("totalCost", totalCost.setScale(2, RoundingMode.HALF_UP));
        costInfo.put("costPerMu", totalCost.divide(fieldArea, 2, RoundingMode.HALF_UP));
        
        return costInfo;
    }


    /**
     * 解析用法用量字符串
     */
    private BigDecimal parseDosage(String dosage) {
        if (dosage == null || dosage.trim().isEmpty()) {
            return BigDecimal.valueOf(50); // 默认值
        }
        
        try {
            // 提取数字部分（支持 "50-100ml/亩" 格式，取平均值）
            String numStr = dosage.replaceAll("[^0-9.-]", " ").trim();
            String[] parts = numStr.split("\\s+");
            
            if (parts.length >= 2) {
                // 有范围，取平均值
                BigDecimal min = new BigDecimal(parts[0]);
                BigDecimal max = new BigDecimal(parts[1]);
                return min.add(max).divide(BigDecimal.valueOf(2), 2, RoundingMode.HALF_UP);
            } else if (parts.length == 1) {
                return new BigDecimal(parts[0]);
            }
        } catch (Exception e) {
            log.warn("解析用法用量失败: {}", dosage);
        }
        
        return BigDecimal.valueOf(50); // 默认值
    }

    /**
     * 解析规格字符串
     */
    private BigDecimal parseSpecification(String spec) {
        if (spec == null || spec.trim().isEmpty()) {
            return BigDecimal.valueOf(500); // 默认值
        }
        
        try {
            // 提取数字部分
            String numStr = spec.replaceAll("[^0-9.]", "");
            BigDecimal value = new BigDecimal(numStr);
            
            // 如果是千克单位，转换为毫升（假设1kg ≈ 1000ml）
            if (spec.toLowerCase().contains("kg") || spec.toLowerCase().contains("公斤")) {
                value = value.multiply(BigDecimal.valueOf(1000));
            }
            
            return value;
        } catch (Exception e) {
            log.warn("解析规格失败: {}", spec);
            return BigDecimal.valueOf(500); // 默认值
        }
    }
}
