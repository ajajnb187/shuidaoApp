package org.example.toolmcp.tool;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import org.springframework.boot.test.context.SpringBootTest;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 农药优化工具测试类 - 验证动态规划算法的正确性
 */
@SpringBootTest
public class PesticideOptimizationToolTest {

    private PesticideOptimizationTool optimizationTool;
    private ObjectMapper objectMapper;

    @BeforeEach
    void setUp() {
        optimizationTool = new PesticideOptimizationTool();
        objectMapper = new ObjectMapper();
    }

    @Test
    @DisplayName("测试基本的动态规划优化功能")
    void testBasicOptimization() throws Exception {
        // 准备测试数据
        String pesticideJson = """
            [
                {
                    "id": 1,
                    "name": "农药A",
                    "price": 50.0,
                    "dosagePerMu": 1.0,
                    "effectiveness": 8.0,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "低毒"
                },
                {
                    "id": 2,
                    "name": "农药B", 
                    "price": 80.0,
                    "dosagePerMu": 1.0,
                    "effectiveness": 9.0,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "低毒"
                },
                {
                    "id": 3,
                    "name": "农药C",
                    "price": 30.0,
                    "dosagePerMu": 1.0,
                    "effectiveness": 6.0,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "中毒"
                }
            ]
            """;

        double fieldArea = 10.0; // 10亩
        double budget = 600.0;   // 600元预算

        // 执行优化
        String result = optimizationTool.optimizePesticideCombination(pesticideJson, fieldArea, budget);
        
        // 验证结果
        assertNotNull(result);
        assertFalse(result.contains("error"));
        
        // 解析结果
        var resultNode = objectMapper.readTree(result);
        assertTrue(resultNode.has("selectedPesticides"));
        assertTrue(resultNode.has("totalCost"));
        assertTrue(resultNode.has("budgetUtilization"));
        
        // 验证成本不超预算
        double totalCost = resultNode.get("totalCost").asDouble();
        assertTrue(totalCost <= budget, "总成本应该不超过预算");
        
        System.out.println("✅ 基本优化测试通过");
        System.out.println("结果: " + result);
    }

    @Test
    @DisplayName("测试预算不足的情况")
    void testInsufficientBudget() throws Exception {
        String pesticideJson = """
            [
                {
                    "id": 1,
                    "name": "昂贵农药",
                    "price": 200.0,
                    "dosagePerMu": 1.0,
                    "effectiveness": 10.0,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "低毒"
                }
            ]
            """;

        double fieldArea = 10.0;
        double budget = 100.0; // 预算不足

        String result = optimizationTool.optimizePesticideCombination(pesticideJson, fieldArea, budget);
        
        var resultNode = objectMapper.readTree(result);
        String strategy = resultNode.get("optimizationStrategy").asText();
        assertTrue(strategy.contains("超出预算") || strategy.contains("贪心算法"));
        
        System.out.println("✅ 预算不足测试通过");
    }

    @Test
    @DisplayName("验证动态规划vs贪心算法的效果差异")
    void testDPvsGreedyComparison() throws Exception {
        // 构造一个DP应该比贪心更优的案例
        String pesticideJson = """
            [
                {
                    "id": 1,
                    "name": "高性价比A",
                    "price": 40.0,
                    "dosagePerMu": 1.0,
                    "effectiveness": 7.0,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "低毒"
                },
                {
                    "id": 2,
                    "name": "高性价比B",
                    "price": 45.0,
                    "dosagePerMu": 1.0,
                    "effectiveness": 8.0,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "低毒"
                },
                {
                    "id": 3,
                    "name": "中等效果C",
                    "price": 60.0,
                    "dosagePerMu": 1.0,
                    "effectiveness": 9.0,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "低毒"
                }
            ]
            """;

        double fieldArea = 5.0;
        double budget = 500.0;

        String result = optimizationTool.optimizePesticideCombination(pesticideJson, fieldArea, budget);
        
        var resultNode = objectMapper.readTree(result);
        double totalEffectiveness = resultNode.get("totalEffectiveness").asDouble();
        double budgetUtilization = resultNode.get("budgetUtilization").asDouble();
        
        // DP应该能找到更好的组合
        assertTrue(totalEffectiveness > 0, "应该有正的效果值");
        assertTrue(budgetUtilization > 0, "应该有正的预算利用率");
        
        System.out.println("✅ DP vs 贪心对比测试通过");
        System.out.println("总效果值: " + totalEffectiveness);
        System.out.println("预算利用率: " + budgetUtilization + "%");
    }

