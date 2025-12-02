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

      <!-- 系统管理 - APP版本管理 -->
      <el-tab-pane label="系统管理" name="system">
        <div class="settings-section">
          <h3 class="section-title">APP版本管理</h3>
          
          <!-- 搜索和操作栏 -->
          <el-row :gutter="16" style="margin-bottom: 20px;">
            <el-col :span="6">
              <el-select v-model="versionFilter.platform" placeholder="平台筛选" clearable @change="loadVersionList" style="width: 100%;">
                <el-option label="全部平台" value="" />
                <el-option label="HarmonyOS" value="harmonyos" />
              </el-select>
            </el-col>
            <el-col :span="6">
              <el-select v-model="versionFilter.status" placeholder="状态筛选" clearable @change="filterVersions" style="width: 100%;">
                <el-option label="全部状态" value="" />
                <el-option label="已启用" value="enabled" />
                <el-option label="已禁用" value="disabled" />
              </el-select>
            </el-col>
            <el-col :span="6">
              <el-button @click="loadVersionList">
                <el-icon><RefreshRight /></el-icon>
                刷新
              </el-button>
            </el-col>
            <el-col :span="6" style="text-align: right;">
              <el-button type="primary" @click="createNewVersion">
                <el-icon><Plus /></el-icon>
                新建版本
              </el-button>
            </el-col>
          </el-row>

          <!-- 版本列表 -->
          <el-table :data="versionList" border stripe v-loading="versionLoading">
            <el-table-column prop="versionName" label="版本号" width="120" />
            <el-table-column prop="versionCode" label="版本代码" width="120" />
            <el-table-column prop="platform" label="平台" width="120">
              <template #default="{ row }">
                <el-tag v-if="row.platform === 'harmonyos'" type="success">HarmonyOS</el-tag>
                <el-tag v-else>{{ row.platform }}</el-tag>
              </template>
            </el-table-column>
            <el-table-column prop="updateTitle" label="更新标题" show-overflow-tooltip />
            <el-table-column prop="fileSize" label="大小(MB)" width="100" />
            <el-table-column label="强制更新" width="100" align="center">
              <template #default="{ row }">
                <el-tag v-if="row.isForceUpdate" type="danger" size="small">是</el-tag>
                <el-tag v-else type="info" size="small">否</el-tag>
              </template>
            </el-table-column>
            <el-table-column label="状态" width="80" align="center">
              <template #default="{ row }">
                <el-tag v-if="row.isEnabled" type="success" size="small">启用</el-tag>
                <el-tag v-else type="info" size="small">禁用</el-tag>
              </template>
            </el-table-column>
            <el-table-column label="操作" width="260" fixed="right">
              <template #default="{ row }">
                <el-button size="small" type="primary" @click="editVersion(row)">编辑</el-button>
                <el-button size="small" :type="row.isEnabled ? 'warning' : 'success'" 
                  @click="toggleVersionStatus(row)">
                  {{ row.isEnabled ? '禁用' : '启用' }}
                </el-button>
                <el-button size="small" type="danger" @click="deleteVersion(row)">删除</el-button>
              </template>
            </el-table-column>
          </el-table>

          <!-- 分页 -->
          <div style="margin-top: 20px; text-align: right;">
            <el-pagination
              v-model:current-page="versionPagination.page"
              v-model:page-size="versionPagination.size"
              :page-sizes="[10, 20, 50]"
              :total="versionPagination.total"
              layout="total, sizes, prev, pager, next, jumper"
              @size-change="loadVersionList"
              @current-change="loadVersionList"
            />
          </div>

          <!-- 版本对话框 -->
          <el-dialog v-model="showVersionDialog" :title="editingVersion ? '编辑版本' : '新建版本'" width="600px">
            <el-form :model="versionForm" label-width="120px">
              <el-form-item label="版本号" required>
                <el-input v-model="versionForm.versionName" placeholder="如: 1.0.4" />
              </el-form-item>
              <el-form-item label="版本代码" required>
                <el-input-number v-model="versionForm.versionCode" :min="1" placeholder="如: 1000002" style="width: 100%;" />
                <div style="color: #909399; font-size: 12px; margin-top: 5px;">
                  ⚠️ 版本代码必须递增！当前最新：v1.0.3 (1000001)，建议设置为 1000002 或更大
                </div>
              </el-form-item>
              <el-form-item label="平台" required>
                <el-select v-model="versionForm.platform">
                  <el-option label="HarmonyOS" value="harmonyos" />
                </el-select>
              </el-form-item>
              <el-form-item label="更新标题" required>
                <el-input v-model="versionForm.updateTitle" placeholder="如: 发现新版本 v1.0.4" />
              </el-form-item>
              <el-form-item label="更新描述">
                <el-input v-model="versionForm.updateDescription" type="textarea" :rows="2" />
              </el-form-item>
              <el-form-item label="AppGallery地址">
                <el-input v-model="versionForm.appGalleryUrl" />
              </el-form-item>
              <el-form-item label="文件大小(MB)">
                <el-input-number v-model="versionForm.fileSize" :min="0" :precision="1" />
              </el-form-item>
              <el-form-item label="更新日志">
                <el-input v-model="versionForm.changeLog" type="textarea" :rows="4" />
              </el-form-item>
              <el-form-item label="强制更新">
                <el-switch v-model="versionForm.isForceUpdate" />
              </el-form-item>
              <el-form-item label="启用">
                <el-switch v-model="versionForm.isEnabled" />
              </el-form-item>
            </el-form>
            <template #footer>
              <el-button @click="showVersionDialog = false">取消</el-button>
              <el-button type="primary" @click="saveVersion" :loading="saving">保存</el-button>
            </template>
          </el-dialog>
        </div>
      </el-tab-pane>
    </el-tabs>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted, watch } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useUserStore } from '@/stores/user'
