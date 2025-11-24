package org.example.toolmcp.tool;

import lombok.extern.slf4j.Slf4j;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.stereotype.Component;

import java.util.*;
import java.util.stream.Collectors;

/**
 * 病害相似度匹配算法工具
 * 
 * 功能：基于症状特征向量，使用余弦相似度算法匹配最相似的病害类型
 * 
 * 算法原理：
 * 1. 症状特征向量化：将文本症状描述转换为多维特征向量
 * 2. 余弦相似度计算：cos(θ) = (A·B) / (||A|| * ||B||)
 * 3. 加权匹配：不同症状权重不同（颜色>形状>位置）
 * 4. Top-N推荐：返回相似度最高的N个候选病害
 */
@Component
@Slf4j
public class DiseaseSimilarityMatcherTool {

    /**
     * 基于症状匹配最相似的病害
     * 
     * @param symptoms 症状描述（如：叶片有褐色斑点，边缘发黄，呈椭圆形）
     * @param location 发病部位（叶片/茎秆/穗部）
     * @param color 病斑颜色（褐色/黄色/灰白色等）
     * @param shape 病斑形状（圆形/椭圆形/条状/不规则）
     * @param topN 返回前N个最相似病害（默认3）
     * @return 相似病害匹配结果
     */
    @Tool(
        name = "match_disease_by_symptoms",
        description = "基于症状特征匹配最相似的病害。" +
                     "使用余弦相似度算法，根据症状描述、发病部位、颜色、形状等特征，" +
                     "智能匹配病害数据库中最相似的病害类型。" +
                     "返回相似度排名、匹配置信度和每个候选病害的详细信息。"
    )
    public String matchDiseaseBySimilarity(
            String symptoms,
            String location,
            String color,
            String shape,
            Integer topN
    ) {
        try {
            if (topN == null || topN <= 0) {
                topN = 3;
            }
            
            log.info("🔍 病害相似度匹配 - 症状: {}, 部位: {}, 颜色: {}, 形状: {}", 
                    symptoms, location, color, shape);
            
            // 1. 构建查询症状向量
            SymptomVector queryVector = buildSymptomVector(symptoms, location, color, shape);
            
            // 2. 获取病害数据库
            List<DiseaseProfile> diseaseDatabase = getDiseaseDatabase();
            
            // 3. 计算相似度并排序
            List<MatchResult> matches = diseaseDatabase.stream()
                .map(disease -> {
                    double similarity = calculateCosineSimilarity(queryVector, disease.getSymptomVector());
                    return new MatchResult(disease, similarity);
                })
                .sorted((a, b) -> Double.compare(b.getSimilarity(), a.getSimilarity()))
                .limit(topN)
                .collect(Collectors.toList());
            
            // 4. 生成匹配报告
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("querySymptoms", symptoms);
            result.put("totalDiseases", diseaseDatabase.size());
            result.put("topMatches", topN);
            
            List<Map<String, Object>> matchList = new ArrayList<>();
            int rank = 1;
            for (MatchResult match : matches) {
                Map<String, Object> matchInfo = new LinkedHashMap<>();
                matchInfo.put("rank", rank++);
                matchInfo.put("diseaseName", match.getDisease().getName());
                matchInfo.put("similarity", Math.round(match.getSimilarity() * 100) + "%");
                matchInfo.put("confidence", getConfidenceLevel(match.getSimilarity()));
                matchInfo.put("matchingFeatures", analyzeMatchingFeatures(queryVector, match.getDisease()));
                matchInfo.put("description", match.getDisease().getDescription());
                matchInfo.put("typicalSymptoms", match.getDisease().getTypicalSymptoms());
                matchList.add(matchInfo);
            }
            result.put("matches", matchList);
            
            log.info("✅ 匹配完成 - 最佳匹配: {}, 相似度: {}", 
                    matches.get(0).getDisease().getName(), 
                    String.format("%.2f%%", matches.get(0).getSimilarity() * 100));
            
            return formatResult(result);
            
        } catch (Exception e) {
            log.error("❌ 病害相似度匹配失败", e);
            return "病害匹配失败: " + e.getMessage();
        }
    }
    
