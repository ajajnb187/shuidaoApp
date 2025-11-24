<template>
  <div class="user-management">
    <!-- 页面标题 -->
    <div class="page-header">
      <div class="header-left">
        <h2 class="page-title">👥 用户管理</h2>
        <p class="page-desc">管理系统用户信息，查看用户统计数据</p>
      </div>
      <div class="header-right">
        <el-button type="primary" :icon="Refresh" @click="loadUsers">刷新数据</el-button>
      </div>
    </div>

    <!-- 统计卡片 -->
    <el-row :gutter="16" class="stats-row">
      <el-col :xs="24" :sm="12" :md="6">
        <div class="mini-stat-card card-green">
          <div class="stat-icon"><el-icon><UserFilled /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.totalUsers }}</div>
            <div class="stat-label">总用户数</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="12" :md="6">
        <div class="mini-stat-card card-blue">
          <div class="stat-icon"><el-icon><CircleCheck /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.activeUsers }}</div>
            <div class="stat-label">活跃用户</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="12" :md="6">
        <div class="mini-stat-card card-orange">
          <div class="stat-icon"><el-icon><Star /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.newUsersToday }}</div>
            <div class="stat-label">今日新增</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="12" :md="6">
        <div class="mini-stat-card card-purple">
          <div class="stat-icon"><el-icon><TrendCharts /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.growthRate }}%</div>
            <div class="stat-label">增长率</div>
          </div>
        </div>
      </el-col>
    </el-row>

    <!-- 搜索和筛选 -->
    <div class="search-section">
      <el-input
        v-model="keyword"
        placeholder="搜索用户名、手机号..."
        :prefix-icon="Search"
        size="large"
        clearable
        @clear="loadUsers"
        @keyup.enter="loadUsers"
        class="search-input"
      />
      <el-button type="primary" size="large" :icon="Search" @click="loadUsers">
        搜索
      </el-button>
    </div>

    <!-- 用户列表 -->
    <div class="table-container">
      <el-table
        v-loading="loading"
        :data="userList"
        stripe
        style="width: 100%"
        :header-cell-style="{ background: '#fafafa', color: '#333', fontWeight: '600' }"
      >
        <el-table-column type="index" label="序号" width="70" align="center" />
        
        <el-table-column prop="username" label="用户名" min-width="120">
          <template #default="{ row }">
            <div class="user-cell">
              <el-avatar :size="36" style="background: linear-gradient(135deg, #52c41a, #73d13d)">
                {{ row.username.charAt(0).toUpperCase() }}
              </el-avatar>
              <span class="username">{{ row.username }}</span>
            </div>
          </template>
        </el-table-column>
        
        <el-table-column prop="nickname" label="昵称" min-width="100" />
        
        <el-table-column prop="phone" label="手机号" min-width="120" />
        
        <el-table-column prop="email" label="邮箱" min-width="160" />
        
        <el-table-column prop="status" label="状态" width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'danger'" size="small">
              {{ row.status === 1 ? '正常' : '禁用' }}
            </el-tag>
          </template>
        </el-table-column>
        
        <el-table-column prop="createTime" label="注册时间" width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.createTime) }}
          </template>
        </el-table-column>
        
        <el-table-column label="操作" width="200" fixed="right" align="center">
          <template #default="{ row }">
            <el-button
              :type="row.status === 1 ? 'warning' : 'success'"
              size="small"
              @click="toggleUserStatus(row)"
            >
              {{ row.status === 1 ? '禁用' : '启用' }}
            </el-button>
            <el-button
              type="danger"
              size="small"
              @click="handleDelete(row)"
            >
              删除
            </el-button>
          </template>
        </el-table-column>
      </el-table>

      <!-- 分页 -->
      <div class="pagination-wrapper">
        <el-pagination
          v-model:current-page="currentPage"
          v-model:page-size="pageSize"
          :total="total"
          :page-sizes="[10, 20, 50, 100]"
          layout="total, sizes, prev, pager, next, jumper"
          @size-change="loadUsers"
          @current-change="loadUsers"
        />
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { getUserList, updateUserStatus, deleteUser, getUserStats } from '@/api/user'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Refresh, Search, UserFilled, CircleCheck, Star, TrendCharts } from '@element-plus/icons-vue'
import dayjs from 'dayjs'

const loading = ref(false)
const userList = ref([])
const keyword = ref('')
const currentPage = ref(1)
const pageSize = ref(20)
const total = ref(0)

const stats = ref({
  totalUsers: 0,
  activeUsers: 0,
  newUsersToday: 0,
  growthRate: 0
})

// 格式化时间
const formatDateTime = (dateTime) => {
  return dayjs(dateTime).format('YYYY-MM-DD HH:mm')
}

// 加载用户列表
const loadUsers = async () => {
  loading.value = true
  try {
    const res = await getUserList({
      page: currentPage.value,
      size: pageSize.value,
      keyword: keyword.value
    })
    
    // 确保正确解析返回数据
    const data = res.data || {}
    const records = data.records || []
    
    // 确保每个用户的 status 字段是数字类型
    userList.value = records.map(user => ({
      ...user,
      status: Number(user.status)
    }))
    
    total.value = data.total || 0
    
    console.log('✅ 用户列表加载成功:', userList.value.length, '条记录')
    console.log('📋 用户状态示例:', userList.value.slice(0, 3).map(u => ({ 
      id: u.id, 
      username: u.username, 
      status: u.status,
      statusType: typeof u.status
    })))
  } catch (error) {
    ElMessage.error('加载用户列表失败')
    console.error('❌ 加载用户列表错误:', error)
  } finally {
    loading.value = false
  }
}

