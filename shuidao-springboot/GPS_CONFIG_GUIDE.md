# GPS定位功能配置指南

## 功能说明

用户在社区发布帖子时，系统会自动获取用户当前GPS位置，并通过后端API转换为市级地址信息。

## 架构设计

```
HarmonyOS前端 -> 获取GPS坐标(经纬度) -> 后端API -> 调用高德地图API -> 返回市级地址
```

## 配置步骤

### 1. 申请高德地图API Key

1. 访问 [高德开放平台](https://console.amap.com/)
2. 注册并登录账号
3. 进入"应用管理" -> "我的应用"
4. 创建新应用，选择"Web服务API"类型
5. 获取 Key（例如：`abc123def456ghi789jkl`）

### 2. 配置SpringBoot

在 `application.yml` 或 `application.properties` 中添加配置：

#### application.yml
```yaml
amap:
  api:
    key: your_amap_api_key_here  # 替换为你的高德地图API Key
```

#### application.properties
```properties
amap.api.key=your_amap_api_key_here
```

### 3. HarmonyOS权限配置

已在 `module.json5` 中配置以下权限：

```json5
{
  "name": "ohos.permission.APPROXIMATELY_LOCATION",
  "reason": "$string:permission_location_reason"
},
{
  "name": "ohos.permission.LOCATION",
  "reason": "$string:permission_location_reason"
}
```

## API接口说明

### 逆地理编码接口

**请求**
```
GET /api/gps/reverse-geocode?lat={latitude}&lng={longitude}
```

**参数**
- `lat`: 纬度（Double），例如：30.5728
- `lng`: 经度（Double），例如：104.0668

**响应**
```json
{
  "success": true,
  "data": "四川省成都市",
  "message": null
}
```

## 使用流程

### 1. 前端调用流程（HarmonyOS）

```typescript
// 1. 获取GPS坐标
geoLocationManager.getCurrentLocation(requestInfo, async (err, location) => {
  if (!err) {
    const lat = location.latitude;
    const lng = location.longitude;
    
    // 2. 调用后端API
    const response = await this.apiService.reverseGeocode(lat, lng);
    
    // 3. 获取地址
    if (response.success) {
      this.postLocation = response.data; // "四川省成都市"
    }
  }
});
```

### 2. 后端处理流程（Spring Boot）

```java
@GetMapping("/reverse-geocode")
public ApiResponse<String> reverseGeocode(@RequestParam Double lat, @RequestParam Double lng) {
    // 1. 调用GeocodingService
    String address = geocodingService.reverseGeocode(lat, lng);
    
    // 2. 返回地址
    return ApiResponse.success(address);
}
```

### 3. 地理编码服务流程

```java
public String reverseGeocode(double lat, double lng) {
    // 1. 调用高德地图API
    String url = String.format(
        "https://restapi.amap.com/v3/geocode/regeo?key=%s&location=%f,%f",
        amapApiKey, lng, lat  // 注意：高德是经度,纬度顺序
    );
    
    String response = restTemplate.getForObject(url, String.class);
    
    // 2. 解析响应，提取省市信息
    // 返回格式：四川省成都市
    return parseAmapResponse(response);
}
```

## 注意事项

1. **API Key安全**
   - 不要将API Key提交到版本控制系统
   - 建议使用环境变量或配置中心
   - 可以设置IP白名单限制访问

2. **API调用限制**
   - 高德地图免费版：每日30万次调用
   - 超出限制需要购买服务
   - 建议添加缓存机制减少调用

3. **定位精度**
   - 前端获取GPS坐标精度受设备影响
   - 室内定位可能不准确
   - 建议在户外使用获得更好效果

4. **失败处理**
   - 如果地理编码失败，系统会返回坐标字符串
   - 格式：`30.5728,104.0668`

5. **隐私保护**
   - 仅发送坐标到后端，不存储完整GPS信息
   - 仅返回市级地址，保护用户隐私
   - 符合GDPR和国内隐私保护要求

## 备用方案

### 使用百度地图API

如需使用百度地图，修改 `GeocodingService.java`：

```java
@Value("${baidu.api.key:}")
private String baiduApiKey;

public String reverseGeocode(double lat, double lng) {
    // 使用百度地图API
    String url = String.format(
        "https://api.map.baidu.com/reverse_geocoding/v3/?ak=%s&location=%f,%f&output=json",
        baiduApiKey, lat, lng  // 百度是纬度,经度顺序
    );
    // ...
}
```

## 测试示例

### cURL测试
```bash
curl "http://localhost:8080/api/gps/reverse-geocode?lat=30.5728&lng=104.0668"
```

### Postman测试
```
GET http://localhost:8080/api/gps/reverse-geocode
Params:
  lat: 30.5728
  lng: 104.0668
```

## 常见问题

### Q: API Key配置后仍然返回坐标？
A: 检查application.yml配置是否正确，确保Key前后没有空格

### Q: 返回"未配置高德地图API Key"？
A: 确认已在application.yml中配置了`amap.api.key`

### Q: 定位不准确？
A: 1) 确保在户外使用；2) 检查设备GPS功能是否正常；3) 尝试重新获取位置

### Q: 调用次数超限？
A: 1) 添加缓存机制；2) 升级高德地图服务；3) 限制用户调用频率

## 相关文档

- [高德地图Web服务API](https://lbs.amap.com/api/webservice/summary/)
- [逆地理编码API文档](https://lbs.amap.com/api/webservice/guide/api/georegeo)
- [HarmonyOS位置服务](https://developer.harmonyos.com/cn/docs/documentation/doc-references-V3/js-apis-geolocationmanager-0000001478341321-V3)
