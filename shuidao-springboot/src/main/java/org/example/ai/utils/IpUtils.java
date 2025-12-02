package org.example.ai.utils;

import jakarta.servlet.http.HttpServletRequest;
import lombok.extern.slf4j.Slf4j;

/**
 * IP地址工具类
 * 用于获取用户真实IP地址（处理代理、负载均衡等情况）
 */
@Slf4j
public class IpUtils {
    
    private static final String UNKNOWN = "unknown";
    private static final String LOCALHOST_IPV4 = "127.0.0.1";
    private static final String LOCALHOST_IPV6 = "0:0:0:0:0:0:0:1";
    private static final int IP_MAX_LENGTH = 15;
    
    /**
     * 获取用户真实IP地址
     * 
     * 优先级顺序：
     * 1. X-Forwarded-For (Nginx/CDN代理)
     * 2. X-Real-IP (Nginx代理)
     * 3. Proxy-Client-IP (Apache代理)
     * 4. WL-Proxy-Client-IP (WebLogic代理)
     * 5. HTTP_CLIENT_IP (其他代理)
     * 6. HTTP_X_FORWARDED_FOR (其他代理)
     * 7. request.getRemoteAddr() (直连)
     * 
     * @param request HTTP请求对象
     * @return 用户真实IP地址
     */
    public static String getRealIp(HttpServletRequest request) {
        if (request == null) {
            log.warn("❌ HttpServletRequest为null，无法获取IP");
            return UNKNOWN;
        }
        
        String ip = null;
        
        // 1. 尝试从X-Forwarded-For获取（最常用）
        ip = request.getHeader("X-Forwarded-For");
        if (isValidIp(ip)) {
            // X-Forwarded-For可能包含多个IP，格式: client1, proxy1, proxy2
            // 第一个IP才是真实客户端IP
            if (ip.contains(",")) {
                ip = ip.split(",")[0].trim();
            }
            log.info("🌐 [IP] 从X-Forwarded-For获取到IP: {}", ip);
            return ip;
        }
        
        // 2. 尝试从X-Real-IP获取（Nginx常用）
        ip = request.getHeader("X-Real-IP");
        if (isValidIp(ip)) {
            log.info("🌐 [IP] 从X-Real-IP获取到IP: {}", ip);
            return ip;
        }
        
        // 3. 尝试从Proxy-Client-IP获取（Apache代理）
        ip = request.getHeader("Proxy-Client-IP");
        if (isValidIp(ip)) {
            log.info("🌐 [IP] 从Proxy-Client-IP获取到IP: {}", ip);
            return ip;
        }
        
        // 4. 尝试从WL-Proxy-Client-IP获取（WebLogic代理）
        ip = request.getHeader("WL-Proxy-Client-IP");
        if (isValidIp(ip)) {
            log.info("🌐 [IP] 从WL-Proxy-Client-IP获取到IP: {}", ip);
            return ip;
        }
        
        // 5. 尝试从HTTP_CLIENT_IP获取
        ip = request.getHeader("HTTP_CLIENT_IP");
        if (isValidIp(ip)) {
            log.info("🌐 [IP] 从HTTP_CLIENT_IP获取到IP: {}", ip);
            return ip;
        }
        
        // 6. 尝试从HTTP_X_FORWARDED_FOR获取
        ip = request.getHeader("HTTP_X_FORWARDED_FOR");
        if (isValidIp(ip)) {
            log.info("🌐 [IP] 从HTTP_X_FORWARDED_FOR获取到IP: {}", ip);
            return ip;
        }
        
        // 7. 最后尝试直接获取（直连情况）
        ip = request.getRemoteAddr();
        if (isValidIp(ip)) {
            // 如果是本地回环地址，可能是开发环境
            if (LOCALHOST_IPV4.equals(ip) || LOCALHOST_IPV6.equals(ip)) {
                log.warn("⚠️ [IP] 获取到本地回环地址: {}，可能是开发环境或直连", ip);
            } else {
                log.info("🌐 [IP] 从RemoteAddr获取到IP: {}", ip);
            }
            return ip;
        }
        
        log.warn("⚠️ [IP] 无法获取有效IP地址");
        return UNKNOWN;
    }
    
    /**
     * 验证IP地址是否有效
     * 
     * @param ip IP地址
     * @return 是否有效
     */
    private static boolean isValidIp(String ip) {
        if (ip == null || ip.isEmpty() || UNKNOWN.equalsIgnoreCase(ip)) {
            return false;
        }
        
        // IPv6地址可能很长，跳过长度检查
        if (!ip.contains(":") && ip.length() > IP_MAX_LENGTH) {
            return false;
        }
        
        return true;
    }
    
    /**
     * 判断IP是否为内网IP
     * 
     * @param ip IP地址
     * @return 是否为内网IP
     */
    public static boolean isInternalIp(String ip) {
        if (ip == null || ip.isEmpty()) {
            return false;
        }
        
        // 本地回环地址
        if (LOCALHOST_IPV4.equals(ip) || LOCALHOST_IPV6.equals(ip) || "localhost".equalsIgnoreCase(ip)) {
            return true;
        }
        
        // IPv4内网地址段
        if (ip.startsWith("10.") || 
            ip.startsWith("192.168.") || 
            (ip.startsWith("172.") && isInternalB(ip))) {
            return true;
        }
        
        return false;
    }
    
    /**
     * 判断是否为172.16.0.0-172.31.255.255内网B类地址
     */
    private static boolean isInternalB(String ip) {
        try {
            String[] parts = ip.split("\\.");
            if (parts.length == 4) {
                int second = Integer.parseInt(parts[1]);
                return second >= 16 && second <= 31;
            }
        } catch (Exception e) {
            // 忽略解析错误
        }
        return false;
    }
}
