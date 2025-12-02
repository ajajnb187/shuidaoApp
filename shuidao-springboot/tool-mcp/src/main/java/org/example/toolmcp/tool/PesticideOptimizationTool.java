package org.example.toolmcp.tool;

import org.example.toolmcp.uity.PesticideDatabaseService;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import org.example.toolmcp.entity.Pesticide;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

/**
 * 农药成本优化工具 - 智能推荐最优农药组合
 */
@Component
public class PesticideOptimizationTool {

    private static final Logger log = LoggerFactory.getLogger(PesticideOptimizationTool.class);

    private final ObjectMapper objectMapper = new ObjectMapper();
    
    @Autowired
    private PesticideDatabaseService databaseService;

    /**
     * 农药信息类
     */
    public static class PesticideInfo {
        public Long id;
        public String name;
        public BigDecimal pricePerBottle;
        public BigDecimal dosagePerMu;
        public BigDecimal effectivenessScore;
        public String targetPests;
        public String safetyLevel;
        
        public PesticideInfo() {}
        
        public PesticideInfo(Long id, String name, BigDecimal pricePerBottle, 
                           BigDecimal dosagePerMu, BigDecimal effectivenessScore,
                           String targetPests, String safetyLevel) {
            this.id = id;
            this.name = name;
            this.pricePerBottle = pricePerBottle;
            this.dosagePerMu = dosagePerMu;
            this.effectivenessScore = effectivenessScore;
            this.targetPests = targetPests;
            this.safetyLevel = safetyLevel;
        }
        
        // 计算每亩成本
        public BigDecimal getCostPerMu() {
            if (pricePerBottle == null || dosagePerMu == null) {
                return BigDecimal.ZERO;
            }
            return pricePerBottle.multiply(dosagePerMu).setScale(2, RoundingMode.HALF_UP);
        }
        
        // 计算总成本
        public BigDecimal getTotalCost(BigDecimal area) {
            return getCostPerMu().multiply(area).setScale(2, RoundingMode.HALF_UP);
        }
    }

    /**
     * 优化结果类
     */
    public static class OptimizationResult {
        public List<PesticideInfo> selectedPesticides;
        public BigDecimal totalCost;
        public BigDecimal totalEffectiveness;
        public BigDecimal budgetUtilization; // 预算利用率
        public String optimizationStrategy;
        
        public OptimizationResult() {
            this.selectedPesticides = new ArrayList<>();
        }
    }

    /**
     * 农药组合优化工具 - 智能推荐最优农药组合
     * 
     * @param diseaseOrPestName 病虫害名称（如稻瘟病、稻飞虱等）
     * @param fieldArea 农田面积（亩）
     * @param budget 预算（元）
     * @return 优化结果JSON
     */
    @Tool(description = "根据病虫害名称智能推荐最优农药组合，使用动态规划算法在预算约束下找到最佳搭配")
    public String optimizePesticideCombination(
            String diseaseOrPestName,
            double fieldArea,
            double budget) {
        
        try {
            log.info("🧮 开始农药组合优化 - 病虫害: {}, 面积: {}亩, 预算: {}元", 
                    diseaseOrPestName, fieldArea, budget);
            
            // 1. 从数据库查询相关农药
            List<Pesticide> pesticides = databaseService.searchPesticidesByDisease(diseaseOrPestName);
            log.info("📊 查询到{}种相关农药", pesticides.size());
            
            if (pesticides.isEmpty()) {
                return createErrorResult("未找到针对'" + diseaseOrPestName + "'的农药");
            }
            
            // 2. 转换为内部格式
            List<PesticideInfo> pesticideInfos = convertToInternalFormat(pesticides);
            log.info("📊 转换完成{}种农药数据", pesticideInfos.size());
            
            BigDecimal area = BigDecimal.valueOf(fieldArea);
            BigDecimal budgetDecimal = BigDecimal.valueOf(budget);
            
            // 3. 执行动态规划优化
            OptimizationResult result = dynamicProgrammingOptimization(pesticideInfos, area, budgetDecimal);
            
            // 4. 返回JSON结果
            return objectMapper.writeValueAsString(result);
            
        } catch (Exception e) {
            log.error("❌ 农药组合优化失败", e);
            return createErrorResult("优化计算失败: " + e.getMessage());
        }
    }

