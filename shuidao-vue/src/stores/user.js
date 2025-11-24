import { defineStore } from 'pinia'
import { login, logout, getCurrentUser } from '@/api/user'

export const useUserStore = defineStore('user', {
  state: () => ({
    token: localStorage.getItem('admin_token') || '',
    userId: localStorage.getItem('admin_userId') || '',
    userInfo: {},
    username: localStorage.getItem('admin_username') || 'Admin',
    isAdmin: false
  }),

  getters: {
    isLoggedIn: (state) => !!state.token,
    avatar: (state) => state.userInfo?.avatar || ''
  },

  actions: {
    // 登录
    async login(loginForm) {
      try {
        const res = await login(loginForm)
        // 兼容不同的响应格式
        const data = res.data || res
        
        if (data && data.token) {
          this.token = data.token
          this.userId = data.user?.id || data.userId || ''
          this.userInfo = data.user || {}
          this.username = data.user?.username || loginForm.username || 'Admin'
          this.isAdmin = data.user?.role === 'admin' || this.username === 'admin'
          
          // 保存到localStorage
          localStorage.setItem('admin_token', this.token)
          localStorage.setItem('admin_userId', this.userId)
          localStorage.setItem('admin_username', this.username)
          
          return Promise.resolve(res)
        }
        return Promise.reject(new Error('登录失败'))
      } catch (error) {
        return Promise.reject(error)
      }
    },

    // 登出
    async logout() {
      try {
        await logout()
      } catch (error) {
        console.error('登出失败:', error)
      } finally {
        // 清空所有状态
        this.token = ''
        this.userId = ''
        this.userInfo = {}
        this.username = ''
        this.isAdmin = false
        
        // 清空localStorage
        localStorage.removeItem('admin_token')
        localStorage.removeItem('admin_userId')
        localStorage.removeItem('admin_username')
      }
    },

    // 获取用户信息
    async getUserInfo() {
      try {
        const res = await getCurrentUser()
        const data = res.data || res
        
        if (data) {
          this.userInfo = data
          this.userId = data.id || ''
          this.username = data.username || 'Admin'
          this.isAdmin = data.role === 'admin' || data.username === 'admin'
          
          // 更新localStorage
          localStorage.setItem('admin_username', this.username)
          
          return Promise.resolve(data)
        }
        return Promise.reject(new Error('获取用户信息失败'))
      } catch (error) {
        return Promise.reject(error)
      }
    }
  }
})