    /**
     * 构建症状特征向量
     */
    private SymptomVector buildSymptomVector(String symptoms, String location, String color, String shape) {
        SymptomVector vector = new SymptomVector();
        
        // 部位特征
        vector.addFeature("location_leaf", location != null && location.contains("叶") ? 1.0 : 0.0);
        vector.addFeature("location_stem", location != null && location.contains("茎") ? 1.0 : 0.0);
        vector.addFeature("location_panicle", location != null && location.contains("穗") ? 1.0 : 0.0);
        
        // 颜色特征（权重较高）
        vector.addFeature("color_brown", color != null && color.contains("褐") ? 2.0 : 0.0);
        vector.addFeature("color_yellow", color != null && color.contains("黄") ? 2.0 : 0.0);
        vector.addFeature("color_white", color != null && color.contains("白") ? 2.0 : 0.0);
        vector.addFeature("color_black", color != null && color.contains("黑") ? 2.0 : 0.0);
        
        // 形状特征
        vector.addFeature("shape_round", shape != null && shape.contains("圆") ? 1.5 : 0.0);
        vector.addFeature("shape_ellipse", shape != null && shape.contains("椭圆") ? 1.5 : 0.0);
        vector.addFeature("shape_stripe", shape != null && shape.contains("条") ? 1.5 : 0.0);
        vector.addFeature("shape_irregular", shape != null && shape.contains("不规则") ? 1.5 : 0.0);
        
        // 症状文本特征
        if (symptoms != null) {
            vector.addFeature("symptom_spot", symptoms.contains("斑") ? 1.0 : 0.0);
            vector.addFeature("symptom_wilt", symptoms.contains("枯") ? 1.0 : 0.0);
            vector.addFeature("symptom_rot", symptoms.contains("腐") ? 1.0 : 0.0);
            vector.addFeature("symptom_lesion", symptoms.contains("病") ? 1.0 : 0.0);
            vector.addFeature("symptom_chlorosis", symptoms.contains("黄化") ? 1.0 : 0.0);
        }
        
        return vector;
    }
    
    /**
     * 计算余弦相似度
     */
    private double calculateCosineSimilarity(SymptomVector v1, SymptomVector v2) {
        double dotProduct = 0.0;
        double norm1 = 0.0;
        double norm2 = 0.0;
        
        Set<String> allFeatures = new HashSet<>();
        allFeatures.addAll(v1.getFeatures().keySet());
        allFeatures.addAll(v2.getFeatures().keySet());
        
        for (String feature : allFeatures) {
            double val1 = v1.getFeatures().getOrDefault(feature, 0.0);
            double val2 = v2.getFeatures().getOrDefault(feature, 0.0);
            
            dotProduct += val1 * val2;
            norm1 += val1 * val1;
            norm2 += val2 * val2;
        }
        
        if (norm1 == 0 || norm2 == 0) {
            return 0.0;
        }
        
        return dotProduct / (Math.sqrt(norm1) * Math.sqrt(norm2));
    }
    
    /**
     * 分析匹配特征
     */
    private List<String> analyzeMatchingFeatures(SymptomVector queryVector, DiseaseProfile disease) {
        List<String> matchingFeatures = new ArrayList<>();
        SymptomVector diseaseVector = disease.getSymptomVector();
        
        for (Map.Entry<String, Double> entry : queryVector.getFeatures().entrySet()) {
            String feature = entry.getKey();
            Double queryValue = entry.getValue();
            Double diseaseValue = diseaseVector.getFeatures().get(feature);
            
            if (queryValue != null && diseaseValue != null && 
                queryValue > 0 && diseaseValue > 0) {
                matchingFeatures.add(translateFeature(feature));
            }
        }
        
        return matchingFeatures.isEmpty() ? Arrays.asList("部分症状相似") : matchingFeatures;
    }
    
