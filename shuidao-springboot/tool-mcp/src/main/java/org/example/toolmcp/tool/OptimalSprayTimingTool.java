package org.example.toolmcp.tool;

import lombok.extern.slf4j.Slf4j;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.util.*;

/**
 * 最佳施药时机计算工具
 * 
 * 功能：综合考虑天气条件、生长阶段、病害特性等因素，
 *      使用多因子决策算法计算最佳施药时间窗口
 * 
 * 算法原理：
 * 1. 天气适宜度评分：温度、湿度、风速、降雨概率
 * 2. 生理时期评分：不同生长期的敏感性
 * 3. 时间段评分：早晨、上午、下午、傍晚的优先级
 * 4. 综合决策：加权评分选出最优时间窗口
 */
@Component
@Slf4j
public class OptimalSprayTimingTool {

    /**
     * 计算最佳施药时机
     * 
     * @param currentTemperature 当前温度（摄氏度）
     * @param currentHumidity 当前湿度（百分比）
     * @param windSpeed 风速（米/秒）
     * @param rainProbability 降雨概率（百分比）
     * @param growthStage 生长阶段
     * @param pesticideType 药剂类型（杀菌剂/杀虫剂/除草剂）
     * @return 最佳施药时机建议
     */
    @Tool(
        name = "calculate_optimal_spray_timing",
        description = "计算最佳施药时机。" +
                     "综合分析天气条件（温度、湿度、风速、降雨）、作物生长阶段、药剂类型等因素，" +
                     "使用多因子决策算法计算最佳施药时间窗口。" +
                     "返回推荐时间段、适宜度评分、注意事项和备选方案。"
    )
    public String calculateOptimalSprayTiming(
            double currentTemperature,
            double currentHumidity,
            double windSpeed,
            double rainProbability,
            String growthStage,
            String pesticideType
    ) {
        try {
            log.info("⏰ 最佳施药时机计算 - 温度: {}℃, 湿度: {}%, 风速: {}m/s, 降雨概率: {}%, 生长期: {}, 药剂: {}", 
                    currentTemperature, currentHumidity, windSpeed, rainProbability, growthStage, pesticideType);
            
            // 1. 评估当前时刻是否适宜施药
            boolean currentlyGood = evaluateCurrentConditions(
                currentTemperature, currentHumidity, windSpeed, rainProbability
            );
            
            // 2. 计算今明两天的最佳时间窗口
            List<TimeWindow> timeWindows = calculateTimeWindows(
                currentTemperature, currentHumidity, windSpeed, rainProbability, pesticideType
            );
            
            // 3. 评估生长期适宜性
            StageInfo stageInfo = evaluateGrowthStage(growthStage, pesticideType);
            
            // 4. 生成施药建议
            List<String> recommendations = generateRecommendations(
                currentlyGood, timeWindows, stageInfo, rainProbability
            );
            
            // 5. 生成注意事项
            List<String> precautions = generatePrecautions(
                currentTemperature, windSpeed, rainProbability
            );
            
            // 6. 构建结果
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("currentStatus", currentlyGood ? "当前适宜施药" : "当前不适宜施药");
            result.put("currentConditions", Map.of(
                "temperature", currentTemperature + "℃",
                "humidity", currentHumidity + "%",
                "windSpeed", windSpeed + "m/s",
                "rainProbability", rainProbability + "%"
            ));
            result.put("stageInfo", Map.of(
                "stage", growthStage,
                "suitability", stageInfo.getSuitability(),
                "notes", stageInfo.getNotes()
            ));
            result.put("optimalWindows", formatTimeWindows(timeWindows));
            result.put("recommendations", recommendations);
            result.put("precautions", precautions);
            
            log.info("✅ 施药时机计算完成 - 当前状态: {}, 最佳时段数: {}", 
                    currentlyGood ? "适宜" : "不适宜", timeWindows.size());
            
            return formatResult(result);
            
        } catch (Exception e) {
            log.error("❌ 施药时机计算失败", e);
            return "施药时机计算失败: " + e.getMessage();
        }
    }
    
    /**
     * 评估当前条件是否适宜施药
     */
    private boolean evaluateCurrentConditions(double temp, double humidity, 
                                             double wind, double rain) {
        // 温度：15-32℃适宜
        boolean tempOk = temp >= 15 && temp <= 32;
        
        // 湿度：40-85%适宜
        boolean humidityOk = humidity >= 40 && humidity <= 85;
        
        // 风速：< 3m/s适宜
        boolean windOk = wind < 3.0;
        
        // 降雨概率：< 30%适宜
        boolean rainOk = rain < 30;
        
        return tempOk && humidityOk && windOk && rainOk;
    }
    