    /**
     * 将数据库农药实体转换为内部格式
     */
    private List<PesticideInfo> convertToInternalFormat(List<Pesticide> pesticides) {
        List<PesticideInfo> result = new ArrayList<>();
        
        for (Pesticide p : pesticides) {
            try {
                // 解析用量
                BigDecimal dosage = parseDosageFromString(p.getDosage());
                
                // 计算效果评分
                BigDecimal effectiveness = calculateEffectivenessScore(p);
                
                PesticideInfo info = new PesticideInfo(
                    p.getId(),
                    p.getName(),
                    p.getUnitPrice(),
                    dosage,
                    effectiveness,
                    p.getTargetPests(),
                    "中等" // 默认安全等级
                );
                
                result.add(info);
                log.debug("🔍 转换农药: {} - 价格:{}, 用量:{}, 效果:{}", 
                        p.getName(), p.getUnitPrice(), dosage, effectiveness);
                
            } catch (Exception e) {
                log.warn("⚠️ 转换农药数据失败: {} - {}", p.getName(), e.getMessage());
            }
        }
        
        return result;
    }

    /**
     * 从dosage字符串解析数值 (如 "10g/亩（兑水30kg）" -> 1.0)
     */
    private BigDecimal parseDosageFromString(String dosageStr) {
        if (dosageStr == null || dosageStr.trim().isEmpty()) {
            return BigDecimal.ONE;
        }
        
        try {
            // 使用正则表达式提取数字
            Pattern pattern = Pattern.compile("(\\d+(?:\\.\\d+)?)");
            Matcher matcher = pattern.matcher(dosageStr);
            
            if (matcher.find()) {
                double value = Double.parseDouble(matcher.group(1));
                
                // 根据单位调整 (g -> 包数)
                if (dosageStr.toLowerCase().contains("g")) {
                    // 假设每包10g，计算需要的包数
                    return BigDecimal.valueOf(Math.ceil(value / 10.0));
                }
                
                return BigDecimal.valueOf(value);
            }
        } catch (Exception e) {
            log.warn("⚠️ 解析用量失败: {}, 使用默认值1", dosageStr);
        }
        
        return BigDecimal.ONE;
    }
    
    /**
     * 根据农药信息计算效果评分 (1-10分)
     */
    private BigDecimal calculateEffectivenessScore(Pesticide pesticide) {
        try {
            String type = pesticide.getType() != null ? pesticide.getType() : "";
            String ingredient = pesticide.getIngredient() != null ? pesticide.getIngredient() : "";
            String name = pesticide.getName() != null ? pesticide.getName() : "";
            
            // 基础评分
            double score = 7.0;
            
            // 根据农药类型调整评分
            if (type.contains("杀菌剂")) {
                score += 0.5;
            }
            if (type.contains("杀虫剂")) {
                score += 0.3;
            }
            
            // 根据有效成分调整评分 (知名高效成分)
            if (ingredient.contains("三环唑") || ingredient.contains("稻瘟灵") || 
                ingredient.contains("苯醚甲环唑") || ingredient.contains("嘧菌酯")) {
                score += 1.0;
            }
            
            // 根据浓度调整评分 (从名称中提取)
            if (name.contains("40%") || name.contains("50%")) {
                score += 0.5;
            } else if (name.contains("20%") || name.contains("25%")) {
                score += 0.3;
            } else if (name.contains("10%")) {
                score += 0.1;
            }
            
            // 确保评分在1-10范围内
            score = Math.max(1.0, Math.min(10.0, score));
            
            return BigDecimal.valueOf(score);
            
        } catch (Exception e) {
            log.warn("⚠️ 计算效果评分失败，使用默认值7.0");
            return BigDecimal.valueOf(7.0);
        }
    }

