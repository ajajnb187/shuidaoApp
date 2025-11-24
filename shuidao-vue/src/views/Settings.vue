<template>
  <div class="settings-page">
    <div class="page-header">
      <h2 class="page-title">⚙️ 系统设置</h2>
      <p class="page-desc">管理系统基本设置和个人偏好</p>
    </div>

    <el-tabs v-model="activeTab" class="settings-tabs">
      <!-- 基本设置 -->
      <el-tab-pane label="基本设置" name="basic">
        <div class="settings-section">
          <h3 class="section-title">系统信息</h3>
          <div class="info-grid">
            <div class="info-item">
              <span class="label">系统名称：</span>
              <span class="value">水稻病虫害智能诊断管理系统</span>
            </div>
            <div class="info-item">
              <span class="label">系统版本：</span>
              <span class="value">v1.0.0</span>
            </div>
            <div class="info-item">
              <span class="label">后端版本：</span>
              <span class="value">Spring Boot 3.5.4</span>
            </div>
            <div class="info-item">
              <span class="label">数据库：</span>
              <span class="value">MySQL 8.0 + PostgreSQL (PGVector)</span>
            </div>
          </div>
        </div>
      </el-tab-pane>

      <!-- 个人设置 -->
      <el-tab-pane label="个人设置" name="profile">
        <div class="settings-section">
          <h3 class="section-title">个人信息</h3>
          <el-form :model="profileForm" label-width="100px" style="max-width: 500px">
            <el-form-item label="用户名">
              <el-input v-model="profileForm.username" disabled />
            </el-form-item>
            <el-form-item label="昵称">
              <el-input v-model="profileForm.nickname" />
            </el-form-item>
            <el-form-item label="邮箱">
              <el-input v-model="profileForm.email" />
            </el-form-item>
            <el-form-item label="手机号">
              <el-input v-model="profileForm.phone" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" :loading="loading" @click="saveProfile">
                {{ loading ? '保存中...' : '保存修改' }}
              </el-button>
            </el-form-item>
          </el-form>
        </div>
      </el-tab-pane>

      <!-- 安全设置 -->
      <el-tab-pane label="安全设置" name="security">
        <div class="settings-section">
          <h3 class="section-title">修改密码</h3>
          <el-form :model="passwordForm" label-width="100px" style="max-width: 500px">
            <el-form-item label="原密码">
              <el-input v-model="passwordForm.oldPassword" type="password" show-password />
            </el-form-item>
            <el-form-item label="新密码">
              <el-input v-model="passwordForm.newPassword" type="password" show-password />
            </el-form-item>
            <el-form-item label="确认密码">
              <el-input v-model="passwordForm.confirmPassword" type="password" show-password />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" :loading="loading" @click="changePassword">
                {{ loading ? '修改中...' : '确认修改' }}
              </el-button>
            </el-form-item>
          </el-form>
        </div>
      </el-tab-pane>
    </el-tabs>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { useUserStore } from '@/stores/user'
import { getCurrentUser, updateProfile, changePassword as changePasswordAPI } from '@/api/user'

const userStore = useUserStore()
const activeTab = ref('basic')
const loading = ref(false)

const profileForm = reactive({
  username: '',
  nickname: '',
  email: '',
  phone: ''
})

const passwordForm = reactive({
  oldPassword: '',
  newPassword: '',
  confirmPassword: ''
})

// 加载用户信息
const loadUserInfo = async () => {
  try {
    const res = await getCurrentUser()
    const data = res.data || res || {}
    
    profileForm.username = data.username || userStore.username
    profileForm.nickname = data.nickname || ''
    profileForm.email = data.email || ''
    profileForm.phone = data.phone || ''
  } catch (error) {
    console.error('加载用户信息失败:', error)
    // 使用store中的数据作为后备
    profileForm.username = userStore.username || '管理员'
  }
}

// 保存个人信息
const saveProfile = async () => {
  loading.value = true
  try {
    const data = {
      nickname: profileForm.nickname,
      email: profileForm.email,
      phone: profileForm.phone
    }
    
    await updateProfile(data)
    ElMessage.success('个人信息保存成功')
    
    // 更新store
    await userStore.getUserInfo()
  } catch (error) {
    ElMessage.error('保存失败：' + (error.message || '请稍后重试'))
  } finally {
    loading.value = false
  }
}

// 修改密码
const changePassword = async () => {
  if (!passwordForm.oldPassword) {
    ElMessage.warning('请输入原密码')
    return
  }
  
  if (!passwordForm.newPassword) {
    ElMessage.warning('请输入新密码')
    return
  }
  
  if (passwordForm.newPassword.length < 6) {
    ElMessage.warning('新密码长度不能少于6位')
    return
  }
  
  if (passwordForm.newPassword !== passwordForm.confirmPassword) {
    ElMessage.error('两次输入的密码不一致')
    return
  }
  
  loading.value = true
  try {
    const data = {
      oldPassword: passwordForm.oldPassword,
      newPassword: passwordForm.newPassword
    }
    
    await changePasswordAPI(data)
    ElMessage.success('密码修改成功，请重新登录')
    
    // 清空表单
    passwordForm.oldPassword = ''
    passwordForm.newPassword = ''
    passwordForm.confirmPassword = ''
    
    // 延迟后自动退出登录
    setTimeout(() => {
      userStore.logout()
      window.location.href = '/login'
    }, 1500)
  } catch (error) {
    ElMessage.error('修改失败：' + (error.message || '原密码可能不正确'))
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  loadUserInfo()
})
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.settings-page {
  padding: 10px;
}

.page-header {
  margin-bottom: 24px;
}

.page-title {
  font-size: 24px;
  font-weight: 700;
  color: $text-primary;
  margin-bottom: 4px;
}

.page-desc {
  font-size: 14px;
  color: $text-tertiary;
}

.settings-tabs {
  background: white;
  border-radius: $radius-md;
  padding: 24px;
  box-shadow: $shadow-sm;
}

.settings-section {
  padding: 20px 0;
}

.section-title {
  font-size: 18px;
  font-weight: 600;
  color: $text-primary;
  margin-bottom: 20px;
  padding-bottom: 12px;
  border-bottom: 2px solid $border-light;
}

.info-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
  gap: 16px;
}

.info-item {
  padding: 16px;
  background: $bg-tertiary;
  border-radius: $radius-md;
  display: flex;
  align-items: center;
  gap: 12px;
  
  .label {
    font-weight: 600;
    color: $text-secondary;
  }
  
  .value {
    color: $primary-color;
    font-weight: 500;
  }
}
</style>
