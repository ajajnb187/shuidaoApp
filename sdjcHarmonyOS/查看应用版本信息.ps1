# HarmonyOS 应用版本信息查看脚本

$ErrorActionPreference = "Continue"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "HarmonyOS 应用版本信息查看工具" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# 检查是否在项目根目录
if (-not (Test-Path ".\build-profile.json5")) {
    Write-Host "❌ 错误：请在 HarmonyOS 项目根目录下运行此脚本" -ForegroundColor Red
    Write-Host "当前目录：$(Get-Location)" -ForegroundColor Yellow
    exit 1
}

# 1. 应用类型检查
Write-Host "`n[1] 应用类型" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

$buildProfile = Get-Content ".\build-profile.json5" -Raw
if ($buildProfile -match '"runtimeOS"\s*:\s*"([^"]+)"') {
    $runtimeOS = $matches[1]
    Write-Host "Runtime OS: " -NoNewline
    
    if ($runtimeOS -eq "HarmonyOS") {
        Write-Host "$runtimeOS" -ForegroundColor Yellow
        Write-Host "  📱 传统 HarmonyOS 应用（兼容 Android）" -ForegroundColor Gray
        Write-Host "  ⚠️  不能申请一键登录权限" -ForegroundColor Yellow
    } elseif ($runtimeOS -eq "OpenHarmony") {
        Write-Host "$runtimeOS" -ForegroundColor Green
        Write-Host "  🚀 HarmonyOS NEXT 应用（纯血鸿蒙）" -ForegroundColor Gray
        Write-Host "  ✅ 可以申请一键登录权限" -ForegroundColor Green
    } else {
        Write-Host "$runtimeOS" -ForegroundColor Cyan
    }
} else {
    Write-Host "❌ 未找到 runtimeOS 配置" -ForegroundColor Red
}

# 2. SDK 版本检查
Write-Host "`n`n[2] SDK 版本信息" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

if ($buildProfile -match '"targetSdkVersion"\s*:\s*"([^"]+)"') {
    $targetSdk = $matches[1]
    Write-Host "Target SDK Version: " -NoNewline -ForegroundColor White
    Write-Host "$targetSdk" -ForegroundColor Cyan
    
    # 解析 API Level
    if ($targetSdk -match '\((\d+)\)') {
        $apiLevel = $matches[1]
        Write-Host "  📊 API Level: " -NoNewline
        Write-Host "$apiLevel" -ForegroundColor Cyan
        
        # 对应的系统版本
        $osVersion = switch ($apiLevel) {
            "7"  { "HarmonyOS 2.0" }
            "8"  { "HarmonyOS 2.0" }
            "9"  { "HarmonyOS 3.0 (鸿蒙3)" }
            "10" { "HarmonyOS 4.0 (鸿蒙4)" }
            "11" { "HarmonyOS 4.1" }
            "12" { "HarmonyOS 4.2 / NEXT 5.0" }
            "13" { "HarmonyOS NEXT 5.0.1" }
            "14" { "HarmonyOS NEXT 5.0.2" }
            "15" { "HarmonyOS NEXT 5.0.3" }
            default { "未知版本" }
        }
        Write-Host "  🎯 对应系统: " -NoNewline
        Write-Host "$osVersion" -ForegroundColor Green
    }
} else {
    Write-Host "❌ 未找到 targetSdkVersion 配置" -ForegroundColor Red
}

if ($buildProfile -match '"compatibleSdkVersion"\s*:\s*"([^"]+)"') {
    $compatibleSdk = $matches[1]
    Write-Host "`n  Compatible SDK Version: " -NoNewline -ForegroundColor White
    Write-Host "$compatibleSdk" -ForegroundColor Cyan
    
    # 解析最低 API Level
    if ($compatibleSdk -match '\((\d+)\)') {
        $minApiLevel = $matches[1]
        Write-Host "  📉 最低 API Level: " -NoNewline
        Write-Host "$minApiLevel" -ForegroundColor Cyan
        
        # 判断是否支持鸿蒙3
        if ([int]$minApiLevel -le 9) {
            Write-Host "  ✅ 支持鸿蒙3 (HarmonyOS 3.0)" -ForegroundColor Green
        } else {
            Write-Host "  ❌ 不支持鸿蒙3 (需要 API Level ≤ 9)" -ForegroundColor Yellow
        }
    }
} else {
    Write-Host "❌ 未找到 compatibleSdkVersion 配置" -ForegroundColor Red
}

# 3. 应用版本信息
Write-Host "`n`n[3] 应用版本信息" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

if (Test-Path ".\AppScope\app.json5") {
    $appJson = Get-Content ".\AppScope\app.json5" -Raw
    
    if ($appJson -match '"bundleName"\s*:\s*"([^"]+)"') {
        $bundleName = $matches[1]
        Write-Host "Bundle Name: " -NoNewline
        Write-Host "$bundleName" -ForegroundColor Cyan
    }
    
    if ($appJson -match '"versionCode"\s*:\s*(\d+)') {
        $versionCode = $matches[1]
        Write-Host "Version Code: " -NoNewline
        Write-Host "$versionCode" -ForegroundColor Cyan
        Write-Host "  (内部版本号，用户不可见)" -ForegroundColor Gray
    }
    
    if ($appJson -match '"versionName"\s*:\s*"([^"]+)"') {
        $versionName = $matches[1]
        Write-Host "Version Name: " -NoNewline
        Write-Host "$versionName" -ForegroundColor Cyan
        Write-Host "  (显示给用户的版本号)" -ForegroundColor Gray
    }
} else {
    Write-Host "❌ 未找到 app.json5 文件" -ForegroundColor Red
}

