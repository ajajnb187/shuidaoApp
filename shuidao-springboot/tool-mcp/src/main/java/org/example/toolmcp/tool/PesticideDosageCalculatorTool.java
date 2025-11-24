package org.example.toolmcp.tool;

import lombok.extern.slf4j.Slf4j;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.stereotype.Component;

import java.util.*;

/**
 * 精准用药量计算工具
 * 
 * 功能：根据田块面积、病害严重程度、药剂类型和浓度要求，
 *      精确计算所需农药用量，避免过量或不足
 * 
 * 算法原理：
 * 1. 基础用量 = 单位面积用量 × 田块面积
 * 2. 严重程度调整系数：轻度0.8，中度1.0，重度1.2
 * 3. 药剂类型调整：乳油、水剂、可湿性粉剂等不同剂型系数
 * 4. 安全用量范围检查：不超过最大安全用量
 */
@Component
@Slf4j
public class PesticideDosageCalculatorTool {

    /**
     * 计算精准用药量
     * 
     * @param pesticideName 农药名称（如：三环唑、井冈霉素）
     * @param fieldArea 田块面积（亩）
     * @param severity 病害严重程度（轻度/中度/重度）
     * @param formulationType 药剂剂型（乳油/水剂/可湿性粉剂/悬浮剂）
     * @param concentration 药剂浓度（如：25%、40%）
     * @return 用药量计算结果
     */
    @Tool(
        name = "calculate_pesticide_dosage",
        description = "精确计算农药用量。" +
                     "根据田块面积、病害严重程度、药剂类型和浓度，" +
                     "使用科学算法计算所需农药用量和配药比例。" +
                     "返回农药用量（克/毫升）、配水量、喷雾次数等详细用药方案。"
    )
    public String calculatePesticideDosage(
            String pesticideName,
            double fieldArea,
            String severity,
            String formulationType,
            double concentration
    ) {
        try {
            log.info("💊 用药量计算 - 农药: {}, 面积: {}亩, 严重度: {}, 剂型: {}, 浓度: {}%", 
                    pesticideName, fieldArea, severity, formulationType, concentration);
            
            // 1. 获取农药基础参数
            PesticideInfo info = getPesticideInfo(pesticideName);
            
            // 2. 计算基础用量（克/亩 或 毫升/亩）
            double baseUsagePerMu = info.getRecommendedUsagePerMu();
            
            // 3. 严重程度调整系数
            double severityFactor = getSeverityFactor(severity);
            
            // 4. 剂型调整系数
            double formulationFactor = getFormulationFactor(formulationType);
            
            // 5. 浓度调整（标准浓度为参考值）
            double concentrationFactor = info.getStandardConcentration() / concentration;
            
            // 6. 计算调整后的用量
            double adjustedUsagePerMu = baseUsagePerMu * severityFactor * 
                                       formulationFactor * concentrationFactor;
            
            // 7. 计算总用量
            double totalUsage = adjustedUsagePerMu * fieldArea;
            
            // 8. 安全用量检查
            double maxSafeUsage = info.getMaxSafeUsagePerMu() * fieldArea;
            if (totalUsage > maxSafeUsage) {
                totalUsage = maxSafeUsage;
                log.warn("⚠️ 计算用量超过安全上限，已调整为最大安全用量");
            }
            
            // 9. 计算配水量（标准30-45升/亩）
            double waterPerMu = 40.0; // 默认40升/亩
            double totalWater = waterPerMu * fieldArea;
            
            // 10. 计算配药浓度（ppm）
            double sprayConcentration = (totalUsage / totalWater) * 1000; // mg/L
            
            // 11. 计算建议喷雾次数
            int sprayTimes = calculateSprayTimes(severity, info);
            
            // 12. 计算安全间隔期
            int safetyInterval = info.getSafetyIntervalDays();
            
            // 13. 生成用药注意事项
            List<String> precautions = generatePrecautions(totalUsage, severity, info);
            
            // 14. 构建结果
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("pesticideName", pesticideName);
            result.put("fieldArea", fieldArea + "亩");
            result.put("severity", severity);
            result.put("dosage", Map.of(
                "perMu", String.format("%.2f %s/亩", adjustedUsagePerMu, getUnit(formulationType)),
                "total", String.format("%.2f %s", totalUsage, getUnit(formulationType)),
                "maxSafe", String.format("%.2f %s", maxSafeUsage, getUnit(formulationType))
            ));
            result.put("mixing", Map.of(
                "pesticide", String.format("%.2f %s", totalUsage, getUnit(formulationType)),
                "water", String.format("%.2f 升", totalWater),
                "concentration", String.format("%.0f ppm (mg/L)", sprayConcentration)
            ));
            result.put("application", Map.of(
                "sprayTimes", sprayTimes + "次",
                "interval", "7-10天",
                "safetyInterval", safetyInterval + "天",
                "bestTime", "早晨或傍晚，无风天气"
            ));
            result.put("precautions", precautions);
            
            log.info("✅ 用药量计算完成 - 总用量: {} {}", String.format("%.2f", totalUsage), getUnit(formulationType));
            return formatResult(result);
            
        } catch (Exception e) {
            log.error("❌ 用药量计算失败", e);
            return "用药量计算失败: " + e.getMessage();
        }
    }
    