    /**
     * 标准动态规划算法 - 带数量约束的0/1背包问题
     * 
     * 问题建模：
     * - 背包容量：预算（budget）
     * - 物品：农药列表（pesticides）
     * - 物品重量：农药总成本 = 单价 × 用量 × 面积
     * - 物品价值：农药效果评分
     * - 约束条件：最多选择3种农药
     * 
     * DP五步法：
     * 1. 状态定义：dp[i][w][k] = 考虑前i个农药，预算为w分，选择k个农药时的最大效果值
     * 2. 状态转移：
     *    - 不选第i个农药：dp[i][w][k] = dp[i-1][w][k]
     *    - 选第i个农药：dp[i][w][k] = dp[i-1][w-cost_i][k-1] + effect_i
     * 3. 初始化：dp[0][w][k] = 0（所有状态初始为0）
     * 4. 计算顺序：i: 1→n, w: 0→budget, k: 0→maxCount
     * 5. 结果提取：在dp[n][*][*]中找效果最大且成本最优的方案
     */
    private OptimizationResult dynamicProgrammingOptimization(
            List<PesticideInfo> pesticides, 
            BigDecimal area, 
            BigDecimal budget) {
        
        OptimizationResult result = new OptimizationResult();
        
        // 过滤有效农药
        List<PesticideInfo> validPesticides = pesticides.stream()
                .filter(p -> p.getTotalCost(area).compareTo(budget) <= 0)
                .collect(Collectors.toList());
        
        if (validPesticides.isEmpty()) {
            result.optimizationStrategy = "所有农药都超出预算，建议增加预算或减少面积";
            return result;
        }
        
        int n = validPesticides.size();
        int budgetCents = budget.multiply(BigDecimal.valueOf(100)).intValue();
        int maxCount = Math.min(3, n); // 最多选择3种农药
        
        // 内存优化：预算过大时使用贪心算法
        if (budgetCents > 100000) { // 超过1000元时
            log.warn("⚠️ 预算过大({}元)，使用贪心算法避免内存溢出", budget);
            return greedyFallbackOptimization(validPesticides, area, budget);
        }
        
        // 步骤1+3：状态定义和初始化
        // dp[i][w][k] = 考虑前i个农药，预算w分，选择k个农药的最大效果值
        // 初始状态：dp[0][w][k] = 0（Java数组默认初始化为0）
        int[][][] dp = new int[n + 1][budgetCents + 1][maxCount + 1];
        boolean[][][] choice = new boolean[n + 1][budgetCents + 1][maxCount + 1]; // 记录决策路径
        
        // 步骤2+4：状态转移 + 计算顺序（自底向上填表）
        for (int i = 1; i <= n; i++) {
            PesticideInfo pesticide = validPesticides.get(i - 1);
            int cost = pesticide.getTotalCost(area).multiply(BigDecimal.valueOf(100)).intValue(); // 转为分避免浮点误差
            int effectiveness = pesticide.effectivenessScore.multiply(BigDecimal.valueOf(100)).intValue();
            
            for (int w = 0; w <= budgetCents; w++) {
                for (int k = 0; k <= maxCount; k++) {
                    // 决策1：不选择第i个农药（继承上一个状态）
                    dp[i][w][k] = dp[i - 1][w][k];
                    
                    // 决策2：选择第i个农药（需满足预算和数量约束）
                    if (w >= cost && k > 0) {
                        // 状态转移方程：dp[i][w][k] = max(不选, dp[i-1][w-cost][k-1] + effect)
                        int valueWithCurrent = dp[i - 1][w - cost][k - 1] + effectiveness;
                        if (valueWithCurrent > dp[i][w][k]) {
                            dp[i][w][k] = valueWithCurrent;
                            choice[i][w][k] = true; // 标记：选择了第i个农药
                        }
                    }
                }
            }
        }
        
        // 找到最优解：优先效果最大，其次成本最低
        int bestEffectiveness = 0;
        int bestCount = 0;
        int bestBudget = 0;
        
        for (int k = 1; k <= maxCount; k++) {
            for (int w = 0; w <= budgetCents; w++) {
                int currentEffect = dp[n][w][k];
                // 选择效果更好的，或者效果相同但成本更低的
                if (currentEffect > bestEffectiveness || 
                    (currentEffect == bestEffectiveness && w < bestBudget && currentEffect > 0)) {
                    bestEffectiveness = currentEffect;
                    bestCount = k;
                    bestBudget = w;
                }
            }
        }
        
        // 步骤5：回溯构造最优解（从dp表中提取具体方案）
        List<PesticideInfo> optimalSelection = new ArrayList<>();
        BigDecimal totalCost = BigDecimal.ZERO;
        BigDecimal totalEffectiveness = BigDecimal.ZERO;
        
        // 从最优状态开始回溯
        int i = n, w = bestBudget, k = bestCount;
        while (i > 0 && k > 0) {
            // 如果choice[i][w][k]为true，说明选择了第i个农药
            if (choice[i][w][k]) {
                PesticideInfo pesticide = validPesticides.get(i - 1);
                optimalSelection.add(pesticide);
                totalCost = totalCost.add(pesticide.getTotalCost(area));
                totalEffectiveness = totalEffectiveness.add(pesticide.effectivenessScore);
                
                // 回溯到选择该农药前的状态
                w -= pesticide.getTotalCost(area).multiply(BigDecimal.valueOf(100)).intValue();
                k--; // 已选农药数量减1
            }
            i--; // 继续检查前一个农药
        }
        
        // 如果没有找到解，使用贪心后备
        if (optimalSelection.isEmpty()) {
            log.warn("⚠️ DP算法未找到解，使用贪心算法后备方案");
            return greedyFallbackOptimization(validPesticides, area, budget);
        }
        
        // 填充结果
        Collections.reverse(optimalSelection); // 恢复正确顺序
        result.selectedPesticides = optimalSelection;
        result.totalCost = totalCost;
        result.totalEffectiveness = totalEffectiveness;
        result.budgetUtilization = totalCost.divide(budget, 4, RoundingMode.HALF_UP)
                .multiply(BigDecimal.valueOf(100));
        
        result.optimizationStrategy = String.format("DP最优解：选择%d种农药，效果值%.2f，预算利用率%.1f%%", 
                optimalSelection.size(), totalEffectiveness, result.budgetUtilization);
        
        log.info("✅ 标准DP优化完成 - 选择{}种农药，总成本{}元，预算利用率{}%，最大效果值{}", 
                optimalSelection.size(), result.totalCost, result.budgetUtilization, result.totalEffectiveness);
        
        return result;
    }

