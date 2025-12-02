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
     * 
     * @param request HTTP请求对象，用于获取用户真实IP
     * @return 位置信息
     */
    public String getLocationByIP(jakarta.servlet.http.HttpServletRequest request) {
        log.info("🌐 [备选] 开始通过IP获取大概位置...");
        
        try {
            // 1. 从请求头获取用户真实IP
            String userIP = org.example.ai.utils.IpUtils.getRealIp(request);
            
            if (userIP == null || userIP.isEmpty() || "unknown".equals(userIP)) {
                log.warn("⚠️ 无法从请求获取用户IP，尝试获取服务器公网IP");
                userIP = getPublicIP();
            } else {
                // 2. 检测是否为内网IP（本地开发环境）
                if (org.example.ai.utils.IpUtils.isInternalIp(userIP)) {
                    log.warn("⚠️ 检测到内网IP: {}（本地开发环境），改为获取服务器公网IP", userIP);
                    String publicIP = getPublicIP();
                    if (publicIP != null && !publicIP.isEmpty()) {
                        log.info("✅ 成功获取服务器公网IP: {}", publicIP);
                        userIP = publicIP;
                    } else {
                        log.error("❌ 无法获取服务器公网IP，使用内网IP尝试（可能失败）");
                    }
                }
            }
            
            if (userIP == null || userIP.isEmpty()) {
                log.warn("⚠️ 无法获取任何IP地址");
                return null;
            }
            
            log.info("🌐 [定位] 使用IP进行定位: {}", userIP);
            
            // 3. 通过高德地图IP定位API获取位置
            return getLocationByIPFromAmap(userIP);
            
        } catch (Exception e) {
            log.error("❌ [备选] IP定位失败: {}", e.getMessage(), e);
            return null;
        }
    }
    
    /**
     * 通过IP字符串获取大概位置（用于异步场景）
     * @param clientIp 客户端IP地址
     * @return 位置信息
     */
    public String getLocationByIP(String clientIp) {
        log.info("🌐 [异步定位] 开始通过IP获取大概位置...");
        
        try {
            String userIP = clientIp;
            
            if (userIP == null || userIP.isEmpty() || "unknown".equals(userIP)) {
                log.warn("⚠️ IP地址无效，尝试获取服务器公网IP");
                userIP = getPublicIP();
            } else {
                // 检测是否为内网IP（本地开发环境）
                if (org.example.ai.utils.IpUtils.isInternalIp(userIP)) {
                    log.warn("⚠️ 检测到内网IP: {}（本地开发环境），改为获取服务器公网IP", userIP);
                    String publicIP = getPublicIP();
                    if (publicIP != null && !publicIP.isEmpty()) {
                        log.info("✅ 成功获取服务器公网IP: {}", publicIP);
                        userIP = publicIP;
                    } else {
                        log.error("❌ 无法获取服务器公网IP，使用内网IP尝试（可能失败）");
                    }
                }
            }
            
            if (userIP == null || userIP.isEmpty()) {
                log.warn("⚠️ 无法获取任何IP地址");
                return null;
            }
            
            log.info("🌐 [异步定位] 使用IP进行定位: {}", userIP);
            
            // 通过高德地图IP定位API获取位置
            return getLocationByIPFromAmap(userIP);
            
        } catch (Exception e) {
            log.error("❌ [异步定位] IP定位失败: {}", e.getMessage(), e);
            return null;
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
            // 高德Key未配置时，直接尝试备用方式
            return getLocationByIPFromFallback(ip);
        }
        
        try {
            // 高德地图IP定位API
            String url = String.format(
                "https://restapi.amap.com/v3/ip?key=%s&ip=%s",
                amapApiKey, ip
            );
            
            log.info("🌐 [主要] 调用高德IP定位API: {}", url.replace(amapApiKey, "***KEY***"));
            
            String response = restTemplate.getForObject(url, String.class);
            
            log.info("📥 [主要] 高德API原始响应: {}", response);
            
            if (response != null) {
                String result = parseAmapIPResponse(response);
                // 如果高德返回null或"未知位置"，尝试备用方式
                if (result == null || "未知位置".equals(result)) {
                    log.info("🔄 [切换] 高德IP定位失败，尝试备用定位服务...");
                    return getLocationByIPFromFallback(ip);
                }
                return result;
            }
            
        } catch (Exception e) {
            log.error("❌ [主要] 高德IP定位API调用失败: {}", e.getMessage(), e);
        }
        
        // 高德失败，尝试备用方式
        log.info("🔄 [切换] 高德IP定位异常，尝试备用定位服务...");
        return getLocationByIPFromFallback(ip);
    }
    
    /**
     * 备用IP定位方式：使用第三方公网IP定位服务
     * 当高德IP定位失败时使用
     */
    private String getLocationByIPFromFallback(String ip) {
        log.info("🌐 [备用] 开始使用第三方IP定位服务...");
        
        // 尝试多个备用服务
        String result = null;
        
        // 1. 尝试 ipapi.co（无需Key，免费，有限额）
        result = tryIpapiCo(ip);
        if (result != null && !"未知位置".equals(result)) {
            return result;
        }
        
        // 2. 尝试 ip-api.com（无需Key，免费）
        result = tryIpApi(ip);
        if (result != null && !"未知位置".equals(result)) {
            return result;
        }
        
        log.warn("⚠️ [备用] 所有备用IP定位服务均失败");
        return "未知位置";
    }
    
    /**
     * 尝试使用 ipapi.co 进行IP定位
     */
    private String tryIpapiCo(String ip) {
        try {
            String url = String.format("https://ipapi.co/%s/json/", ip);
            log.info("🌐 [备用1] 调用 ipapi.co API: {}", url);
            
            String response = restTemplate.getForObject(url, String.class);
            log.info("📥 [备用1] ipapi.co 原始响应: {}", response);
            
            if (response != null) {
                JsonNode root = objectMapper.readTree(response);
                String regionName = root.path("region").asText("");
                String city = root.path("city").asText("");
                String error = root.path("error").asText("");
                
                if (!error.isEmpty()) {
                    log.warn("⚠️ [备用1] ipapi.co 返回错误: {}", error);
                    return null;
                }
                
                log.info("🔍 [备用1] ipapi.co 返回 - 省: '{}', 市: '{}'", regionName, city);
                
                StringBuilder location = new StringBuilder();
                if (!regionName.isEmpty()) {
                    location.append(regionName);
                }
                if (!city.isEmpty() && !city.equals(regionName)) {
                    location.append(city);
                }
                
                String result = location.toString();
                if (!result.isEmpty()) {
                    log.info("✅ [备用1] ipapi.co 定位成功: {}", result);
                    return result;
                }
            }
            
        } catch (Exception e) {
            log.warn("⚠️ [备用1] ipapi.co 调用失败: {}", e.getMessage());
        }
        
        return null;
    }
    
    /**
     * 尝试使用 ip-api.com 进行IP定位
     */
    private String tryIpApi(String ip) {
        try {
            String url = String.format("http://ip-api.com/json/%s?lang=zh-CN", ip);
            log.info("🌐 [备用2] 调用 ip-api.com API: {}", url);
            
            String response = restTemplate.getForObject(url, String.class);
            log.info("📥 [备用2] ip-api.com 原始响应: {}", response);
            
            if (response != null) {
                JsonNode root = objectMapper.readTree(response);
                String status = root.path("status").asText("");
                
                if ("success".equals(status)) {
                    String regionName = root.path("regionName").asText("");
                    String city = root.path("city").asText("");
                    
                    log.info("🔍 [备用2] ip-api.com 返回 - 省: '{}', 市: '{}'", regionName, city);
                    
                    StringBuilder location = new StringBuilder();
                    if (!regionName.isEmpty()) {
                        location.append(regionName);
                    }
                    if (!city.isEmpty() && !city.equals(regionName)) {
                        location.append(city);
                    }
                    
                    String result = location.toString();
                    if (!result.isEmpty()) {
                        log.info("✅ [备用2] ip-api.com 定位成功: {}", result);
                        return result;
                    }
                } else {
                    String message = root.path("message").asText("");
                    log.warn("⚠️ [备用2] ip-api.com 返回错误: {}", message);
                }
            }
            
        } catch (Exception e) {
            log.warn("⚠️ [备用2] ip-api.com 调用失败: {}", e.getMessage());
        }
        
        return null;
    }
    
    /**
     * 解析高德地图IP定位API响应
     */
    private String parseAmapIPResponse(String response) {
        try {
            JsonNode root = objectMapper.readTree(response);
            String status = root.path("status").asText();
            
            if ("1".equals(status)) {
                JsonNode provinceNode = root.path("province");
                JsonNode cityNode = root.path("city");
                
                // 处理空数组[]的情况
                String province = "";
                String city = "";
                
                if (!provinceNode.isMissingNode() && !provinceNode.isArray()) {
                    province = provinceNode.asText("");
                }
                
                if (!cityNode.isMissingNode() && !cityNode.isArray()) {
                    city = cityNode.asText("");
                }
                
                log.info("🔍 [备选] 高德API返回 - 省: '{}', 市: '{}'", province, city);
                
                // 拼接省市
                StringBuilder location = new StringBuilder();
                
                // 处理各种情况
                if (!province.isEmpty() && !city.isEmpty()) {
                    // 都不为空
                    if (province.equals(city)) {
                        // 省市相同（如直辖市），只取一个
                        location.append(province);
                        log.info("🏙️ [备选] 检测到直辖市或省市相同: {}", province);
                    } else {
                        // 省市不同，拼接
                        location.append(province).append(city);
                        log.info("🏙️ [备选] 省市拼接: {}{}", province, city);
                    }
                } else if (!province.isEmpty()) {
                    // 只有省
                    location.append(province);
                    log.info("🏙️ [备选] 只有省信息: {}", province);
                } else if (!city.isEmpty()) {
                    // 只有市
                    location.append(city);
                    log.info("🏙️ [备选] 只有市信息: {}", city);
                } else {
                    log.warn("⚠️ [备选] 省市信息都为空！");
                }
                
                String result = location.toString();
                if (result.isEmpty()) {
                    log.warn("⚠️ [备选] IP定位解析结果为空");
                    log.info("💡 [备选] 该IP可能是服务器IP或不在高德IP库中");
                    log.info("💡 [备选] 建议：使用真实用户IP测试，或在前端启用GPS定位");
                    // 当IP无法定位时，返回null让上层决定是否使用默认位置
                    return null;
                }
                
                log.info("✅ [备选] IP定位成功: {}", result);
                return result;
                
            } else {
                String info = root.path("info").asText("");
                log.warn("⚠️ [备选] 高德IP定位API返回错误: {}", info);
                log.warn("⚠️ [备选] 完整响应: {}", response);
            }
            
        } catch (Exception e) {
            log.error("❌ [备选] 解析IP定位响应失败: {}", e.getMessage(), e);
            log.error("❌ [备选] 原始响应: {}", response);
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