    /**
     * 翻译特征名称
     */
    private String translateFeature(String feature) {
        Map<String, String> translations = new HashMap<>();
        translations.put("location_leaf", "叶部发病");
        translations.put("location_stem", "茎秆发病");
        translations.put("location_panicle", "穗部发病");
        translations.put("color_brown", "褐色病斑");
        translations.put("color_yellow", "黄化症状");
        translations.put("color_white", "灰白色病斑");
        translations.put("color_black", "黑色病斑");
        translations.put("shape_round", "圆形病斑");
        translations.put("shape_ellipse", "椭圆形病斑");
        translations.put("shape_stripe", "条状病斑");
        translations.put("symptom_spot", "斑点症状");
        translations.put("symptom_wilt", "枯萎症状");
        
        return translations.getOrDefault(feature, feature);
    }
    
    /**
     * 获取置信度等级
     */
    private String getConfidenceLevel(double similarity) {
        if (similarity >= 0.8) {
            return "极高";
        } else if (similarity >= 0.6) {
            return "高";
        } else if (similarity >= 0.4) {
            return "中等";
        } else {
            return "较低";
        }
    }
    
    /**
     * 获取病害数据库
     */
    private List<DiseaseProfile> getDiseaseDatabase() {
        List<DiseaseProfile> database = new ArrayList<>();
        
        // 稻瘟病
        SymptomVector riceBlastVector = new SymptomVector();
        riceBlastVector.addFeature("location_leaf", 1.0);
        riceBlastVector.addFeature("color_brown", 2.0);
        riceBlastVector.addFeature("color_white", 2.0);
        riceBlastVector.addFeature("shape_ellipse", 1.5);
        riceBlastVector.addFeature("symptom_spot", 1.0);
        riceBlastVector.addFeature("symptom_lesion", 1.0);
        
        database.add(new DiseaseProfile(
            "稻瘟病",
            "真菌性病害，主要危害叶片、茎秆和穗部",
            Arrays.asList("叶片梭形病斑", "中央灰白色", "边缘褐色", "湿度大时有灰色霉层"),
            riceBlastVector
        ));
        
        // 纹枯病
        SymptomVector sheathBlightVector = new SymptomVector();
        sheathBlightVector.addFeature("location_stem", 1.0);
        sheathBlightVector.addFeature("color_brown", 2.0);
        sheathBlightVector.addFeature("shape_irregular", 1.5);
        sheathBlightVector.addFeature("symptom_spot", 1.0);
        sheathBlightVector.addFeature("symptom_rot", 1.0);
        
        database.add(new DiseaseProfile(
            "纹枯病",
            "真菌性病害，主要危害叶鞘和茎秆",
            Arrays.asList("叶鞘水渍状病斑", "云纹状花纹", "中部淡褐色", "边缘深褐色"),
            sheathBlightVector
        ));
        
        // 细菌性条斑病
        SymptomVector bacterialStreakVector = new SymptomVector();
        bacterialStreakVector.addFeature("location_leaf", 1.0);
        bacterialStreakVector.addFeature("color_brown", 2.0);
        bacterialStreakVector.addFeature("shape_stripe", 1.5);
        bacterialStreakVector.addFeature("symptom_spot", 1.0);
        bacterialStreakVector.addFeature("symptom_wilt", 1.0);
        
        database.add(new DiseaseProfile(
            "细菌性条斑病",
            "细菌性病害，主要危害叶片",
            Arrays.asList("叶片条状病斑", "沿叶脉扩展", "深褐色", "病斑透光"),
            bacterialStreakVector
        ));
        
        // 褐斑病
        SymptomVector brownSpotVector = new SymptomVector();
        brownSpotVector.addFeature("location_leaf", 1.0);
        brownSpotVector.addFeature("color_brown", 2.0);
        brownSpotVector.addFeature("shape_round", 1.5);
        brownSpotVector.addFeature("symptom_spot", 1.0);
        
        database.add(new DiseaseProfile(
            "褐斑病",
            "真菌性病害，主要危害叶片和穗部",
            Arrays.asList("叶片褐色病斑", "圆形或椭圆形", "有黄色晕圈", "严重时叶片枯死"),
            brownSpotVector
        ));
        
        // 稻曲病
        SymptomVector falseSmutVector = new SymptomVector();
        falseSmutVector.addFeature("location_panicle", 1.0);
        falseSmutVector.addFeature("color_yellow", 2.0);
        falseSmutVector.addFeature("color_black", 2.0);
        falseSmutVector.addFeature("shape_round", 1.5);
        
        database.add(new DiseaseProfile(
            "稻曲病",
            "真菌性病害，主要危害穗部",
            Arrays.asList("谷粒变成墨绿色球状物", "后期破裂露出黑色粉末", "影响产量和品质"),
            falseSmutVector
        ));
        
        return database;
    }
    
