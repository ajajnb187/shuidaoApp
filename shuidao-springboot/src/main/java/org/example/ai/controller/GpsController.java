package org.example.ai.controller;

import org.example.ai.dto.ApiResponse;
import org.example.ai.service.GeocodingService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;

/**
 * GPS定位控制器
 */
@Tag(name = "GPS定位", description = "GPS坐标和地理编码功能")
@Slf4j
@RestController
@RequestMapping("/api/gps")
public class GpsController {

    @Autowired
    private GeocodingService geocodingService;

    /**
     * 逆地理编码（GPS坐标转地址）
     * 
     * @param lat 纬度
     * @param lng 经度
     * @return 地址信息（市级）
     */
    @Operation(summary = "GPS坐标转地址", description = "将GPS经纬度坐标转换为地址（定位到省市级）")
    @GetMapping("/reverse-geocode")
    public ApiResponse<String> reverseGeocode(
            @Parameter(description = "纬度", example = "30.5728") @RequestParam Double lat,
            @Parameter(description = "经度", example = "104.0668") @RequestParam Double lng) {
        
        log.info("📍 [接口] 逆地理编码请求 - 纬度: {}, 经度: {}", lat, lng);
        
        // 参数校验
        if (lat == null || lng == null) {
            log.error("❌ 参数错误: 经纬度不能为空");
            return ApiResponse.error("参数错误：经纬度不能为空");
        }
        
        // 经纬度范围校验
        if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
            log.error("❌ 参数错误: 经纬度超出有效范围 - lat: {}, lng: {}", lat, lng);
            return ApiResponse.error("参数错误：经纬度超出有效范围");
        }
        
        try {
            // 调用地理编码服务
            String address = geocodingService.reverseGeocode(lat, lng);
            
            if (address != null && !address.isEmpty()) {
                log.info("✅ [接口] 地址解析成功: {}", address);
                return ApiResponse.success(address, "逆地理编码成功");
            } else {
                log.warn("⚠️ [接口] 地址解析失败，返回坐标");
                String coordinates = String.format("%.4f,%.4f", lat, lng);
                return ApiResponse.success(coordinates, "地址解析失败，返回坐标");
            }
        } catch (Exception e) {
            log.error("❌ [接口] 逆地理编码异常: {}", e.getMessage(), e);
            // 失败时返回坐标
            String coordinates = String.format("%.4f,%.4f", lat, lng);
            return ApiResponse.success(coordinates, "服务异常，返回坐标");
        }
    }
}
