<template>
  <div class="detection-management">
    <div class="page-header">
      <div class="header-left">
        <h2 class="page-title">🔍 检测记录管理</h2>
        <p class="page-desc">查看所有用户的病虫害检测记录</p>
      </div>
      <el-button type="primary" :icon="Refresh" @click="loadRecords">刷新</el-button>
    </div>

    <!-- 统计卡片 -->
    <el-row :gutter="16" class="stats-row">
      <el-col :xs="24" :sm="8">
        <div class="mini-stat-card card-blue">
          <div class="stat-icon"><el-icon><Document /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.totalDetections }}</div>
            <div class="stat-label">总检测次数</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="8">
        <div class="mini-stat-card card-green">
          <div class="stat-icon"><el-icon><Calendar /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.todayDetections }}</div>
            <div class="stat-label">今日检测</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="8">
        <div class="mini-stat-card card-orange">
          <div class="stat-icon"><el-icon><TrendCharts /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.thisWeekDetections }}</div>
            <div class="stat-label">本周检测</div>
          </div>
        </div>
      </el-col>
    </el-row>

    <!-- 筛选区域 -->
    <div class="filter-section">
      <el-row :gutter="16" align="middle">
        <el-col :span="8">
          <el-select
            v-model="selectedDisease"
            placeholder="选择病虫害类型"
            clearable
            @change="loadRecords"
            style="width: 100%"
          >
            <el-option label="全部" value="" />
            <el-option
              v-for="name in diseaseNames"
              :key="name"
              :label="name"
              :value="name"
            />
          </el-select>
        </el-col>
        <el-col :span="10">
          <el-date-picker
            v-model="dateRange"
            type="daterange"
            range-separator="至"
            start-placeholder="开始日期"
            end-placeholder="结束日期"
            @change="loadRecords"
            style="width: 100%"
          />
        </el-col>
        <el-col :span="6">
          <el-button
            type="primary"
            :icon="Download"
            @click="handleExport"
            :disabled="selectedRecords.length === 0"
            :loading="exporting"
          >
            导出选中 ({{ selectedRecords.length }})
          </el-button>
        </el-col>
      </el-row>
    </div>

    <!-- 检测记录列表 -->
    <div class="table-container">
      <el-table
        v-loading="loading"
        :data="recordList"
        stripe
        style="width: 100%"
        :header-cell-style="{ background: '#fafafa', color: '#333', fontWeight: '600' }"
        @selection-change="handleSelectionChange"
      >
        <el-table-column type="selection" width="55" align="center" />
        <el-table-column type="index" label="序号" width="70" align="center" />
        
        <el-table-column prop="userName" label="用户" min-width="100" />
        
        <el-table-column prop="diseaseName" label="病虫害" min-width="120">
          <template #default="{ row }">
            <el-tag type="primary">{{ row.diseaseName || '未知' }}</el-tag>
          </template>
        </el-table-column>
        
        <el-table-column prop="imageUrl" label="图片" width="100" align="center">
          <template #default="{ row }">
            <el-image
              v-if="row.imageUrl"
              :src="row.imageUrl"
              :preview-src-list="[row.imageUrl]"
              fit="cover"
              style="width: 60px; height: 60px; border-radius: 8px; cursor: pointer;"
            />
          </template>
        </el-table-column>
        
        <el-table-column prop="detectTime" label="检测时间" min-width="160">
          <template #default="{ row }">
            {{ formatDateTime(row.detectTime) }}
          </template>
        </el-table-column>
      </el-table>

      <div class="pagination-wrapper">
        <el-pagination
          :current-page="currentPage"
          :page-size="pageSize"
          :total="total"
          layout="total, prev, pager, next"
          @current-change="handlePageChange"
        />
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { getAllDetectionRecords, getGlobalDetectionStats, getDiseaseNames, exportDataset } from '@/api/detection'
import { ElMessage } from 'element-plus'
import { Refresh, Document, Calendar, TrendCharts, Download } from '@element-plus/icons-vue'
import dayjs from 'dayjs'

const loading = ref(false)
const recordList = ref([])
const dateRange = ref([])
const currentPage = ref(1)
const pageSize = ref(20)
const total = ref(0)
const selectedDisease = ref('')
const diseaseNames = ref([])
const selectedRecords = ref([])
const exporting = ref(false)

const stats = ref({
  totalDetections: 0,
  todayDetections: 0,
  thisWeekDetections: 0
})

const formatDateTime = (dateTime) => {
  return dayjs(dateTime).format('YYYY-MM-DD HH:mm')
}

const getDiseaseTagType = (diseaseType) => {
  const types = {
    '稻瘟病': 'danger',
    '纹枯病': 'warning',
    '白叶枯病': 'danger',
    '健康': 'success'
  }
  return types[diseaseType] || 'info'
}

