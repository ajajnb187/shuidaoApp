package org.example.ai.exception;


import java.util.stream.Collectors;

import org.example.ai.dto.ApiResponse;
import org.springframework.validation.BindException;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

import lombok.extern.slf4j.Slf4j;

/**
 * 全局异常处理器
 */
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

    /**
     * 参数校验异常
     */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ApiResponse<String> handleValidationException(MethodArgumentNotValidException e) {
        String message = e.getBindingResult().getFieldErrors()
                .stream()
                .map(FieldError::getDefaultMessage)
                .collect(Collectors.joining(", "));
        log.warn("参数校验失败: {}", message);
        return ApiResponse.error(400, message);
    }

    /**
     * 参数绑定异常
     */
    @ExceptionHandler(BindException.class)
    public ApiResponse<String> handleBindException(BindException e) {
        String message = e.getFieldErrors()
                .stream()
                .map(FieldError::getDefaultMessage)
                .collect(Collectors.joining(", "));
        log.warn("参数绑定失败: {}", message);
        return ApiResponse.error(400, message);
    }

    /**
     * 参数类型转换异常（如：字符串转整数失败）
     */
    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ApiResponse<String> handleTypeMismatchException(MethodArgumentTypeMismatchException e) {
        String paramName = e.getName();
        String requiredType = e.getRequiredType() != null ? e.getRequiredType().getSimpleName() : "未知类型";
        Object value = e.getValue();
        
        String message = String.format("参数 '%s' 类型错误：期望类型为 %s，实际值为 '%s'", 
                                     paramName, requiredType, value);
        
        // 提供更友好的提示
        if ("int".equals(requiredType) || "Integer".equals(requiredType)) {
            message += "。提示：该参数应为整数，如 10、20 等";
        } else if ("double".equals(requiredType) || "Double".equals(requiredType)) {
            message += "。提示：该参数应为小数，如 0.5、0.7 等";
        }
        
        log.warn("参数类型转换失败: {}", message);
        return ApiResponse.error(400, message);
    }

    /**
     * 静态资源未找到异常（如favicon.ico）
     * 这是正常现象，浏览器会自动请求网站图标，忽略即可
     */
    @ExceptionHandler(NoResourceFoundException.class)
    public ApiResponse<String> handleNoResourceFoundException(NoResourceFoundException e) {
        // 只记录DEBUG级别日志，不打印堆栈信息
        log.debug("静态资源未找到: {}", e.getResourcePath());
        return ApiResponse.error(404, "资源未找到");
    }

    /**
     * 运行时异常
     */
    @ExceptionHandler(RuntimeException.class)
    public ApiResponse<String> handleRuntimeException(RuntimeException e) {
        log.error("运行时异常: ", e);
        return ApiResponse.error(e.getMessage());
    }

    /**
     * 通用异常
     */
    @ExceptionHandler(Exception.class)
    public ApiResponse<String> handleException(Exception e) {
        log.error("系统异常: ", e);
        return ApiResponse.error("系统异常，请联系管理员");
    }
}