    /**
     * 计算时间窗口
     */
    private List<TimeWindow> calculateTimeWindows(double temp, double humidity, 
                                                  double wind, double rain, 
                                                  String pesticideType) {
        List<TimeWindow> windows = new ArrayList<>();
        LocalDateTime now = LocalDateTime.now();
        
        // 今天的时间窗口
        if (now.getHour() < 10) {
            // 早晨窗口（6:00-10:00）
            double score = calculateWindowScore(temp, humidity, wind, rain, "早晨", pesticideType);
            windows.add(new TimeWindow(
                "今天 6:00-10:00",
                "早晨",
                score,
                "温度适中，露水未干，有利于药液附着"
            ));
        }
        
        // 傍晚窗口（16:00-19:00）
        double eveningScore = calculateWindowScore(temp - 2, humidity + 5, wind, rain, "傍晚", pesticideType);
        windows.add(new TimeWindow(
            now.getHour() < 16 ? "今天 16:00-19:00" : "明天 16:00-19:00",
            "傍晚",
            eveningScore,
            "温度下降，湿度适宜，有利于药效发挥"
        ));
        
        // 明天早晨窗口
        double tomorrowMorningScore = calculateWindowScore(temp - 1, humidity, wind * 0.8, rain * 0.7, "早晨", pesticideType);
        windows.add(new TimeWindow(
            "明天 6:00-10:00",
            "早晨",
            tomorrowMorningScore,
            "一天中最佳施药时段"
        ));
        
        // 按评分排序
        windows.sort((a, b) -> Double.compare(b.getScore(), a.getScore()));
        
        return windows.subList(0, Math.min(3, windows.size()));
    }
    
    /**
     * 计算时间窗口评分
     */
    private double calculateWindowScore(double temp, double humidity, double wind, 
                                       double rain, String period, String pesticideType) {
        double score = 100.0;
        
        // 温度因子（权重30%）
        if (temp < 15 || temp > 32) {
            score -= 30;
        } else if (temp < 20 || temp > 28) {
            score -= 15;
        }
        
        // 湿度因子（权重25%）
        if (humidity < 40 || humidity > 85) {
            score -= 25;
        } else if (humidity < 50 || humidity > 75) {
            score -= 10;
        }
        
        // 风速因子（权重25%）
        if (wind >= 3.0) {
            score -= 25;
        } else if (wind >= 2.0) {
            score -= 12;
        }
        
        // 降雨因子（权重20%）
        if (rain >= 30) {
            score -= 20;
        } else if (rain >= 15) {
            score -= 10;
        }
        
        // 时段加成
        if ("早晨".equals(period) || "傍晚".equals(period)) {
            score += 10;
        }
        
        // 药剂类型调整
        if ("杀菌剂".equals(pesticideType) && humidity > 70) {
            score += 5; // 杀菌剂在高湿度下效果更好
        }
        
        return Math.max(0, Math.min(100, score));
    }
    
    /**
     * 评估生长期适宜性
     */
    private StageInfo evaluateGrowthStage(String stage, String pesticideType) {
        Map<String, StageInfo> stageDatabase = new HashMap<>();
        
        stageDatabase.put("分蘖期", new StageInfo(
            "分蘖期", "高度适宜", "分蘖期是防治关键期，植株生长旺盛，吸收能力强"
        ));
        
        stageDatabase.put("拔节期", new StageInfo(
            "拔节期", "适宜", "拔节期注意选择内吸性药剂，避免影响茎秆发育"
        ));
        
        stageDatabase.put("孕穗期", new StageInfo(
            "孕穗期", "高度适宜", "孕穗期是病害高发期，需要重点防控"
        ));
        
        stageDatabase.put("抽穗期", new StageInfo(
            "抽穗期", "谨慎用药", "抽穗期避免使用刺激性强的药剂，防止影响授粉"
        ));
        
        stageDatabase.put("灌浆期", new StageInfo(
            "灌浆期", "适宜", "灌浆期注意安全间隔期，确保稻米安全"
        ));
        
        return stageDatabase.getOrDefault(stage, 
            new StageInfo(stage, "适宜", "根据实际生长情况确定用药方案")
        );
    }
    
    /**
     * 生成施药建议
     */
    private List<String> generateRecommendations(boolean currentlyGood, 
                                                 List<TimeWindow> windows,
                                                 StageInfo stageInfo,
                                                 double rainProb) {
        List<String> recommendations = new ArrayList<>();
        
        if (currentlyGood) {
            recommendations.add("当前条件适宜施药，可立即开始作业");
        } else {
            recommendations.add("当前条件不理想，建议等待更佳时机");
        }
        
        if (!windows.isEmpty()) {
            TimeWindow best = windows.get(0);
            recommendations.add(String.format("最佳施药时段：%s（适宜度：%.0f分）", 
                best.getPeriodName(), best.getScore()));
        }
        
        if (rainProb > 50) {
            recommendations.add("近期降雨概率较高，建议施药后24小时内无降雨");
        }
        
        if ("高度适宜".equals(stageInfo.getSuitability())) {
            recommendations.add("当前生长期是防治关键期，不要错过最佳防治时机");
        }
        
        recommendations.add("施药前检查喷雾器械，确保雾化效果良好");
        recommendations.add("配药时严格按照说明书推荐剂量，不可随意加大用量");
        
        return recommendations;
    }
    