# 4. 设备类型
Write-Host "`n`n[4] 支持的设备类型" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

if (Test-Path ".\entry\src\main\module.json5") {
    $moduleJson = Get-Content ".\entry\src\main\module.json5" -Raw
    
    if ($moduleJson -match '"deviceTypes"\s*:\s*\[(.*?)\]') {
        $deviceTypes = $matches[1] -replace '"', '' -replace '\s+', ''
        $devices = $deviceTypes -split ','
        
        Write-Host "支持的设备: " -NoNewline
        Write-Host "$($devices -join ', ')" -ForegroundColor Cyan
        
        foreach ($device in $devices) {
            $icon = switch ($device) {
                "phone" { "📱" }
                "tablet" { "📟" }
                "tv" { "📺" }
                "wearable" { "⌚" }
                "car" { "🚗" }
                "default" { "🌐" }
                default { "📦" }
            }
            Write-Host "  $icon $device" -ForegroundColor Gray
        }
    }
} else {
    Write-Host "❌ 未找到 module.json5 文件" -ForegroundColor Red
}

# 5. 总结与建议
Write-Host "`n`n========================================" -ForegroundColor Cyan
Write-Host "总结与建议" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# 判断应用类型并给出建议
if ($runtimeOS -eq "HarmonyOS") {
    Write-Host "📱 当前应用类型：传统 HarmonyOS 应用`n" -ForegroundColor Yellow
    
    Write-Host "特点：" -ForegroundColor White
    Write-Host "  ✅ 兼容 Android 应用" -ForegroundColor Green
    Write-Host "  ✅ 用户量大，覆盖广" -ForegroundColor Green
    Write-Host "  ❌ 不能申请一键登录权限" -ForegroundColor Red
    Write-Host "  ❌ 性能不如 NEXT 版本`n" -ForegroundColor Red
    
    Write-Host "如果需要申请一键登录，需要：" -ForegroundColor Yellow
    Write-Host "  1. 修改 runtimeOS 为 'OpenHarmony'" -ForegroundColor White
    Write-Host "  2. 升级 SDK 到 5.0+ (API Level 12+)" -ForegroundColor White
    Write-Host "  3. 注册企业开发者账号" -ForegroundColor White
    Write-Host "  4. 在 AGC 申请一键登录权限`n" -ForegroundColor White
    
} elseif ($runtimeOS -eq "OpenHarmony") {
    Write-Host "🚀 当前应用类型：HarmonyOS NEXT 应用`n" -ForegroundColor Green
    
    Write-Host "特点：" -ForegroundColor White
    Write-Host "  ✅ 纯血鸿蒙，性能最优" -ForegroundColor Green
    Write-Host "  ✅ 可以申请一键登录权限" -ForegroundColor Green
    Write-Host "  ⚠️  不兼容 Android 应用" -ForegroundColor Yellow
    Write-Host "  ⚠️  仅支持 HarmonyOS NEXT 设备`n" -ForegroundColor Yellow
}

# 版本兼容性说明
if ($minApiLevel) {
    Write-Host "📊 版本兼容性：`n" -ForegroundColor White
    
    $minApi = [int]$minApiLevel
    if ($minApi -le 9) {
        Write-Host "  ✅ 支持 HarmonyOS 3.0 (鸿蒙3)" -ForegroundColor Green
    } else {
        Write-Host "  ❌ 不支持 HarmonyOS 3.0 (鸿蒙3)" -ForegroundColor Red
        Write-Host "     要支持鸿蒙3，需将 compatibleSdkVersion 改为 3.0.0(9)" -ForegroundColor Yellow
    }
    
    if ($minApi -le 10) {
        Write-Host "  ✅ 支持 HarmonyOS 4.0 (鸿蒙4)" -ForegroundColor Green
    }
    
    if ($minApi -le 11) {
        Write-Host "  ✅ 支持 HarmonyOS 4.1" -ForegroundColor Green
    }
    
    if ($minApi -le 12) {
        Write-Host "  ✅ 支持 HarmonyOS 4.2" -ForegroundColor Green
    }
}

Write-Host "`n📚 详细说明文档：" -ForegroundColor Cyan
Write-Host "   查看 HarmonyOS版本信息说明.md 了解更多" -ForegroundColor Gray

Write-Host "`n✅ 版本信息查看完成！`n" -ForegroundColor Green

# 提供快速操作选项
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "快速操作" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

Write-Host "需要查看配置文件吗？" -ForegroundColor Yellow
Write-Host "  [1] 打开 build-profile.json5" -ForegroundColor White
Write-Host "  [2] 打开 app.json5" -ForegroundColor White
Write-Host "  [3] 打开 module.json5" -ForegroundColor White
Write-Host "  [4] 打开详细说明文档" -ForegroundColor White
Write-Host "  [0] 退出`n" -ForegroundColor White

$choice = Read-Host "请选择 (0-4)"

switch ($choice) {
    "1" {
        Write-Host "`n正在打开 build-profile.json5..." -ForegroundColor Yellow
        & code ".\build-profile.json5"
    }
    "2" {
        Write-Host "`n正在打开 app.json5..." -ForegroundColor Yellow
        & code ".\AppScope\app.json5"
    }
    "3" {
        Write-Host "`n正在打开 module.json5..." -ForegroundColor Yellow
        & code ".\entry\src\main\module.json5"
    }
    "4" {
        Write-Host "`n正在打开详细说明文档..." -ForegroundColor Yellow
        & code ".\HarmonyOS版本信息说明.md"
    }
    default {
        Write-Host "`n再见！" -ForegroundColor Green
    }
}
