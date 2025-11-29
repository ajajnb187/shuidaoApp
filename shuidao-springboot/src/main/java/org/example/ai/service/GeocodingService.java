package org.example.ai.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import lombok.extern.slf4j.Slf4j;

/**
 * 地理编码服务
 * 使用高德地图API进行GPS坐标到地址的转换
 */
@Slf4j
@Service
public class GeocodingService {

    @Value("${amap.api.key:}")
    private String amapApiKey;

    private final RestTemplate restTemplate = new RestTemplate();
    private final ObjectMapper objectMapper = new ObjectMapper();
    
    /**
     * 获取用户IP地址的大概位置（备选方案）
     * 当前端无法获取GPS时使用
     */
    public String getLocationByIP() {
        log.info("🌐 [备选] 开始通过IP获取大概位置...");
        
        try {
            // 1. 获取公网IP
            String publicIP = getPublicIP();
            if (publicIP == null || publicIP.isEmpty()) {
                log.warn("⚠️ 无法获取公网IP");
                return "未知位置";
            }
            
            log.info("🌐 [备选] 获取到公网IP: {}", publicIP);
            
            // 2. 通过高德地图IP定位API获取位置
            return getLocationByIPFromAmap(publicIP);
            
        } catch (Exception e) {
            log.error("❌ [备选] IP定位失败: {}", e.getMessage(), e);
            return "未知位置";
        }
    }
    
    /**
     * 获取公网IP地址
     */
    private String getPublicIP() {
        try {
            // 使用多个IP查询服务作为备选
            String[] ipServices = {
                "https://api.ipify.org",
                "https://ipinfo.io/ip",
                "https://icanhazip.com"
            };
            
            for (String service : ipServices) {
                try {
                    String ip = restTemplate.getForObject(service, String.class);
                    if (ip != null && !ip.trim().isEmpty()) {
                        return ip.trim();
                    }
                } catch (Exception e) {
                    log.warn("⚠️ IP服务 {} 失败: {}", service, e.getMessage());
                }
            }
            
        } catch (Exception e) {
            log.error("❌ 获取公网IP异常: {}", e.getMessage());
        }
        
        return null;
    }
    
    /**
     * 通过高德地图IP定位API获取位置
     */
    private String getLocationByIPFromAmap(String ip) {
        if (amapApiKey == null || amapApiKey.isEmpty() || "YOUR_AMAP_API_KEY_HERE".equals(amapApiKey)) {
            log.warn("⚠️ 高德地图API Key未配置，无法进行IP定位");
            return "未知位置";
        }
        
        try {
            // 高德地图IP定位API
            String url = String.format(
                "https://restapi.amap.com/v3/ip?key=%s&ip=%s",
                amapApiKey, ip
            );
            
            log.info("🌐 [备选] 调用高德IP定位API: {}", url.replace(amapApiKey, "***KEY***"));
            
            String response = restTemplate.getForObject(url, String.class);
            
            if (response != null) {
                return parseAmapIPResponse(response);
            }
            
        } catch (Exception e) {
            log.error("❌ [备选] 高德IP定位API调用失败: {}", e.getMessage(), e);
        }
        
        return "未知位置";
    }
    
    /**
     * 解析高德地图IP定位API响应
     */
    private String parseAmapIPResponse(String response) {
        try {
            JsonNode root = objectMapper.readTree(response);
            String status = root.path("status").asText();
            
            if ("1".equals(status)) {
                String province = root.path("province").asText("");
                String city = root.path("city").asText("");
                
                // 拼接省市
                StringBuilder location = new StringBuilder();
                if (!province.isEmpty() && !province.equals(city)) {
                    location.append(province);
                }
                if (!city.isEmpty()) {
                    location.append(city);
                }
                
                String result = location.toString();
                log.info("✅ [备选] IP定位成功: {}", result);
                return result.isEmpty() ? "未知位置" : result;
                
            } else {
                String info = root.path("info").asText("");
                log.warn("⚠️ [备选] 高德IP定位API返回错误: {}", info);
            }
            
        } catch (Exception e) {
            log.error("❌ [备选] 解析IP定位响应失败: {}", e.getMessage(), e);
        }
        
        return "未知位置";
    }