    /**
     * 格式化结果输出
     */
    private String formatResult(Map<String, Object> result) {
        StringBuilder sb = new StringBuilder();
        sb.append("【病害相似度匹配报告】\n\n");
        sb.append("查询症状: ").append(result.get("querySymptoms")).append("\n");
        sb.append("数据库规模: ").append(result.get("totalDiseases")).append(" 种病害\n");
        sb.append("返回结果: Top ").append(result.get("topMatches")).append("\n\n");
        
        @SuppressWarnings("unchecked")
        List<Map<String, Object>> matches = (List<Map<String, Object>>) result.get("matches");
        
        for (Map<String, Object> match : matches) {
            sb.append("═══ 第 ").append(match.get("rank")).append(" 位 ═══\n");
            sb.append("病害名称: ").append(match.get("diseaseName")).append("\n");
            sb.append("相似度: ").append(match.get("similarity")).append("\n");
            sb.append("匹配置信度: ").append(match.get("confidence")).append("\n");
            
            sb.append("匹配特征: ");
            @SuppressWarnings("unchecked")
            List<String> features = (List<String>) match.get("matchingFeatures");
            sb.append(String.join(", ", features)).append("\n");
            
            sb.append("病害描述: ").append(match.get("description")).append("\n");
            
            sb.append("典型症状:\n");
            @SuppressWarnings("unchecked")
            List<String> symptoms = (List<String>) match.get("typicalSymptoms");
            symptoms.forEach(s -> sb.append("  • ").append(s).append("\n"));
            
            sb.append("\n");
        }
        
        sb.append("建议: 相似度最高的病害最有可能是实际病害，但仍建议结合其他症状和专家意见综合判断。");
        
        return sb.toString();
    }
    
    /**
     * 症状向量类
     */
    private static class SymptomVector {
        private Map<String, Double> features = new HashMap<>();
        
        public void addFeature(String name, double value) {
            features.put(name, value);
        }
        
        public Map<String, Double> getFeatures() {
            return features;
        }
    }
    
    /**
     * 病害档案类
     */
    private static class DiseaseProfile {
        private String name;
        private String description;
        private List<String> typicalSymptoms;
        private SymptomVector symptomVector;
        
        public DiseaseProfile(String name, String description, 
                            List<String> typicalSymptoms, SymptomVector symptomVector) {
            this.name = name;
            this.description = description;
            this.typicalSymptoms = typicalSymptoms;
            this.symptomVector = symptomVector;
        }
        
        public String getName() { return name; }
        public String getDescription() { return description; }
        public List<String> getTypicalSymptoms() { return typicalSymptoms; }
        public SymptomVector getSymptomVector() { return symptomVector; }
    }
    
    /**
     * 匹配结果类
     */
    private static class MatchResult {
        private DiseaseProfile disease;
        private double similarity;
        
        public MatchResult(DiseaseProfile disease, double similarity) {
            this.disease = disease;
            this.similarity = similarity;
        }
        
        public DiseaseProfile getDisease() { return disease; }
        public double getSimilarity() { return similarity; }
    }
}


















