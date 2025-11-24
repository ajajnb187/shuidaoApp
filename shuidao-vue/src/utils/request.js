import axios from 'axios'
import { ElMessage } from 'element-plus'
import { useUserStore } from '@/stores/user'

// 创建axios实例
const service = axios.create({
  baseURL: '/api',
  timeout: 60000
})

// 请求拦截器
service.interceptors.request.use(
  config => {
    const userStore = useUserStore()
    // 添加token
    if (userStore.token) {
      config.headers['Authorization'] = userStore.token
    }
    // 添加userId (兼容性)
    if (userStore.userId) {
      config.headers['userId'] = userStore.userId
    }
    return config
  },
  error => {
    console.error('请求错误:', error)
    return Promise.reject(error)
  }
)

// 响应拦截器
service.interceptors.response.use(
  response => {
    const res = response.data
    
    // 如果返回的是成功的ApiResponse
    if (res.success !== undefined) {
      if (res.success) {
        return res
      } else {
        ElMessage.error(res.message || '请求失败')
        return Promise.reject(new Error(res.message || '请求失败'))
      }
    }
    
    // 直接返回数据
    return res
  },
  error => {
    console.error('响应错误:', error)
    
    let message = '请求失败'
    let shouldShowMessage = true
    
    if (error.response) {
      switch (error.response.status) {
        case 401:
          message = '未授权，请重新登录'
          // 清除登录信息
          try {
            const userStore = useUserStore()
            userStore.logout()
            window.location.href = '/login'
          } catch (e) {
            console.error('清除登录信息失败:', e)
          }
          break
        case 403:
          message = '拒绝访问'
          break
        case 404:
          // 404错误不显示提示（某些接口可能未实现）
          message = '接口未找到'
          shouldShowMessage = false
          break
        case 500:
          message = '服务器错误'
          break
        default:
          message = error.response.data?.message || '请求失败'
      }
    } else if (error.message) {
      message = error.message
    }
    
    // 只在需要时显示错误消息
    if (shouldShowMessage) {
      ElMessage.error(message)
    }
    
    return Promise.reject(error)
  }
)

export default service