    /**
     * 逆地理编码（GPS坐标转地址）
     * 
     * @param lat 纬度
     * @param lng 经度
     * @return 地址信息（市级）
     */
    public String reverseGeocode(Double lat, Double lng) {
        log.info("\ud83d\udccd [步骤1] 开始逆地理编码 - 纬度: {}, 经度: {}", lat, lng);
        log.info("\ud83d\udd11 [步骤2] 高德API Key: {}", amapApiKey != null && !amapApiKey.isEmpty() ? "✅ 已配置" : "❌ 未配置");

        // 检查API Key
        if (amapApiKey == null || amapApiKey.isEmpty() || "YOUR_AMAP_API_KEY_HERE".equals(amapApiKey)) {
            log.error("❌ 高德地图API Key未配置或配置错误！请在application.yml中配置amap.api.key");
            return null;
        }

        try {
            // 调用高德地图API
            // 文档: https://lbs.amap.com/api/webservice/guide/api/georegeo
            String url = String.format(
                "https://restapi.amap.com/v3/geocode/regeo?key=%s&location=%f,%f&poitype=&radius=1000&extensions=base&batch=false&roadlevel=0",
                amapApiKey, lng, lat  // 注意：高德地图是 经度,纬度 的顺序
            );

            log.info("🌐 [步骤3] 调用高德地图API: {}", url.replace(amapApiKey, "***KEY***"));

            String response = restTemplate.getForObject(url, String.class);
            log.info("�\udce5 [步骤4] 收到高德API响应，长度: {}", response != null ? response.length() : 0);
            
            if (response != null) {
                String result = parseAmapResponse(response);
                log.info("🎉 [步骤5] 逆地理编码完成，结果: {}", result);
                return result;
            } else {
                log.warn("⚠️ 高德API返回空响应");
            }
        } catch (Exception e) {
            log.error("❌ 调用高德地图API异常: {}", e.getMessage(), e);
        }

        // 失败时返回坐标
        String fallback = String.format("%.4f,%.4f", lat, lng);
        log.warn("⚠️ 使用备选方案，返回坐标: {}", fallback);
        return fallback;
    }

    /**
     * 解析高德地图API响应
     */
    private String parseAmapResponse(String response) {
        log.info("�\udcdd [解析1] 开始解析高德API响应");
        try {
            JsonNode root = objectMapper.readTree(response);
            String status = root.path("status").asText();
            log.info("�\udcdd [解析2] API状态: {}", status);

            if ("1".equals(status)) {
                JsonNode addressComponent = root.path("regeocode").path("addressComponent");
                
                // 获取市级地址：省 + 市
                String province = addressComponent.path("province").asText("");
                String city = addressComponent.path("city").asText("");
                String district = addressComponent.path("district").asText("");
                
                log.info("�\udccd [解析3] 解析出地址组件 - 省: {}, 市: {}, 区: {}", province, city, district);

                // 拼接地址
                StringBuilder address = new StringBuilder();
                
                // 如果city为空数组或空字符串（直辖市情况）
                if (city.isEmpty() || "[]".equals(city)) {
                    // 直辖市：省就是市，添加区
                    address.append(province);
                    if (!district.isEmpty()) {
                        address.append(district);
                    }
                } else {
                    // 普通城市：省 + 市
                    if (!province.isEmpty() && !province.equals(city)) {
                        address.append(province);
                    }
                    address.append(city);
                }

                String result = address.toString();
                log.info("✅ [解析4] 地址解析成功: {}", result);
                return result.isEmpty() ? null : result;
            } else {
                String info = root.path("info").asText("");
                String infoCode = root.path("infocode").asText("");
                log.warn("⚠️ 高德地图API返回错误 - 代码: {}, 信息: {}", infoCode, info);
                log.warn("⚠️ 完整响应: {}", response);
            }
        } catch (Exception e) {
            log.error("❌ 解析高德地图响应异常: {}", e.getMessage(), e);
            log.error("❌ 原始响应: {}", response);
        }
        
        return null;
    }

    /**
     * 备用方案：使用百度地图API
     * 如果需要使用百度地图，可以实现此方法
     */
    @SuppressWarnings("unused")
    private String reverseGeocodeByBaidu(double lat, double lng, String baiduApiKey) {
        // 百度地图API实现（可选）
        // 文档: https://lbsyun.baidu.com/index.php?title=webapi/guide/webservice-geocoding-abroad
        return null;
    }
}
