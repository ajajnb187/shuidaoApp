<template>
  <div class="login-container">
    <!-- 动态背景 -->
    <div class="animated-bg">
      <div class="rice-field">
        <div v-for="i in 20" :key="i" class="rice-plant" :style="getRicePlantStyle(i)">
          🌾
        </div>
      </div>
      <div class="floating-particles">
        <div v-for="i in 30" :key="i" class="particle" :style="getParticleStyle(i)"></div>
      </div>
    </div>

    <!-- 登录卡片 -->
    <div class="login-card">
      <!-- 左侧装饰 -->
      <div class="card-left">
        <div class="decoration-content">
          <div class="logo-large">🌾</div>
          <h1 class="system-title">水稻病虫害</h1>
          <h2 class="system-subtitle">智能诊断管理系统</h2>
          <div class="feature-list">
            <div class="feature-item">
              <el-icon class="feature-icon"><CircleCheck /></el-icon>
              <span>AI智能诊断</span>
            </div>
            <div class="feature-item">
              <el-icon class="feature-icon"><CircleCheck /></el-icon>
              <span>实时数据统计</span>
            </div>
            <div class="feature-item">
              <el-icon class="feature-icon"><CircleCheck /></el-icon>
              <span>知识库管理</span>
            </div>
          </div>
        </div>
      </div>

      <!-- 右侧登录表单 -->
      <div class="card-right">
        <div class="login-form-wrapper">
          <div class="form-header">
            <h3 class="form-title">管理员登录</h3>
            <p class="form-desc">欢迎回来，请输入您的登录凭证</p>
          </div>

          <el-form
            ref="loginFormRef"
            :model="loginForm"
            :rules="rules"
            class="login-form"
            @submit.prevent="handleLogin"
          >
            <el-form-item prop="username">
              <div class="input-wrapper">
                <el-icon class="input-icon"><User /></el-icon>
                <el-input
                  v-model="loginForm.username"
                  placeholder="请输入用户名"
                  size="large"
                  clearable
                />
              </div>
            </el-form-item>

            <el-form-item prop="password">
              <div class="input-wrapper">
                <el-icon class="input-icon"><Lock /></el-icon>
                <el-input
                  v-model="loginForm.password"
                  type="password"
                  placeholder="请输入密码"
                  size="large"
                  show-password
                  @keyup.enter="handleLogin"
                />
              </div>
            </el-form-item>

            <el-form-item>
              <div class="form-options">
                <el-checkbox v-model="remember">记住密码</el-checkbox>
                <a href="#" class="forgot-password">忘记密码？</a>
              </div>
            </el-form-item>

            <el-form-item>
              <el-button
                :loading="loading"
                type="primary"
                class="login-button"
                size="large"
                @click="handleLogin"
              >
                <span v-if="!loading">立即登录</span>
                <span v-else>登录中...</span>
              </el-button>
            </el-form-item>
          </el-form>

          <div class="login-footer">
            <p class="copyright">© 2025 水稻病虫害智能诊断系统</p>
          </div>
        </div>
      </div>
    </div>

    <!-- 版本信息 -->
    <div class="version-info">
      <span>Version 1.0.0</span>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'
import { useRouter } from 'vue-router'
import { useUserStore } from '@/stores/user'
import { ElMessage } from 'element-plus'

const router = useRouter()
const userStore = useUserStore()

const loginFormRef = ref(null)
const loading = ref(false)
const remember = ref(false)

const loginForm = reactive({
  username: '',
  password: ''
})

const rules = {
  username: [
    { required: true, message: '请输入用户名', trigger: 'blur' },
    { min: 3, max: 20, message: '用户名长度在 3 到 20 个字符', trigger: 'blur' }
  ],
  password: [
    { required: true, message: '请输入密码', trigger: 'blur' },
    { min: 6, message: '密码长度不能少于 6 位', trigger: 'blur' }
  ]
}

// 处理登录
const handleLogin = async () => {
  if (!loginFormRef.value) return

  await loginFormRef.value.validate(async (valid) => {
    if (!valid) return

    loading.value = true
    try {
      await userStore.login(loginForm)
      ElMessage.success('✅ 登录成功，欢迎回来！')
      router.push('/dashboard')
    } catch (error) {
      // 根据不同的错误类型显示不同的提示
      const errorMsg = error.message || error.toString()
      if (errorMsg.includes('权限不足') || errorMsg.includes('只有管理员')) {
        ElMessage.error({
          message: '❌ 权限不足：此账号无管理员权限，无法登录后台系统',
          duration: 5000
        })
      } else if (errorMsg.includes('用户名或密码')) {
        ElMessage.error('❌ 用户名或密码错误，请重新输入')
      } else if (errorMsg.includes('禁用')) {
        ElMessage.error('❌ 账户已被禁用，请联系管理员')
      } else {
        ElMessage.error(errorMsg || '登录失败，请检查网络连接')
      }
    } finally {
      loading.value = false
    }
  })
}

// 获取稻田植物样式
const getRicePlantStyle = (index) => {
  return {
    left: `${(index % 10) * 10 + Math.random() * 5}%`,
    animationDelay: `${Math.random() * 3}s`,
    fontSize: `${30 + Math.random() * 20}px`,
    opacity: 0.6 + Math.random() * 0.4
  }
}