// 加载统计数据
const loadStats = async () => {
  try {
    const res = await getUserStats()
    const data = res.data || res || {}
    stats.value = {
      totalUsers: data.totalUsers || 0,
      activeUsers: data.activeUsers || 0,
      newUsersToday: data.newUsersToday || 0,
      growthRate: data.growthRate || 0
    }
  } catch (error) {
    console.error('加载统计数据失败', error)
  }
}

// 切换用户状态
const toggleUserStatus = async (user) => {
  // 确保状态是数字类型进行比较
  const currentStatus = Number(user.status)
  const newStatus = currentStatus === 1 ? 0 : 1
  const action = newStatus === 1 ? '启用' : '禁用'
  
  console.log('🔄 切换用户状态:', {
    userId: user.id,
    username: user.username,
    currentStatus: user.status,
    currentStatusType: typeof user.status,
    currentStatusNum: currentStatus,
    newStatus: newStatus,
    action: action
  })
  
  ElMessageBox.confirm(
    `确定要${action}用户 "${user.username}" 吗？<br><br>当前状态：${currentStatus === 1 ? '<span style="color: #52c41a;">正常</span>' : '<span style="color: #ff4d4f;">禁用</span>'}<br>操作后：${newStatus === 1 ? '<span style="color: #52c41a;">正常</span>' : '<span style="color: #ff4d4f;">禁用</span>'}`,
    '确认操作',
    {
      confirmButtonText: '确定',
      cancelButtonText: '取消',
      type: 'warning',
      dangerouslyUseHTMLString: true
    }
  ).then(async () => {
    loading.value = true
    try {
      console.log(`📤 发送${action}请求:`, { userId: user.id, newStatus })
      const res = await updateUserStatus(user.id, newStatus)
      console.log('📥 状态更新响应:', res)
      
      ElMessage.success(`${action}成功`)
      
      // 立即在列表中更新该用户的状态（确保 UI 立即响应）
      const index = userList.value.findIndex(u => u.id === user.id)
      if (index !== -1) {
        userList.value[index].status = newStatus
        console.log('✅ 本地状态已更新:', { index, newStatus })
      }
      
      // 重新加载列表和统计数据以确保数据一致性
      console.log('🔄 重新加载数据...')
      await Promise.all([loadUsers(), loadStats()])
      
      console.log('✅ 用户状态更新完成')
    } catch (error) {
      ElMessage.error(`${action}失败：` + (error.message || '请稍后重试'))
      console.error(`❌ ${action}用户失败:`, error)
    } finally {
      loading.value = false
    }
  }).catch(() => {
    console.log('⚠️ 用户取消操作')
  })
}

// 删除用户
const handleDelete = (user) => {
  ElMessageBox.confirm(
    `确定要删除用户 "${user.username}" 吗？此操作不可恢复！`,
    '危险操作',
    {
      confirmButtonText: '确定删除',
      cancelButtonText: '取消',
      type: 'error'
    }
  ).then(async () => {
    try {
      console.log('准备删除用户:', user.id)
      const res = await deleteUser(user.id)
      console.log('删除用户响应:', res)
      
      ElMessage.success('删除成功')
      
      // 重新加载列表和统计数据
      await loadUsers()
      await loadStats()
    } catch (error) {
      ElMessage.error('删除失败：' + (error.message || '请稍后重试'))
      console.error('删除用户失败:', error)
    }
  }).catch(() => {})
}

onMounted(() => {
  loadUsers()
  loadStats()
})
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.user-management {
  padding: 10px;
}

// ============ 页面头部 ============
.page-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 24px;
}

.header-left {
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
}

// ============ 统计卡片 ============
.stats-row {
  margin-bottom: 24px;
}

.mini-stat-card {
  background: white;
  border-radius: $radius-md;
  padding: 20px;
  display: flex;
  align-items: center;
  gap: 16px;
  box-shadow: $shadow-sm;
  transition: $transition-base;
  
  &:hover {
    transform: translateY(-4px);
    box-shadow: $shadow-hover;
  }
  
  .stat-icon {
    width: 56px;
    height: 56px;
    border-radius: 12px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 24px;
    color: white;
  }
  
  .stat-content {
    flex: 1;
    
    .stat-value {
      font-size: 28px;
      font-weight: 700;
      color: $text-primary;
      line-height: 1;
      margin-bottom: 6px;
    }
    
    .stat-label {
      font-size: 13px;
      color: $text-tertiary;
    }
  }
  
  &.card-green .stat-icon {
    background: linear-gradient(135deg, #52c41a, #73d13d);
  }
  
  &.card-blue .stat-icon {
    background: linear-gradient(135deg, #1890ff, #40a9ff);
  }
  
  &.card-orange .stat-icon {
    background: linear-gradient(135deg, #faad14, #ffc53d);
  }
  
  &.card-purple .stat-icon {
    background: linear-gradient(135deg, #722ed1, #9254de);
  }
}

// ============ 搜索区域 ============
.search-section {
  background: white;
  border-radius: $radius-md;
  padding: 20px;
  margin-bottom: 20px;
  box-shadow: $shadow-sm;
  display: flex;
  gap: 12px;
  
  .search-input {
    flex: 1;
    max-width: 400px;
  }
}

// ============ 表格容器 ============
.table-container {
  background: white;
  border-radius: $radius-md;
  padding: 20px;
  box-shadow: $shadow-sm;
}

.user-cell {
  display: flex;
  align-items: center;
  gap: 12px;
  
  .username {
    font-weight: 600;
    color: $text-primary;
  }
}

// ============ 分页 ============
.pagination-wrapper {
  margin-top: 20px;
  display: flex;
  justify-content: flex-end;
}

// ============ 动画 ============
.mini-stat-card {
  animation: fadeIn 0.5s ease;
}

@keyframes fadeIn {
  from {
    opacity: 0;
    transform: translateY(20px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}
</style>
