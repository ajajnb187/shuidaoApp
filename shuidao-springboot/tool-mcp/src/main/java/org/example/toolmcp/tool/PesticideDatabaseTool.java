package org.example.toolmcp.tool;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import lombok.extern.slf4j.Slf4j;
import org.example.toolmcp.entity.Pesticide;
import org.example.toolmcp.mapper.PesticideMapper;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.List;

/**
 * 农药数据库操作工具
 * AI可以使用此工具查询农药信息并进行成本计算
 */
@Slf4j
@Component
public class PesticideDatabaseTool {

    @Autowired
    private PesticideMapper pesticideMapper;

    /**
     * 查询所有推荐的农药列表
     * @return 农药列表的JSON字符串
     */
    @Tool(description = "查询数据库中所有推荐的农药信息，返回农药列表")
    public String getAllRecommendedPesticides() {
        log.info("[AI Tool] 查询所有推荐的农药");
        
        try {
            List<Pesticide> pesticides = pesticideMapper.getAllRecommended();
            
            log.info("[AI Tool] 查询到 {} 条农药记录", pesticides.size());
            return formatPesticidesList(pesticides);
            
        } catch (Exception e) {
            log.error("[AI Tool] 查询农药失败", e);
            return "查询失败: " + e.getMessage();
        }
    }

    /**
     * 根据病虫害名称搜索农药
     * @param diseaseOrPestName 病虫害名称
     * @return 匹配的农药列表
     */
    @Tool(description = "根据病虫害名称（如稻瘟病、稻飞虱等）在数据库中搜索适用的农药")
    public String searchPesticidesByDisease(
            @ToolParam(description = "病虫害名称，如稻瘟病、稻飞虱、二化螟等") String diseaseOrPestName) {
        
        log.info("[AI Tool] 搜索针对病虫害的农药: {}", diseaseOrPestName);
        
        try {
            List<Pesticide> pesticides = pesticideMapper.findByTargetPest(diseaseOrPestName);
            
            if (pesticides.isEmpty()) {
                return "未找到针对'" + diseaseOrPestName + "'的农药，请尝试其他关键词或查看所有农药列表";
            }
            
            log.info("[AI Tool] 找到 {} 条相关农药", pesticides.size());
            return formatPesticidesList(pesticides);
            
        } catch (Exception e) {
            log.error("[AI Tool] 搜索农药失败", e);
            return "搜索失败: " + e.getMessage();
        }
    }

    /**
     * 根据农药名称搜索
     * @param pesticideName 农药名称关键词
     * @return 匹配的农药列表
     */
    @Tool(description = "根据农药名称关键词在数据库中搜索农药信息")
    public String searchPesticidesByName(
            @ToolParam(description = "农药名称关键词") String pesticideName) {
        
        log.info("[AI Tool] 搜索农药名称: {}", pesticideName);
        
        try {
            List<Pesticide> pesticides = pesticideMapper.searchPesticides(pesticideName);
            
            if (pesticides.isEmpty()) {
                return "未找到名称包含'" + pesticideName + "'的农药";
            }
            
            log.info("[AI Tool] 找到 {} 条相关农药", pesticides.size());
            return formatPesticidesList(pesticides);
            
        } catch (Exception e) {
            log.error("[AI Tool] 搜索农药失败", e);
            return "搜索失败: " + e.getMessage();
        }
    }

    /**
     * 计算指定农药在给定面积下的使用成本
     * @param pesticideId 农药ID
     * @param fieldAreaMu 农田面积（亩）
     * @return 成本计算结果
     */
    @Tool(description = "计算指定农药在给定田地面积下的使用成本，包括用量和总价")
    public String calculatePesticideCost(
            @ToolParam(description = "农药ID") long pesticideId,
            @ToolParam(description = "农田面积，单位：亩") double fieldAreaMu) {
        
        log.info("[AI Tool] 计算农药成本 - ID: {}, 面积: {}亩", pesticideId, fieldAreaMu);
        
        try {
            Pesticide pesticide = pesticideMapper.selectById(pesticideId);
            
            if (pesticide == null) {
                return "未找到ID为 " + pesticideId + " 的农药";
            }
            
            String name = pesticide.getName();
            double unitPrice = pesticide.getUnitPrice().doubleValue();
            String specification = pesticide.getSpecification();
            String dosage = pesticide.getDosage();
            
            // 解析用法用量
            double dosagePerMu = parseDosage(dosage);
            
            // 解析规格
            double specValue = parseSpecification(specification);
            
            // 计算总用量
            double totalDosage = dosagePerMu * fieldAreaMu;
            
            // 计算需要购买的数量（向上取整）
            int quantity = (int) Math.ceil(totalDosage / specValue);
            
            // 计算总成本
            double totalCost = unitPrice * quantity;
            double costPerMu = totalCost / fieldAreaMu;
            
            String result = String.format(
                "【成本计算】\n" +
                "农药名称：%s\n" +
                "单价：%.2f元/%s\n" +
                "每亩用量：%.2f%s\n" +
                "农田面积：%.2f亩\n" +
                "总用量：%.2f%s\n" +
                "需购买数量：%d瓶/袋\n" +
                "总成本：%.2f元\n" +
                "每亩成本：%.2f元",
                name, unitPrice, specification,
                dosagePerMu, extractUnit(dosage),
                fieldAreaMu,
                totalDosage, extractUnit(dosage),
                quantity,
                totalCost,
                costPerMu
            );
            
            log.info("[AI Tool] 成本计算完成: {}元", totalCost);
            return result;
            
        } catch (Exception e) {
            log.error("[AI Tool] 计算成本失败", e);
            return "计算失败: " + e.getMessage();
        }
    }

