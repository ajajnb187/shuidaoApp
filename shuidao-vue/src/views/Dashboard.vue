<template>
  <div class="dashboard-container">
    <!-- 欢迎横幅 -->
    <div class="welcome-banner">
      <div class="banner-content">
        <div class="welcome-text">
          <h1 class="greeting">你好，{{ userStore.username || '管理员' }} 👋</h1>
          <p class="date-time">{{ currentDateTime }}</p>
        </div>
        <div class="banner-decoration">
          <div class="floating-icon">🌾</div>
        </div>
      </div>
    </div>

    <!-- 统计卡片 -->
    <el-row :gutter="20" class="stats-cards">
      <el-col :xs="24" :sm="12" :md="6" v-for="(stat, index) in statsData" :key="index">
        <div class="stat-card" :class="`stat-card-${index + 1}`">
          <div class="stat-icon">
            <el-icon :size="40">
              <component :is="stat.icon" />
            </el-icon>
          </div>
          <div class="stat-info">
            <div class="stat-value">{{ stat.value }}</div>
            <div class="stat-label">{{ stat.label }}</div>
          </div>
          <div class="stat-trend" :class="stat.trend > 0 ? 'trend-up' : 'trend-down'">
            <el-icon v-if="stat.trend > 0"><CaretTop /></el-icon>
            <el-icon v-else><CaretBottom /></el-icon>
            <span>{{ Math.abs(stat.trend) }}%</span>
          </div>
        </div>
      </el-col>
    </el-row>

    <!-- 图表区域 -->
    <el-row :gutter="20" class="charts-row">
      <!-- 用户增长趋势 -->
      <el-col :xs="24" :lg="12">
        <div class="chart-card">
          <div class="card-header">
            <h3 class="card-title">
              <el-icon><TrendCharts /></el-icon>
              用户增长趋势
            </h3>
            <el-select v-model="userTrendDays" size="small" style="width: 100px">
              <el-option label="7天" :value="7" />
              <el-option label="15天" :value="15" />
              <el-option label="30天" :value="30" />
            </el-select>
          </div>
          <div ref="userChartRef" class="chart-container"></div>
        </div>
      </el-col>

      <!-- 检测使用趋势 -->
      <el-col :xs="24" :lg="12">
        <div class="chart-card">
          <div class="card-header">
            <h3 class="card-title">
              <el-icon><DataAnalysis /></el-icon>
              检测使用趋势
            </h3>
            <el-select v-model="detectionTrendDays" size="small" style="width: 100px">
              <el-option label="7天" :value="7" />
              <el-option label="15天" :value="15" />
              <el-option label="30天" :value="30" />
            </el-select>
          </div>
          <div ref="detectionChartRef" class="chart-container"></div>
        </div>
      </el-col>
    </el-row>

    <el-row :gutter="20" class="charts-row">
      <!-- 社区活跃度 -->
      <el-col :xs="24" :lg="12">
        <div class="chart-card">
          <div class="card-header">
            <h3 class="card-title">
              <el-icon><ChatDotRound /></el-icon>
              社区活跃度
            </h3>
          </div>
          <div ref="communityChartRef" class="chart-container"></div>
        </div>
      </el-col>

      <!-- 病害类型分布 -->
      <el-col :xs="24" :lg="12">
        <div class="chart-card">
          <div class="card-header">
            <h3 class="card-title">
              <el-icon><PieChart /></el-icon>
              病害类型分布
            </h3>
          </div>
          <div ref="diseaseChartRef" class="chart-container"></div>
        </div>
      </el-col>
    </el-row>

    <!-- 快捷操作 -->
    <div class="quick-actions-section">
      <h3 class="section-title">快捷操作</h3>
      <div class="quick-actions-grid">
        <div class="quick-action-item" @click="$router.push('/users')">
          <el-icon class="action-icon"><User /></el-icon>
          <span class="action-label">用户管理</span>
        </div>
        <div class="quick-action-item" @click="$router.push('/community/posts')">
          <el-icon class="action-icon"><ChatDotRound /></el-icon>
          <span class="action-label">帖子管理</span>
        </div>
        <div class="quick-action-item" @click="$router.push('/detection')">
          <el-icon class="action-icon"><Document /></el-icon>
          <span class="action-label">检测记录</span>
        </div>
        <div class="quick-action-item" @click="$router.push('/documents')">
          <el-icon class="action-icon"><FolderOpened /></el-icon>
          <span class="action-label">知识库</span>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, onUnmounted, watch } from 'vue'
import { useUserStore } from '@/stores/user'
import { getDashboardStats, getUserGrowthTrend, getDetectionTrend, getCommunityActivity } from '@/api/dashboard'
import * as echarts from 'echarts'
import dayjs from 'dayjs'