    /**
     * 获取农药信息
     */
    private PesticideInfo getPesticideInfo(String pesticideName) {
        Map<String, PesticideInfo> database = new HashMap<>();
        
        // 三环唑（稻瘟病）
        database.put("三环唑", new PesticideInfo(
            "三环唑", 30.0, 50.0, 40.0, 21, "真菌病害特效药"
        ));
        
        // 井冈霉素（纹枯病）
        database.put("井冈霉素", new PesticideInfo(
            "井冈霉素", 40.0, 60.0, 5.0, 14, "纹枯病专用药"
        ));
        
        // 噻菌铜（细菌性病害）
        database.put("噻菌铜", new PesticideInfo(
            "噻菌铜", 25.0, 40.0, 20.0, 14, "细菌性病害首选"
        ));
        
        // 稻瘟灵
        database.put("稻瘟灵", new PesticideInfo(
            "稻瘟灵", 35.0, 55.0, 40.0, 21, "稻瘟病防治"
        ));
        
        // 默认农药参数
        return database.getOrDefault(pesticideName,
            new PesticideInfo(pesticideName, 30.0, 50.0, 25.0, 14, "常规杀菌剂")
        );
    }
    
    /**
     * 获取严重程度调整系数
     */
    private double getSeverityFactor(String severity) {
        switch (severity) {
            case "轻度":
            case "初期":
                return 0.8;
            case "中度":
                return 1.0;
            case "重度":
            case "严重":
                return 1.2;
            default:
                return 1.0;
        }
    }
    
    /**
     * 获取剂型调整系数
     */
    private double getFormulationFactor(String formulationType) {
        switch (formulationType) {
            case "乳油":
                return 1.0;
            case "水剂":
                return 0.9;
            case "可湿性粉剂":
                return 1.1;
            case "悬浮剂":
                return 1.0;
            case "颗粒剂":
                return 1.2;
            default:
                return 1.0;
        }
    }
    
    /**
     * 计算建议喷雾次数
     */
    private int calculateSprayTimes(String severity, PesticideInfo info) {
        switch (severity) {
            case "轻度":
            case "初期":
                return 1;
            case "中度":
                return 2;
            case "重度":
            case "严重":
                return 3;
            default:
                return 2;
        }
    }
    