    /**
     * 获取农药详细信息
     * @param pesticideId 农药ID
     * @return 农药详细信息
     */
    @Tool(description = "根据农药ID获取该农药的详细信息，包括使用方法、注意事项等")
    public String getPesticideDetails(
            @ToolParam(description = "农药ID") long pesticideId) {
        
        log.info("[AI Tool] 查询农药详情 - ID: {}", pesticideId);
        
        try {
            Pesticide pesticide = pesticideMapper.selectById(pesticideId);
            
            if (pesticide == null) {
                return "未找到ID为 " + pesticideId + " 的农药";
            }
            
            StringBuilder details = new StringBuilder();
            details.append("【农药详细信息】\n");
            details.append("名称：").append(pesticide.getName()).append("\n");
            details.append("类型：").append(pesticide.getType()).append("\n");
            details.append("主要成分：").append(pesticide.getIngredient()).append("\n");
            details.append("适用病虫害：").append(pesticide.getTargetPests()).append("\n");
            details.append("价格：").append(pesticide.getUnitPrice()).append("元/")
                   .append(pesticide.getSpecification()).append("\n");
            details.append("用法用量：").append(pesticide.getDosage()).append("\n");
            details.append("使用方法：").append(pesticide.getUsageMethod()).append("\n");
            details.append("安全间隔期：").append(pesticide.getSafetyInterval()).append("天\n");
            details.append("厂家：").append(pesticide.getManufacturer()).append("\n");
            
            if (pesticide.getDescription() != null) {
                details.append("说明：").append(pesticide.getDescription()).append("\n");
            }
            
            if (pesticide.getPrecautions() != null) {
                details.append("注意事项：").append(pesticide.getPrecautions()).append("\n");
            }
            
            return details.toString();
            
        } catch (Exception e) {
            log.error("[AI Tool] 查询农药详情失败", e);
            return "查询失败: " + e.getMessage();
        }
    }

    /**
     * 格式化农药列表为可读字符串
     */
    private String formatPesticidesList(List<Pesticide> pesticides) {
        if (pesticides.isEmpty()) {
            return "未找到相关农药";
        }
        
        StringBuilder sb = new StringBuilder();
        sb.append(String.format("找到 %d 种农药：\n\n", pesticides.size()));
        
        int index = 1;
        for (Pesticide p : pesticides) {
            sb.append(String.format("%d. %s (ID: %s)\n", index++, p.getName(), p.getId()));
            sb.append(String.format("   类型：%s\n", p.getType()));
            sb.append(String.format("   适用：%s\n", p.getTargetPests()));
            sb.append(String.format("   价格：%s元/%s\n", p.getUnitPrice(), p.getSpecification()));
            sb.append(String.format("   用量：%s\n", p.getDosage()));
            
            if (p.getDescription() != null) {
                sb.append(String.format("   说明：%s\n", p.getDescription()));
            }
            sb.append("\n");
        }
        
        return sb.toString();
    }

    /**
     * 解析用法用量字符串，提取数值
     */
    private double parseDosage(String dosage) {
        if (dosage == null || dosage.trim().isEmpty()) {
            return 50.0; // 默认值
        }
        
        try {
            // 提取数字部分（支持 "50-100ml/亩" 格式，取平均值）
            String numStr = dosage.replaceAll("[^0-9.-]", " ").trim();
            String[] parts = numStr.split("\\s+");
            
            if (parts.length >= 2) {
                // 有范围，取平均值
                double min = Double.parseDouble(parts[0]);
                double max = Double.parseDouble(parts[1]);
                return (min + max) / 2;
            } else if (parts.length == 1) {
                return Double.parseDouble(parts[0]);
            }
        } catch (Exception e) {
            log.warn("解析用法用量失败: {}", dosage);
        }
        
        return 50.0; // 默认值
    }

    /**
     * 解析规格字符串，提取数值
     */
    private double parseSpecification(String spec) {
        if (spec == null || spec.trim().isEmpty()) {
            return 500.0; // 默认值
        }
        
        try {
            // 提取数字部分
            String numStr = spec.replaceAll("[^0-9.]", "");
            double value = Double.parseDouble(numStr);
            
            // 如果是千克单位，转换为毫升（假设1kg ≈ 1000ml）
            if (spec.toLowerCase().contains("kg") || spec.toLowerCase().contains("公斤")) {
                value = value * 1000;
            }
            
            return value;
        } catch (Exception e) {
            log.warn("解析规格失败: {}", spec);
            return 500.0; // 默认值
        }
    }

    /**
     * 从用法用量中提取单位
     */
    private String extractUnit(String dosage) {
        if (dosage == null) return "";
        
        if (dosage.toLowerCase().contains("ml")) return "ml";
        if (dosage.toLowerCase().contains("g")) return "g";
        if (dosage.toLowerCase().contains("kg")) return "kg";
        
        return "";
    }
}