    /**
     * 贪心算法后备方案
     */
    private OptimizationResult greedyFallbackOptimization(
            List<PesticideInfo> validPesticides, 
            BigDecimal area, 
            BigDecimal budget) {
        
        OptimizationResult result = new OptimizationResult();
        
        // 按性价比排序
        validPesticides.sort((a, b) -> {
            BigDecimal ratioA = a.effectivenessScore.divide(a.getCostPerMu(), 4, RoundingMode.HALF_UP);
            BigDecimal ratioB = b.effectivenessScore.divide(b.getCostPerMu(), 4, RoundingMode.HALF_UP);
            return ratioB.compareTo(ratioA); // 降序
        });
        
        BigDecimal totalCost = BigDecimal.ZERO;
        BigDecimal totalEffectiveness = BigDecimal.ZERO;
        List<PesticideInfo> selected = new ArrayList<>();
        
        for (PesticideInfo pesticide : validPesticides) {
            if (selected.size() >= 3) break; // 最多3种
            
            BigDecimal cost = pesticide.getTotalCost(area);
            if (totalCost.add(cost).compareTo(budget) <= 0) {
                selected.add(pesticide);
                totalCost = totalCost.add(cost);
                totalEffectiveness = totalEffectiveness.add(pesticide.effectivenessScore);
            }
        }
        
        result.selectedPesticides = selected;
        result.totalCost = totalCost;
        result.totalEffectiveness = totalEffectiveness;
        result.budgetUtilization = totalCost.divide(budget, 4, RoundingMode.HALF_UP)
                .multiply(BigDecimal.valueOf(100));
        result.optimizationStrategy = "贪心算法：按性价比选择农药组合";
        
        return result;
    }

    /**
     * 创建错误结果
     */
    private String createErrorResult(String errorMessage) {
        try {
            Map<String, Object> error = new HashMap<>();
            error.put("error", true);
            error.put("message", errorMessage);
            error.put("selectedPesticides", new ArrayList<>());
            error.put("totalCost", 0);
            error.put("totalEffectiveness", 0);
            error.put("budgetUtilization", 0);
            error.put("optimizationStrategy", errorMessage);
            return objectMapper.writeValueAsString(error);
        } catch (Exception e) {
            return "{\"error\":true,\"message\":\"" + errorMessage + "\"}";
        }
    }
}