import { getCurrentUser, updateProfile, changePassword as changePasswordAPI } from '@/api/user'
import appVersionApi from '@/api/appVersion'
import { Plus, RefreshRight } from '@element-plus/icons-vue'

const userStore = useUserStore()
const activeTab = ref('basic')
const loading = ref(false)

// APP版本管理相关
const versionLoading = ref(false)
const versionList = ref([])
const allVersions = ref([]) // 所有版本数据
const showVersionDialog = ref(false)
const editingVersion = ref(null)
const saving = ref(false)
const versionFilter = reactive({
  platform: '',
  status: ''
})
const versionPagination = reactive({
  page: 1,
  size: 10,
  total: 0
})
const versionForm = reactive({
  versionName: '',
  versionCode: null,
  platform: 'harmonyos',
  isForceUpdate: false,
  isEnabled: true,
  updateTitle: '',
  updateDescription: '',
  appGalleryUrl: '',
  fileSize: null,
  changeLog: ''
})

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

// 加载版本列表
const loadVersionList = async () => {
  versionLoading.value = true
  try {
    const params = {
      page: versionPagination.page,
      size: versionPagination.size,
      platform: versionFilter.platform || undefined
    }
    const response = await appVersionApi.getVersionList(params)
    console.log('Settings页面版本列表响应:', response)
    
    if (response.success) {
      allVersions.value = response.data.records || []
      versionPagination.total = response.data.total || 0
      filterVersions() // 应用状态筛选
    } else {
      ElMessage.error(response.message || '加载失败')
    }
  } catch (error) {
    console.error('加载版本列表失败:', error)
    ElMessage.error('加载失败: ' + (error.message || ''))
  } finally {
    versionLoading.value = false
  }
}

// 筛选版本列表
const filterVersions = () => {
  let filtered = [...allVersions.value]
  
  if (versionFilter.status === 'enabled') {
    filtered = filtered.filter(v => v.isEnabled)
  } else if (versionFilter.status === 'disabled') {
    filtered = filtered.filter(v => !v.isEnabled)
  }
  
  versionList.value = filtered
}

// 创建新版本
const createNewVersion = () => {
  editingVersion.value = null
  Object.assign(versionForm, {
    versionName: '',
    versionCode: null,
    platform: 'harmonyos',
    isForceUpdate: false,
    isEnabled: true,
    updateTitle: '',
    updateDescription: '',
    appGalleryUrl: '',
    fileSize: null,
    changeLog: ''
  })
  showVersionDialog.value = true
}