const userStore = useUserStore()
const currentDateTime = ref('')
const userTrendDays = ref(7)
const detectionTrendDays = ref(7)

// 图表引用
const userChartRef = ref(null)
const detectionChartRef = ref(null)
const communityChartRef = ref(null)
const diseaseChartRef = ref(null)

// 图表实例
let userChart = null
let detectionChart = null
let communityChart = null
let diseaseChart = null

// 统计数据
const statsData = ref([
  { label: '总用户数', value: 0, trend: 12.5, icon: 'User' },
  { label: '今日检测', value: 0, trend: 8.3, icon: 'Document' },
  { label: '社区帖子', value: 0, trend: -2.4, icon: 'ChatDotRound' },
  { label: '知识文档', value: 0, trend: 5.7, icon: 'FolderOpened' }
])

// 更新时间
const updateDateTime = () => {
  currentDateTime.value = dayjs().format('YYYY年MM月DD日 HH:mm:ss dddd')
}

// 加载仪表板数据
const loadDashboardStats = async () => {
  try {
    const res = await getDashboardStats()
    const data = res.data || res || {}
    
    statsData.value[0].value = data.totalUsers || 0
    statsData.value[1].value = data.todayDetections || 0
    statsData.value[2].value = data.totalPosts || 0
    statsData.value[3].value = data.totalDocuments || 0
    
    // 更新病害分布图表
    if (data.diseaseDistribution && typeof data.diseaseDistribution === 'object') {
      updateDiseaseChart(data.diseaseDistribution)
    }
  } catch (error) {
    console.error('加载统计数据失败:', error)
  }
}

// 加载用户增长趋势
const loadUserTrend = async () => {
  try {
    const res = await getUserGrowthTrend(userTrendDays.value)
    const data = res.data || res || {}
    
    if (data.dates && data.counts) {
      updateUserChart(data)
    }
  } catch (error) {
    console.error('加载用户趋势失败:', error)
  }
}

// 加载检测趋势
const loadDetectionTrend = async () => {
  try {
    const res = await getDetectionTrend(detectionTrendDays.value)
    const data = res.data || res || {}
    
    if (data.dates && data.counts) {
      updateDetectionChart(data)
    }
  } catch (error) {
    console.error('加载检测趋势失败:', error)
  }
}

// 加载社区活跃度
const loadCommunityActivity = async () => {
  try {
    const res = await getCommunityActivity(7)
    const data = res.data || res || {}
    
    if (data.dates && data.posts) {
      updateCommunityChart(data)
    }
  } catch (error) {
    console.error('加载社区活跃度失败:', error)
  }
}

// 更新用户增长图表
const updateUserChart = (data) => {
  if (!userChart) return
  
  const option = {
    tooltip: {
      trigger: 'axis',
      backgroundColor: 'rgba(255, 255, 255, 0.9)',
      borderColor: '#52c41a',
      borderWidth: 1,
      textStyle: { color: '#333' }
    },
    grid: { left: '3%', right: '4%', bottom: '3%', top: '10%', containLabel: true },
    xAxis: {
      type: 'category',
      boundaryGap: false,
      data: data.dates || [],
      axisLine: { lineStyle: { color: '#e0e0e0' } },
      axisLabel: { color: '#666' }
    },
    yAxis: {
      type: 'value',
      axisLine: { lineStyle: { color: '#e0e0e0' } },
      splitLine: { lineStyle: { color: '#f0f0f0', type: 'dashed' } },
      axisLabel: { color: '#666' }
    },
    series: [{
      name: '新增用户',
      type: 'line',
      smooth: true,
      data: data.counts || [],
      areaStyle: {
        color: new echarts.graphic.LinearGradient(0, 0, 0, 1, [
          { offset: 0, color: 'rgba(82, 196, 26, 0.3)' },
          { offset: 1, color: 'rgba(82, 196, 26, 0.05)' }
        ])
      },
      lineStyle: { width: 3, color: '#52c41a' },
      itemStyle: { color: '#52c41a', borderWidth: 2, borderColor: '#fff' }
    }]
  }
  
  userChart.setOption(option)
}

