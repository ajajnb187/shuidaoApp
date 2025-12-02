package org.example.ai.config;

import java.io.BufferedReader;
import java.io.File;
import java.io.InputStreamReader;

import org.springframework.context.annotation.Configuration;

import jakarta.annotation.PostConstruct;
import jakarta.annotation.PreDestroy;
import lombok.extern.slf4j.Slf4j;

/**
 * Python YOLOv8 推理服务配置
 * 在 Spring Boot 应用启动时自动启动 Python 服务，关闭时自动停止
 */
@Slf4j
@Configuration
public class PythonServiceConfig {

    private static Process pythonProcess;

    /**
     * 应用启动后自动执行
     */
    @PostConstruct
    public void init() {
        startPythonService();
    }

    /**
     * 应用关闭前自动执行
     */
    @PreDestroy
    public void destroy() {
        stopPythonService();
    }

    /**
     * 启动 Python 服务
     */
    private void startPythonService() {
        try {
            log.info("========================================");
            log.info("🚀 启动 Python YOLOv8 推理服务");

            // 获取操作系统
            String os = System.getProperty("os.name").toLowerCase();
            boolean isWindows = os.contains("win");

            // 优先使用虚拟环境中的 Python
            String pythonCmd = null;
            String venvExecutable = isWindows ? "Scripts/python.exe" : "bin/python3";
            
            // 尝试多个可能的虚拟环境位置
            String[] venvLocations = {
                "venv/" + venvExecutable,                    // 当前目录（主项目）
                "../venv/" + venvExecutable,                 // 父目录
                "../../venv/" + venvExecutable,              // 从target运行时
                System.getProperty("user.dir") + "/venv/" + venvExecutable,
                System.getProperty("user.dir") + "/../venv/" + venvExecutable
            };
            
            for (String venvPath : venvLocations) {
                File venvFile = new File(venvPath);
                if (venvFile.exists()) {
                    pythonCmd = venvFile.getAbsolutePath();
                    log.info("🔧 使用虚拟环境: {}", pythonCmd);
                    break;
                }
            }
            
            if (pythonCmd == null) {
                // 回退到系统 Python
                pythonCmd = isWindows ? "python" : "python3";
                log.warn("⚠️  未找到虚拟环境，使用系统 Python: {}", pythonCmd);
                log.warn("⚠️  尝试的虚拟环境路径：");
                for (String path : venvLocations) {
                    log.warn("   - {}", new File(path).getAbsolutePath());
                }
            }

            // 尝试多个可能的脚本路径（主项目）
            String[] possiblePaths = {
                "src/main/resources/python/yolov8_inference_service.py",  // 当前目录开发环境
                "../src/main/resources/python/yolov8_inference_service.py",  // 父目录
                "../../src/main/resources/python/yolov8_inference_service.py",  // 从target运行
                "python/yolov8_inference_service.py",  // 部署环境
                "../python/yolov8_inference_service.py",  // 父目录部署
                System.getProperty("user.dir") + "/src/main/resources/python/yolov8_inference_service.py",
                System.getProperty("user.dir") + "/../src/main/resources/python/yolov8_inference_service.py"
            };

            File scriptFile = null;
            for (String path : possiblePaths) {
                File file = new File(path);
                if (file.exists()) {
                    scriptFile = file;
                    break;
                }
            }

            if (scriptFile == null || !scriptFile.exists()) {
                log.error("❌ 未找到 Python 脚本，尝试的路径：");
                for (String path : possiblePaths) {
                    log.error("   - {}", new File(path).getAbsolutePath());
                }
                throw new IllegalStateException("Python 脚本文件不存在");
            }

            log.info("📍 脚本路径: {}", scriptFile.getAbsolutePath());
            log.info("💻 操作系统: {}", os);
            log.info("🐍 Python 命令: {}", pythonCmd);

            // 构建命令
            ProcessBuilder pb = new ProcessBuilder(pythonCmd, scriptFile.getAbsolutePath());

            // 设置工作目录
            if (scriptFile.getParentFile() != null) {
                pb.directory(scriptFile.getParentFile());
                log.info("📂 工作目录: {}", scriptFile.getParentFile().getAbsolutePath());
            }

            // 设置环境变量（确保Python能正常输出）
            pb.environment().put("PYTHONUNBUFFERED", "1");

            log.info("▶️  正在启动 Python 进程...");
            
            // 启动进程
            pythonProcess = pb.start();
            
            log.info("✅ Python 进程已启动，PID: {}", pythonProcess.pid());

            // 读取 Python 标准输出（新线程）
            Thread stdoutThread = new Thread(() -> {
                try (BufferedReader reader = new BufferedReader(
                        new InputStreamReader(pythonProcess.getInputStream(), isWindows ? "GBK" : "UTF-8"))) {
                    String line;
                    while ((line = reader.readLine()) != null) {
                        log.info("[Python-OUT] {}", line);
                    }
                } catch (Exception e) {
                    if (pythonProcess != null && pythonProcess.isAlive()) {
                        log.error("读取 Python 标准输出失败: {}", e.getMessage());
                    }
                }
            }, "Python-Stdout-Reader");
            stdoutThread.setDaemon(true);
            stdoutThread.start();

            // 读取 Python 错误输出（新线程）
            Thread stderrThread = new Thread(() -> {
                try (BufferedReader reader = new BufferedReader(
                        new InputStreamReader(pythonProcess.getErrorStream(), isWindows ? "GBK" : "UTF-8"))) {
                    String line;
                    while ((line = reader.readLine()) != null) {
                        log.error("[Python-ERR] {}", line);
                    }
                } catch (Exception e) {
                    if (pythonProcess != null && pythonProcess.isAlive()) {
                        log.error("读取 Python 错误输出失败: {}", e.getMessage());
                    }
                }
            }, "Python-Stderr-Reader");
            stderrThread.setDaemon(true);
            stderrThread.start();

            // 等待 Python 启动
            log.info("⏳ 等待 Python 服务启动（10秒）...");
            Thread.sleep(10000);
            
            // 检查进程状态
            if (pythonProcess == null || !pythonProcess.isAlive()) {
                int exitCode = pythonProcess != null ? pythonProcess.exitValue() : -1;
                log.error("❌ Python 进程已终止！退出码: {}", exitCode);
                throw new IllegalStateException("Python 进程启动失败");
            }

            log.info("✅ Python YOLOv8 推理服务启动完成！");
            log.info("📍 Python 服务: http://localhost:8888");
            log.info("📍 Spring Boot: http://localhost:8082");
            log.info("========================================");

        } catch (Exception e) {
            log.error("❌ 启动 Python 服务失败: {}", e.getMessage(), e);
        }
    }

    /**
     * 停止 Python 服务
     */
    private void stopPythonService() {
        if (pythonProcess != null && pythonProcess.isAlive()) {
            log.info("📴 正在停止 Python 服务...");
            pythonProcess.destroy();
            try {
                boolean terminated = pythonProcess.waitFor(5, java.util.concurrent.TimeUnit.SECONDS);
                if (!terminated) {
                    log.warn("⚠️  Python 进程未能正常终止，强制关闭");
                    pythonProcess.destroyForcibly();
                }
                log.info("✅ Python 服务已停止");
            } catch (InterruptedException e) {
                log.error("停止 Python 服务时出错: {}", e.getMessage());
                Thread.currentThread().interrupt();
            }
        }
    }
}