const getConfidenceColor = (confidence) => {
  if (confidence >= 0.9) return '#52c41a'
  if (confidence >= 0.7) return '#faad14'
  return '#f5222d'
}

const loadRecords = async () => {
  loading.value = true
  try {
    const params = {
      page: currentPage.value,
      size: pageSize.value
    }
    
    // 添加病虫害筛选
    if (selectedDisease.value) {
      params.diseaseName = selectedDisease.value
    }
    
    // 添加日期筛选
    if (dateRange.value && dateRange.value.length === 2) {
      params.startDate = dayjs(dateRange.value[0]).format('YYYY-MM-DD')
      params.endDate = dayjs(dateRange.value[1]).format('YYYY-MM-DD')
    }
    
    const res = await getAllDetectionRecords(params)
    const data = res.data || res || {}
    recordList.value = data.records || []
    total.value = data.total || 0
    
    console.log('🔍 前端收到的数据:', {
      records数量: recordList.value.length,
      total: total.value,
      原始data: data
    })
  } catch (error) {
    ElMessage.error('加载失败')
  } finally {
    loading.value = false
  }
}

const loadStats = async () => {
  try {
    const res = await getGlobalDetectionStats()
    const data = res.data || res || {}
    stats.value = {
      totalDetections: data.totalDetections || 0,
      todayDetections: data.todayDetections || 0,
      thisWeekDetections: data.thisWeekDetections || 0
    }
  } catch (error) {
    console.error('加载统计失败')
  }
}

const loadDiseaseNames = async () => {
  try {
    const res = await getDiseaseNames()
    const data = res.data || res || []
    diseaseNames.value = Array.isArray(data) ? data : []
    console.log('✅ 加载病虫害名称列表成功:', diseaseNames.value.length, '个')
  } catch (error) {
    console.error('❌ 加载病虫害名称列表失败:', error)
    // 如果是404错误，说明后端接口不存在，可能需要重启后端服务
    if (error.message && error.message.includes('404')) {
      console.warn('⚠️ 接口不存在，请确保后端服务已重启并加载了最新代码')
    }
    // 不显示错误提示，避免影响页面使用
    diseaseNames.value = []
  }
}

const handleSelectionChange = (selection) => {
  selectedRecords.value = selection
}

const handlePageChange = (page) => {
  currentPage.value = page
  loadRecords()
}

const handleExport = async () => {
  if (selectedRecords.value.length === 0) {
    ElMessage.warning('请先选择要导出的记录')
    return
  }
  
  exporting.value = true
  try {
    const recordIds = selectedRecords.value.map(r => r.id)
    
    // 确定病虫害名称（优先使用筛选框的值）
    let diseaseName = selectedDisease.value
    
    // 如果筛选框没选，但所有选中的记录是同一个病虫害，用那个病虫害名
    if (!diseaseName && selectedRecords.value.length > 0) {
      const uniqueDiseases = [...new Set(selectedRecords.value.map(r => r.diseaseName))]
      if (uniqueDiseases.length === 1 && uniqueDiseases[0]) {
        diseaseName = uniqueDiseases[0]
      }
    }
    
    const exportData = {
      diseaseName: diseaseName,
      recordIds: recordIds
    }
    
    const res = await exportDataset(exportData)
    
    // 创建下载链接
    const blob = new Blob([res], { type: 'application/zip' })
    const url = window.URL.createObjectURL(blob)
    const link = document.createElement('a')
    link.href = url
    
    // 压缩包名直接使用病虫害名称
    const filename = diseaseName 
      ? `${diseaseName}.zip` 
      : '检测数据集.zip'
    link.download = filename
    
    document.body.appendChild(link)
    link.click()
    document.body.removeChild(link)
    window.URL.revokeObjectURL(url)
    
    ElMessage.success(`成功导出 ${selectedRecords.value.length} 张图片`)
  } catch (error) {
    console.error('导出失败:', error)
    ElMessage.error('导出失败，请重试')
  } finally {
    exporting.value = false
  }
}

onMounted(() => {
  loadRecords()
  loadStats()
  loadDiseaseNames()
})
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.detection-management {
  padding: 10px;
}

.page-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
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
  
  &.card-blue .stat-icon {
    background: linear-gradient(135deg, #1890ff, #40a9ff);
  }
  
  &.card-green .stat-icon {
    background: linear-gradient(135deg, #52c41a, #73d13d);
  }
  
  &.card-orange .stat-icon {
    background: linear-gradient(135deg, #faad14, #ffc53d);
  }
}

.filter-section {
  background: white;
  border-radius: $radius-md;
  padding: 20px;
  margin-bottom: 20px;
  box-shadow: $shadow-sm;
}

.table-container {
  background: white;
  border-radius: $radius-md;
  padding: 20px;
  box-shadow: $shadow-sm;
}

.pagination-wrapper {
  margin-top: 20px;
  display: flex;
  justify-content: center;
}
</style>