// 更新检测趋势图表
const updateDetectionChart = (data) => {
  if (!detectionChart) return
  
  const option = {
    tooltip: {
      trigger: 'axis',
      backgroundColor: 'rgba(255, 255, 255, 0.9)',
      borderColor: '#1890ff',
      borderWidth: 1
    },
    grid: { left: '3%', right: '4%', bottom: '3%', top: '10%', containLabel: true },
    xAxis: {
      type: 'category',
      data: data.dates || [],
      axisLine: { lineStyle: { color: '#e0e0e0' } },
      axisLabel: { color: '#666' }
    },
    yAxis: {
      type: 'value',
      axisLine: { lineStyle: { color: '#e0e0e0' } },
      splitLine: { lineStyle: { color: '#f0f0f0', type: 'dashed' } },
      axisLabel: { color: '#666' }
    },
    series: [{
      name: '检测次数',
      type: 'bar',
      data: data.counts || [],
      itemStyle: {
        color: new echarts.graphic.LinearGradient(0, 0, 0, 1, [
          { offset: 0, color: '#1890ff' },
          { offset: 1, color: '#69c0ff' }
        ]),
        borderRadius: [4, 4, 0, 0]
      },
      barWidth: '40%'
    }]
  }
  
  detectionChart.setOption(option)
}

// 更新社区活跃度图表
const updateCommunityChart = (data) => {
  if (!communityChart) return
  
  const option = {
    tooltip: {
      trigger: 'axis',
      backgroundColor: 'rgba(255, 255, 255, 0.9)',
      borderColor: '#52c41a',
      borderWidth: 1
    },
    legend: {
      data: ['帖子', '评论', '点赞'],
      top: 0,
      textStyle: { color: '#666' }
    },
    grid: { left: '3%', right: '4%', bottom: '3%', top: '15%', containLabel: true },
    xAxis: {
      type: 'category',
      data: data.dates || [],
      axisLine: { lineStyle: { color: '#e0e0e0' } },
      axisLabel: { color: '#666' }
    },
    yAxis: {
      type: 'value',
      axisLine: { lineStyle: { color: '#e0e0e0' } },
      splitLine: { lineStyle: { color: '#f0f0f0', type: 'dashed' } },
      axisLabel: { color: '#666' }
    },
    series: [
      {
        name: '帖子',
        type: 'line',
        smooth: true,
        data: data.posts || [],
        lineStyle: { color: '#52c41a' },
        itemStyle: { color: '#52c41a' }
      },
      {
        name: '评论',
        type: 'line',
        smooth: true,
        data: data.comments || [],
        lineStyle: { color: '#1890ff' },
        itemStyle: { color: '#1890ff' }
      },
      {
        name: '点赞',
        type: 'line',
        smooth: true,
        data: data.likes || [],
        lineStyle: { color: '#faad14' },
        itemStyle: { color: '#faad14' }
      }
    ]
  }
  
  communityChart.setOption(option)
}

// 更新病害分布图表
const updateDiseaseChart = (data) => {
  if (!diseaseChart) return
  
  const chartData = Object.entries(data).map(([name, value]) => ({ name, value }))
  
  const option = {
    tooltip: {
      trigger: 'item',
      formatter: '{b}: {c} ({d}%)',
      backgroundColor: 'rgba(255, 255, 255, 0.9)',
      borderColor: '#52c41a',
      borderWidth: 1
    },
    legend: {
      orient: 'vertical',
      right: '10%',
      top: 'center',
      textStyle: { color: '#666' }
    },
    series: [{
      name: '病害类型',
      type: 'pie',
      radius: ['40%', '70%'],
      center: ['35%', '50%'],
      data: chartData,
      emphasis: {
        itemStyle: {
          shadowBlur: 10,
          shadowOffsetX: 0,
          shadowColor: 'rgba(0, 0, 0, 0.5)'
        }
      },
      itemStyle: {
        borderRadius: 8,
        borderColor: '#fff',
        borderWidth: 2
      },
      label: {
        formatter: '{b}: {d}%',
        color: '#666'
      }
    }]
  }
  
  diseaseChart.setOption(option)
}

// 初始化图表
const initCharts = () => {
  userChart = echarts.init(userChartRef.value)
  detectionChart = echarts.init(detectionChartRef.value)
  communityChart = echarts.init(communityChartRef.value)
  diseaseChart = echarts.init(diseaseChartRef.value)
  
  // 响应式
  window.addEventListener('resize', () => {
    userChart?.resize()
    detectionChart?.resize()
    communityChart?.resize()
    diseaseChart?.resize()
  })
}

// 组件挂载
onMounted(() => {
  updateDateTime()
  const timer = setInterval(updateDateTime, 1000)
  
  initCharts()
  loadDashboardStats()
  loadUserTrend()
  loadDetectionTrend()
  loadCommunityActivity()
  
  onUnmounted(() => {
    clearInterval(timer)
    userChart?.dispose()
    detectionChart?.dispose()
    communityChart?.dispose()
    diseaseChart?.dispose()
  })
})

// 监听天数变化
watch(userTrendDays, loadUserTrend)
watch(detectionTrendDays, loadDetectionTrend)
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.dashboard-container {
  padding: 10px;
}