// 获取粒子样式
const getParticleStyle = (index) => {
  return {
    left: `${Math.random() * 100}%`,
    top: `${Math.random() * 100}%`,
    width: `${2 + Math.random() * 4}px`,
    height: `${2 + Math.random() * 4}px`,
    animationDelay: `${Math.random() * 5}s`,
    animationDuration: `${10 + Math.random() * 10}s`
  }
}
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.login-container {
  width: 100%;
  height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
  overflow: hidden;
  background: linear-gradient(135deg, #0f2027 0%, #203a43 50%, #2c5364 100%);
}

// ============ 动态背景 ============
.animated-bg {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  overflow: hidden;
}

.rice-field {
  position: absolute;
  bottom: 0;
  left: 0;
  width: 100%;
  height: 200px;
  display: flex;
  align-items: flex-end;
}

.rice-plant {
  position: absolute;
  bottom: 0;
  animation: sway 3s infinite ease-in-out;
  filter: drop-shadow(0 2px 4px rgba(0, 0, 0, 0.3));
}

@keyframes sway {
  0%, 100% {
    transform: rotate(-2deg);
  }
  50% {
    transform: rotate(2deg);
  }
}

.floating-particles {
  position: absolute;
  width: 100%;
  height: 100%;
}

.particle {
  position: absolute;
  background: rgba(82, 196, 26, 0.3);
  border-radius: 50%;
  animation: float-particle 20s infinite ease-in-out;
}

@keyframes float-particle {
  0%, 100% {
    transform: translate(0, 0);
    opacity: 0;
  }
  10% {
    opacity: 1;
  }
  90% {
    opacity: 1;
  }
  100% {
    transform: translate(100px, -100vh);
    opacity: 0;
  }
}

// ============ 登录卡片 ============
.login-card {
  width: 920px;
  height: 520px;
  background: rgba(255, 255, 255, 0.95);
  backdrop-filter: blur(20px);
  border-radius: 20px;
  box-shadow: 0 20px 60px rgba(0, 0, 0, 0.3);
  display: flex;
  overflow: hidden;
  position: relative;
  z-index: 10;
  animation: slideUp 0.8s ease;
}

@keyframes slideUp {
  from {
    opacity: 0;
    transform: translateY(50px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

// ============ 左侧装饰 ============
.card-left {
  flex: 1;
  background: linear-gradient(135deg, #52c41a 0%, #73d13d 100%);
  padding: 60px 40px;
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
  overflow: hidden;
  
  &::before {
    content: '🌾';
    position: absolute;
    font-size: 300px;
    opacity: 0.1;
    top: -50px;
    right: -50px;
    transform: rotate(-15deg);
  }
}

.decoration-content {
  position: relative;
  z-index: 1;
  color: white;
  text-align: center;
}

.logo-large {
  font-size: 100px;
  margin-bottom: 20px;
  animation: bounce 2s infinite;
  filter: drop-shadow(0 4px 8px rgba(0, 0, 0, 0.2));
}

@keyframes bounce {
  0%, 100% {
    transform: translateY(0);
  }
  50% {
    transform: translateY(-10px);
  }
}

.system-title {
  font-size: 36px;
  font-weight: 700;
  margin-bottom: 10px;
  text-shadow: 0 2px 4px rgba(0, 0, 0, 0.1);
}

.system-subtitle {
  font-size: 18px;
  font-weight: 400;
  opacity: 0.9;
  margin-bottom: 40px;
}

.feature-list {
  display: flex;
  flex-direction: column;
  gap: 16px;
  align-items: flex-start;
}

.feature-item {
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 16px;
  
  .feature-icon {
    font-size: 20px;
  }
}

// ============ 右侧表单 ============
.card-right {
  flex: 1;
  padding: 60px 50px;
  display: flex;
  align-items: center;
  justify-content: center;
}

.login-form-wrapper {
  width: 100%;
  max-width: 360px;
}

.form-header {
  margin-bottom: 40px;
  text-align: center;
}

.form-title {
  font-size: 28px;
  font-weight: 700;
  color: $text-primary;
  margin-bottom: 8px;
}

.form-desc {
  font-size: 14px;
  color: $text-tertiary;
}

.login-form {
  :deep(.el-form-item) {
    margin-bottom: 24px;
  }
  
  :deep(.el-form-item__error) {
    padding-top: 4px;
  }
}

.input-wrapper {
  position: relative;
  
  .input-icon {
    position: absolute;
    left: 16px;
    top: 50%;
    transform: translateY(-50%);
    font-size: 18px;
    color: $text-tertiary;
    z-index: 1;
  }
  
  :deep(.el-input__wrapper) {
    padding-left: 45px;
    border-radius: 12px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
    transition: all 0.3s;
    
    &:hover {
      box-shadow: 0 2px 12px rgba(82, 196, 26, 0.15);
    }
  }
  
  :deep(.el-input__wrapper.is-focus) {
    box-shadow: 0 0 0 2px rgba(82, 196, 26, 0.2);
  }
}

.form-options {
  width: 100%;
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.forgot-password {
  color: $primary-color;
  font-size: 14px;
  text-decoration: none;
  transition: all 0.3s;
  
  &:hover {
    color: $primary-dark;
    text-decoration: underline;
  }
}

.login-button {
  width: 100%;
  height: 48px;
  background: $gradient-green;
  border: none;
  border-radius: 12px;
  font-size: 16px;
  font-weight: 600;
  letter-spacing: 1px;
  box-shadow: 0 4px 12px rgba(82, 196, 26, 0.3);
  transition: all 0.3s;
  
  &:hover {
    transform: translateY(-2px);
    box-shadow: 0 6px 20px rgba(82, 196, 26, 0.4);
  }
  
  &:active {
    transform: translateY(0);
  }
}

.login-footer {
  margin-top: 30px;
  text-align: center;
}

.copyright {
  font-size: 12px;
  color: $text-tertiary;
}

// ============ 版本信息 ============
.version-info {
  position: absolute;
  bottom: 20px;
  right: 20px;
  color: rgba(255, 255, 255, 0.5);
  font-size: 12px;
  z-index: 10;
}
</style>