    /**
     * 生成用药注意事项
     */
    private List<String> generatePrecautions(double totalUsage, String severity, PesticideInfo info) {
        List<String> precautions = new ArrayList<>();
        
        precautions.add("严格按照计算剂量使用，切勿随意增加用量");
        precautions.add("配药时先将农药溶解，再加水稀释至规定容量");
        precautions.add("喷雾要均匀周到，叶片正反面都要喷到");
        precautions.add("安全间隔期" + info.getSafetyIntervalDays() + "天，期间禁止采收");
        
        if ("重度".equals(severity) || "严重".equals(severity)) {
            precautions.add("病害严重时可配合其他药剂轮换使用，提高防效");
        }
        
        precautions.add("喷药时做好个人防护，戴口罩、手套");
        precautions.add("避免在大风、高温时段喷药，防止药效降低");
        precautions.add("剩余药液不得倒入河流、池塘，要妥善处理");
        
        return precautions;
    }
    
    /**
     * 获取用量单位
     */
    private String getUnit(String formulationType) {
        switch (formulationType) {
            case "乳油":
            case "水剂":
            case "悬浮剂":
                return "毫升";
            case "可湿性粉剂":
            case "颗粒剂":
                return "克";
            default:
                return "毫升";
        }
    }
    
    /**
     * 格式化结果输出
     */
    private String formatResult(Map<String, Object> result) {
        StringBuilder sb = new StringBuilder();
        sb.append("【精准用药方案】\n\n");
        sb.append("农药名称: ").append(result.get("pesticideName")).append("\n");
        sb.append("田块面积: ").append(result.get("fieldArea")).append("\n");
        sb.append("病害程度: ").append(result.get("severity")).append("\n\n");
        
        sb.append("用药剂量:\n");
        @SuppressWarnings("unchecked")
        Map<String, String> dosage = (Map<String, String>) result.get("dosage");
        sb.append("  - 每亩用量: ").append(dosage.get("perMu")).append("\n");
        sb.append("  - 总用量: ").append(dosage.get("total")).append("\n");
        sb.append("  - 安全上限: ").append(dosage.get("maxSafe")).append("\n\n");
        
        sb.append("配药方案:\n");
        @SuppressWarnings("unchecked")
        Map<String, String> mixing = (Map<String, String>) result.get("mixing");
        sb.append("  - 农药: ").append(mixing.get("pesticide")).append("\n");
        sb.append("  - 加水: ").append(mixing.get("water")).append("\n");
        sb.append("  - 配药浓度: ").append(mixing.get("concentration")).append("\n\n");
        
        sb.append("施药方法:\n");
        @SuppressWarnings("unchecked")
        Map<String, String> application = (Map<String, String>) result.get("application");
        sb.append("  - 喷雾次数: ").append(application.get("sprayTimes")).append("\n");
        sb.append("  - 间隔时间: ").append(application.get("interval")).append("\n");
        sb.append("  - 安全间隔期: ").append(application.get("safetyInterval")).append("\n");
        sb.append("  - 最佳时间: ").append(application.get("bestTime")).append("\n\n");
        
        sb.append("注意事项:\n");
        @SuppressWarnings("unchecked")
        List<String> precautions = (List<String>) result.get("precautions");
        precautions.forEach(p -> sb.append("  ⚠ ").append(p).append("\n"));
        
        return sb.toString();
    }
    
    /**
     * 农药信息类
     */
    private static class PesticideInfo {
        private String name;
        private double recommendedUsagePerMu;  // 推荐用量（克或毫升/亩）
        private double maxSafeUsagePerMu;      // 最大安全用量
        private double standardConcentration;   // 标准浓度（%）
        private int safetyIntervalDays;        // 安全间隔期（天）
        private String description;
        
        public PesticideInfo(String name, double recommendedUsage, double maxSafeUsage,
                           double standardConcentration, int safetyInterval, String description) {
            this.name = name;
            this.recommendedUsagePerMu = recommendedUsage;
            this.maxSafeUsagePerMu = maxSafeUsage;
            this.standardConcentration = standardConcentration;
            this.safetyIntervalDays = safetyInterval;
            this.description = description;
        }
        
        public double getRecommendedUsagePerMu() { return recommendedUsagePerMu; }
        public double getMaxSafeUsagePerMu() { return maxSafeUsagePerMu; }
        public double getStandardConcentration() { return standardConcentration; }
        public int getSafetyIntervalDays() { return safetyIntervalDays; }
    }
}


