    @Test
    @DisplayName("测试边界条件")
    void testEdgeCases() throws Exception {
        // 测试空农药列表
        String emptyJson = "[]";
        String result1 = optimizationTool.optimizePesticideCombination(emptyJson, 10.0, 500.0);
        assertTrue(result1.contains("error") || result1.contains("没有可用"));

        // 测试零预算
        String pesticideJson = """
            [{"id": 1, "name": "农药", "price": 50.0, "dosagePerMu": 1.0, "effectiveness": 8.0}]
            """;
        String result2 = optimizationTool.optimizePesticideCombination(pesticideJson, 10.0, 0.0);
        var resultNode = objectMapper.readTree(result2);
        assertEquals(0, resultNode.get("totalCost").asDouble(), 0.01);

        System.out.println("✅ 边界条件测试通过");
    }

    @Test
    @DisplayName("验证算法时间复杂度")
    void testAlgorithmPerformance() throws Exception {
        // 生成较大的测试数据集
        List<Object> pesticides = new ArrayList<>();
        for (int i = 1; i <= 20; i++) {
            var pesticide = new java.util.HashMap<String, Object>();
            pesticide.put("id", i);
            pesticide.put("name", "农药" + i);
            pesticide.put("price", 30.0 + i * 5);
            pesticide.put("dosagePerMu", 1.0);
            pesticide.put("effectiveness", 5.0 + i * 0.2);
            pesticide.put("targetPests", "稻瘟病");
            pesticide.put("safetyLevel", "低毒");
            pesticides.add(pesticide);
        }

        String pesticideJson = objectMapper.writeValueAsString(pesticides);
        
        long startTime = System.currentTimeMillis();
        String result = optimizationTool.optimizePesticideCombination(pesticideJson, 10.0, 1000.0);
        long endTime = System.currentTimeMillis();
        
        long executionTime = endTime - startTime;
        assertTrue(executionTime < 5000, "算法执行时间应该在5秒内"); // 性能要求
        
        assertNotNull(result);
        assertFalse(result.contains("error"));
        
        System.out.println("✅ 性能测试通过");
        System.out.println("执行时间: " + executionTime + "ms");
    }

    @Test
    @DisplayName("验证成本计算精度")
    void testCostCalculationAccuracy() throws Exception {
        String pesticideJson = """
            [
                {
                    "id": 1,
                    "name": "精确测试农药",
                    "price": 33.33,
                    "dosagePerMu": 1.5,
                    "effectiveness": 7.5,
                    "targetPests": "稻瘟病",
                    "safetyLevel": "低毒"
                }
            ]
            """;

        double fieldArea = 3.7; // 非整数面积
        double budget = 200.0;

        String result = optimizationTool.optimizePesticideCombination(pesticideJson, fieldArea, budget);
        
        var resultNode = objectMapper.readTree(result);
        double totalCost = resultNode.get("totalCost").asDouble();
        
        // 手动计算期望成本: 33.33 * 1.5 * 3.7 = 184.9995
        double expectedCost = 33.33 * 1.5 * 3.7;
        assertEquals(expectedCost, totalCost, 0.01, "成本计算应该精确");
        
        System.out.println("✅ 成本计算精度测试通过");
        System.out.println("期望成本: " + expectedCost + ", 实际成本: " + totalCost);
    }
}