// ============ 欢迎横幅 ============
.welcome-banner {
  background: $gradient-green;
  border-radius: $radius-lg;
  padding: 30px 40px;
  margin-bottom: 20px;
  box-shadow: $shadow-md;
  position: relative;
  overflow: hidden;
}

.banner-content {
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: relative;
  z-index: 1;
}

.welcome-text {
  color: white;
  
  .greeting {
    font-size: 28px;
    font-weight: 700;
    margin-bottom: 8px;
  }
  
  .date-time {
    font-size: 14px;
    opacity: 0.9;
  }
}

.banner-decoration {
  .floating-icon {
    font-size: 80px;
    animation: bounce 2s infinite;
    filter: drop-shadow(0 4px 8px rgba(0, 0, 0, 0.2));
  }
}

// ============ 统计卡片 ============
.stats-cards {
  margin-bottom: 20px;
}

.stat-card {
  background: white;
  border-radius: $radius-lg;
  padding: 24px;
  box-shadow: $shadow-sm;
  display: flex;
  align-items: center;
  gap: 20px;
  transition: $transition-base;
  position: relative;
  overflow: hidden;
  
  &::before {
    content: '';
    position: absolute;
    top: 0;
    left: 0;
    width: 4px;
    height: 100%;
    background: $primary-color;
  }
  
  &:hover {
    transform: translateY(-4px);
    box-shadow: $shadow-hover;
  }
  
  &.stat-card-1 {
    &::before { background: #52c41a; }
    .stat-icon { background: linear-gradient(135deg, #52c41a, #73d13d); }
  }
  
  &.stat-card-2 {
    &::before { background: #1890ff; }
    .stat-icon { background: linear-gradient(135deg, #1890ff, #40a9ff); }
  }
  
  &.stat-card-3 {
    &::before { background: #faad14; }
    .stat-icon { background: linear-gradient(135deg, #faad14, #ffc53d); }
  }
  
  &.stat-card-4 {
    &::before { background: #f5222d; }
    .stat-icon { background: linear-gradient(135deg, #f5222d, #ff4d4f); }
  }
}

.stat-icon {
  width: 70px;
  height: 70px;
  border-radius: $radius-md;
  display: flex;
  align-items: center;
  justify-content: center;
  color: white;
  flex-shrink: 0;
}

.stat-info {
  flex: 1;
  
  .stat-value {
    font-size: 32px;
    font-weight: 700;
    color: $text-primary;
    line-height: 1;
    margin-bottom: 8px;
  }
  
  .stat-label {
    font-size: 14px;
    color: $text-tertiary;
  }
}

.stat-trend {
  display: flex;
  align-items: center;
  gap: 4px;
  font-size: 14px;
  font-weight: 600;
  padding: 4px 8px;
  border-radius: 4px;
  
  &.trend-up {
    color: #52c41a;
    background: rgba(82, 196, 26, 0.1);
  }
  
  &.trend-down {
    color: #f5222d;
    background: rgba(245, 34, 45, 0.1);
  }
}

// ============ 图表卡片 ============
.charts-row {
  margin-bottom: 20px;
}

.chart-card {
  background: white;
  border-radius: $radius-lg;
  padding: 24px;
  box-shadow: $shadow-sm;
  height: 400px;
  display: flex;
  flex-direction: column;
}

.card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 20px;
}

.card-title {
  font-size: 18px;
  font-weight: 600;
  color: $text-primary;
  display: flex;
  align-items: center;
  gap: 8px;
  
  .el-icon {
    color: $primary-color;
  }
}

.chart-container {
  flex: 1;
  width: 100%;
}

// ============ 快捷操作 ============
.quick-actions-section {
  background: white;
  border-radius: $radius-lg;
  padding: 24px;
  box-shadow: $shadow-sm;
}

.section-title {
  font-size: 18px;
  font-weight: 600;
  color: $text-primary;
  margin-bottom: 20px;
}

.quick-actions-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(200px, 1fr));
  gap: 16px;
}

.quick-action-item {
  padding: 24px;
  background: $gradient-light;
  border-radius: $radius-md;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 12px;
  cursor: pointer;
  transition: $transition-base;
  border: 2px solid transparent;
  
  &:hover {
    border-color: $primary-color;
    transform: translateY(-4px);
    box-shadow: $shadow-hover;
  }
  
  .action-icon {
    font-size: 36px;
    color: $primary-color;
  }
  
  .action-label {
    font-size: 14px;
    font-weight: 600;
    color: $text-primary;
  }
}

@keyframes bounce {
  0%, 100% {
    transform: translateY(0);
  }
  50% {
    transform: translateY(-10px);
  }
}
</style>