// 编辑版本
const editVersion = (row) => {
  editingVersion.value = row
  Object.assign(versionForm, {
    versionName: row.versionName,
    versionCode: row.versionCode,
    platform: row.platform,
    isForceUpdate: row.isForceUpdate,
    isEnabled: row.isEnabled,
    updateTitle: row.updateTitle,
    updateDescription: row.updateDescription,
    appGalleryUrl: row.appGalleryUrl,
    fileSize: row.fileSize,
    changeLog: row.changeLog
  })
  showVersionDialog.value = true
}

// 保存版本
const saveVersion = async () => {
  if (!versionForm.versionName || !versionForm.versionCode || !versionForm.updateTitle) {
    ElMessage.warning('请填写必填项')
    return
  }
  
  saving.value = true
  try {
    if (editingVersion.value) {
      await appVersionApi.updateVersion(editingVersion.value.id, versionForm)
      ElMessage.success('更新成功')
    } else {
      await appVersionApi.createVersion(versionForm)
      ElMessage.success('创建成功')
    }
    showVersionDialog.value = false
    editingVersion.value = null
    // 重置表单
    Object.assign(versionForm, {
      versionName: '',
      versionCode: null,
      platform: 'harmonyos',
      isForceUpdate: false,
      isEnabled: true,
      updateTitle: '',
      updateDescription: '',
      appGalleryUrl: '',
      fileSize: null,
      changeLog: ''
    })
    loadVersionList()
  } catch (error) {
    ElMessage.error('保存失败: ' + (error.message || ''))
  } finally {
    saving.value = false
  }
}

// 切换版本状态
const toggleVersionStatus = async (row) => {
  try {
    const action = row.isEnabled ? '禁用' : '启用'
    await ElMessageBox.confirm(`确定要${action}该版本吗？`, '提示', {
      type: 'warning'
    })
    
    await appVersionApi.toggleStatus(row.id, !row.isEnabled)
    ElMessage.success(`${action}成功`)
    loadVersionList()
  } catch (error) {
    if (error !== 'cancel') {
      ElMessage.error('操作失败')
    }
  }
}

// 删除版本
const deleteVersion = async (row) => {
  try {
    await ElMessageBox.confirm(
      `确定要删除版本 ${row.versionName} 吗？此操作不可恢复！`,
      '警告',
      {
        type: 'warning',
        confirmButtonText: '确定删除',
        cancelButtonText: '取消'
      }
    )
    
    const response = await appVersionApi.deleteVersion(row.id)
    if (response.success) {
      ElMessage.success('删除成功')
      loadVersionList()
    } else {
      ElMessage.error(response.message || '删除失败')
    }
  } catch (error) {
    if (error !== 'cancel') {
      console.error('删除失败:', error)
      ElMessage.error('删除失败')
    }
  }
}

// 监听标签切换，加载版本列表
watch(activeTab, (newVal) => {
  if (newVal === 'system') {
    loadVersionList()
  }
})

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

.management-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
  gap: 20px;
}

.management-card {
  background: white;
  border: 2px solid $border-light;
  border-radius: $radius-lg;
  padding: 24px;
  display: flex;
  align-items: center;
  gap: 16px;
  cursor: pointer;
  transition: all 0.3s ease;
  
  &:hover:not(.disabled) {
    border-color: $primary-color;
    box-shadow: 0 4px 12px rgba($primary-color, 0.15);
    transform: translateY(-2px);
  }
  
  &.disabled {
    opacity: 0.5;
    cursor: not-allowed;
    
    &:hover {
      border-color: $border-light;
    }
  }
}

.card-icon {
  flex-shrink: 0;
  width: 60px;
  height: 60px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(135deg, $primary-color 0%, lighten($primary-color, 10%) 100%);
  border-radius: $radius-md;
  color: white;
}

.card-content {
  flex: 1;
}

.card-title {
  font-size: 16px;
  font-weight: 600;
  color: $text-primary;
  margin-bottom: 4px;
}

.card-desc {
  font-size: 13px;
  color: $text-tertiary;
  margin: 0;
}

.card-arrow {
  flex-shrink: 0;
  font-size: 20px;
  color: $text-disabled;
  transition: transform 0.3s ease;
  
  .management-card:hover:not(.disabled) & {
    transform: translateX(4px);
    color: $primary-color;
  }
}
</style>
