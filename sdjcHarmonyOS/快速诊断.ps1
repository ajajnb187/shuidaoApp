# HarmonyOS 应用指纹证书校验失败 - 快速诊断脚本
# 错误码：1001500001

$ErrorActionPreference = "Continue"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "HarmonyOS 证书指纹问题诊断工具" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# 检查是否在项目根目录
if (-not (Test-Path ".\AppScope\app.json5")) {
    Write-Host "错误：请在 HarmonyOS 项目根目录下运行此脚本" -ForegroundColor Red
    Write-Host "当前目录：$(Get-Location)" -ForegroundColor Yellow
    exit 1
}

# 1. 证书指纹验证
Write-Host "`n[1/5] 证书指纹验证" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

$certPath = ".\key\sd.cer"
if (Test-Path $certPath) {
    Write-Host "✓ 证书文件存在: $certPath" -ForegroundColor Green
    Write-Host "`n本地证书 SHA256 指纹：" -ForegroundColor Yellow
    
    try {
        $fingerprint = openssl x509 -in $certPath -noout -fingerprint -sha256 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host $fingerprint -ForegroundColor Cyan
            
            Write-Host "`nAGC 上配置的指纹（从你的截图）：" -ForegroundColor Yellow
            Write-Host "9B:C6:BD:2A:E7:1D:51:28:B7:93:1E:DF:CA:AB:40:FA:49:57:0D:1E:6D:B8:BD:4B:B3:3E:DC:26:42:16:FB:C5" -ForegroundColor Cyan
            
            Write-Host "`n⚠️  请仔细对比上面两个指纹是否完全一致" -ForegroundColor Yellow
        } else {
            Write-Host "✗ 无法读取证书指纹（可能未安装 OpenSSL）" -ForegroundColor Red
            Write-Host "  请手动验证或安装 OpenSSL" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "✗ 读取证书时出错: $_" -ForegroundColor Red
    }
} else {
    Write-Host "✗ 证书文件不存在: $certPath" -ForegroundColor Red
}

# 2. Client ID 检查
Write-Host "`n`n[2/5] Client ID 配置检查" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

$moduleJsonPath = ".\entry\src\main\module.json5"
if (Test-Path $moduleJsonPath) {
    $clientIdLine = Get-Content $moduleJsonPath | Select-String -Pattern '"client_id"' -Context 0,1
    if ($clientIdLine) {
        Write-Host "✓ Client ID 已配置:" -ForegroundColor Green
        Write-Host $clientIdLine -ForegroundColor Cyan
    } else {
        Write-Host "✗ 未找到 client_id 配置" -ForegroundColor Red
    }
} else {
    Write-Host "✗ 找不到 module.json5 文件" -ForegroundColor Red
}

# 3. 版本信息检查
Write-Host "`n`n[3/5] 应用版本信息" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

$appJsonPath = ".\AppScope\app.json5"
if (Test-Path $appJsonPath) {
    $versionInfo = Get-Content $appJsonPath | Select-String -Pattern "versionCode|versionName"
    Write-Host $versionInfo -ForegroundColor Cyan
    
    Write-Host "`n💡 提示：如果清除缓存无效，可以将 versionCode +1" -ForegroundColor Yellow
} else {
    Write-Host "✗ 找不到 app.json5 文件" -ForegroundColor Red
}

# 4. 签名配置检查
Write-Host "`n`n[4/5] 签名配置检查" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

$buildProfilePath = ".\build-profile.json5"
if (Test-Path $buildProfilePath) {
    Write-Host "✓ 签名配置文件存在" -ForegroundColor Green
    
    # 检查签名文件
    $signingFiles = @(
        @{Path=".\key\.p12"; Name="密钥库文件"},
        @{Path=".\key\shuidaoRelease.p7b"; Name="Profile 文件"},
        @{Path=".\key\sd.cer"; Name="证书文件"}
    )
    
    foreach ($file in $signingFiles) {
        if (Test-Path $file.Path) {
            Write-Host "  ✓ $($file.Name): $($file.Path)" -ForegroundColor Green
        } else {
            Write-Host "  ✗ $($file.Name) 缺失: $($file.Path)" -ForegroundColor Red
        }
    }
} else {
    Write-Host "✗ 找不到 build-profile.json5 文件" -ForegroundColor Red
}

# 5. 设备连接检查
Write-Host "`n`n[5/5] 设备连接状态" -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray

try {
    $devices = hdc list targets 2>$null
    if ($LASTEXITCODE -eq 0 -and $devices) {
        Write-Host "✓ 已连接的设备：" -ForegroundColor Green
        Write-Host $devices -ForegroundColor Cyan
        
        # 尝试查询应用信息
        Write-Host "`n设备上的应用信息：" -ForegroundColor Yellow
        $appInfo = hdc shell bm dump -n com.huawei.hongmeng 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host $appInfo -ForegroundColor Gray
        } else {
            Write-Host "  应用未安装或无法查询" -ForegroundColor Gray
        }
    } else {
        Write-Host "✗ 未检测到已连接的设备" -ForegroundColor Yellow
        Write-Host "  请连接 HarmonyOS 设备或启动模拟器" -ForegroundColor Gray
    }
} catch {
    Write-Host "✗ 无法执行 hdc 命令（可能未安装 HarmonyOS SDK）" -ForegroundColor Yellow
}

# 诊断结果总结
Write-Host "`n`n========================================" -ForegroundColor Cyan
Write-Host "诊断结果总结" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

Write-Host "🔍 最可能的问题原因：" -ForegroundColor Yellow
Write-Host "   1. 使用 debug 模式运行，但 AGC 只配置了 release 证书指纹" -ForegroundColor White
Write-Host "   2. 本地证书指纹与 AGC 配置的指纹不一致" -ForegroundColor White
Write-Host "   3. 应用缓存导致签名验证失败`n" -ForegroundColor White

Write-Host "🔧 推荐解决步骤：" -ForegroundColor Yellow
Write-Host "   1. 检查 DevEco Studio 是否为 'release' 模式（顶部工具栏）" -ForegroundColor White
Write-Host "   2. 对比上面显示的证书指纹是否与 AGC 一致" -ForegroundColor White
Write-Host "   3. 卸载设备上的旧应用：hdc uninstall com.huawei.hongmeng" -ForegroundColor White
Write-Host "   4. 清理项目：File → Invalidate Caches / Restart" -ForegroundColor White
Write-Host "   5. 重新编译并运行`n" -ForegroundColor White

Write-Host "📚 详细解决方案请查看: 证书指纹问题诊断指南.md`n" -ForegroundColor Cyan

# 提供快速操作选项
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "快速操作" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

$choice = Read-Host "是否需要卸载设备上的应用？(Y/N)"
if ($choice -eq 'Y' -or $choice -eq 'y') {
    Write-Host "`n正在卸载应用..." -ForegroundColor Yellow
    hdc uninstall com.huawei.hongmeng
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ 应用已卸载" -ForegroundColor Green
    } else {
        Write-Host "✗ 卸载失败或应用未安装" -ForegroundColor Red
    }
}

Write-Host "`n诊断完成！" -ForegroundColor Green