    /**
     * 生成注意事项
     */
    private List<String> generatePrecautions(double temp, double wind, double rain) {
        List<String> precautions = new ArrayList<>();
        
        precautions.add("施药时穿戴好防护用品（口罩、手套、长袖衣物）");
        precautions.add("顺风喷雾，防止药液飘移到身上");
        
        if (temp > 30) {
            precautions.add("⚠️ 温度较高，避免中午高温时段施药，防止药害和中暑");
        }
        
        if (wind >= 2.0) {
            precautions.add("⚠️ 风速偏大，药液容易飘移，建议等风小时再施药");
        }
        
        if (rain > 30) {
            precautions.add("⚠️ 降雨概率较高，建议选择速效内吸性药剂");
        }
        
        precautions.add("施药后及时清洗器械和防护用品");
        precautions.add("施药后不要立即进入田间，至少等待2小时");
        precautions.add("记录施药日期和药剂名称，注意安全间隔期");
        
        return precautions;
    }
    
    /**
     * 格式化时间窗口
     */
    private List<Map<String, String>> formatTimeWindows(List<TimeWindow> windows) {
        List<Map<String, String>> formatted = new ArrayList<>();
        
        for (TimeWindow window : windows) {
            Map<String, String> map = new LinkedHashMap<>();
            map.put("time", window.getTimePeriod());
            map.put("period", window.getPeriodName());
            map.put("score", String.format("%.0f分", window.getScore()));
            map.put("suitability", getSuitabilityLevel(window.getScore()));
            map.put("reason", window.getReason());
            formatted.add(map);
        }
        
        return formatted;
    }
    
    /**
     * 获取适宜度等级
     */
    private String getSuitabilityLevel(double score) {
        if (score >= 85) {
            return "极佳";
        } else if (score >= 70) {
            return "适宜";
        } else if (score >= 50) {
            return "一般";
        } else {
            return "不建议";
        }
    }
    
    /**
     * 格式化结果输出
     */
    private String formatResult(Map<String, Object> result) {
        StringBuilder sb = new StringBuilder();
        sb.append("【最佳施药时机分析报告】\n\n");
        
        sb.append("当前状态: ").append(result.get("currentStatus")).append("\n\n");
        
        sb.append("当前环境条件:\n");
        @SuppressWarnings("unchecked")
        Map<String, String> conditions = (Map<String, String>) result.get("currentConditions");
        conditions.forEach((k, v) -> sb.append("  - ").append(k).append(": ").append(v).append("\n"));
        
        sb.append("\n生长期评估:\n");
        @SuppressWarnings("unchecked")
        Map<String, String> stageInfo = (Map<String, String>) result.get("stageInfo");
        sb.append("  - 生长期: ").append(stageInfo.get("stage")).append("\n");
        sb.append("  - 适宜性: ").append(stageInfo.get("suitability")).append("\n");
        sb.append("  - 说明: ").append(stageInfo.get("notes")).append("\n");
        
        sb.append("\n推荐施药时段:\n");
        @SuppressWarnings("unchecked")
        List<Map<String, String>> windows = (List<Map<String, String>>) result.get("optimalWindows");
        int rank = 1;
        for (Map<String, String> window : windows) {
            sb.append("\n  【第").append(rank++).append("选择】\n");
            sb.append("  时间: ").append(window.get("time")).append("\n");
            sb.append("  时段: ").append(window.get("period")).append("\n");
            sb.append("  评分: ").append(window.get("score")).append("\n");
            sb.append("  适宜度: ").append(window.get("suitability")).append("\n");
            sb.append("  原因: ").append(window.get("reason")).append("\n");
        }
        
        sb.append("\n施药建议:\n");
        @SuppressWarnings("unchecked")
        List<String> recommendations = (List<String>) result.get("recommendations");
        recommendations.forEach(r -> sb.append("  ✓ ").append(r).append("\n"));
        
        sb.append("\n注意事项:\n");
        @SuppressWarnings("unchecked")
        List<String> precautions = (List<String>) result.get("precautions");
        precautions.forEach(p -> sb.append("  ⚠ ").append(p).append("\n"));
        
        return sb.toString();
    }
    
    /**
     * 时间窗口类
     */
    private static class TimeWindow {
        private String timePeriod;
        private String periodName;
        private double score;
        private String reason;
        
        public TimeWindow(String timePeriod, String periodName, double score, String reason) {
            this.timePeriod = timePeriod;
            this.periodName = periodName;
            this.score = score;
            this.reason = reason;
        }
        
        public String getTimePeriod() { return timePeriod; }
        public String getPeriodName() { return periodName; }
        public double getScore() { return score; }
        public String getReason() { return reason; }
    }
    
    /**
     * 生长期信息类
     */
    private static class StageInfo {
        private String stage;
        private String suitability;
        private String notes;
        
        public StageInfo(String stage, String suitability, String notes) {
            this.stage = stage;
            this.suitability = suitability;
            this.notes = notes;
        }
        
        public String getStage() { return stage; }
        public String getSuitability() { return suitability; }
        public String getNotes() { return notes; }
    }
}


















