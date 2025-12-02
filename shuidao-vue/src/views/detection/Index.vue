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
          <el-button
            type="danger"
            :icon="Delete"
            @click="handleBatchDelete"
            :disabled="selectedRecords.length === 0"
            :loading="deleting"
            style="margin-left: 10px"
          >
            批量删除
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
            <img
              v-if="row.imageUrl"
              :src="row.imageUrl"
              @click="previewImage(row.imageUrl)"
              style="width: 60px; height: 60px; border-radius: 8px; cursor: pointer; object-fit: cover;"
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

    <!-- 图片预览对话框 -->
    <el-dialog
      v-model="imagePreviewVisible"
      :show-close="false"
      :close-on-click-modal="true"
      width="90%"
      center
      class="image-preview-dialog"
    >
      <div class="preview-container" @wheel.prevent="handleWheel">
        <div 
          class="preview-image-wrapper"
          :style="{
            transform: `scale(${imageScale})`,
            transition: 'transform 0.3s ease'
          }"
        >
          <img :src="currentPreviewImage" class="preview-image" />
        </div>
        <el-button
          class="close-btn"
          circle
          size="large"
          @click="imagePreviewVisible = false"
        >
          <el-icon :size="24"><Close /></el-icon>
        </el-button>
        <div class="scale-controls">
          <el-button circle @click="zoomOut">
            <el-icon><ZoomOut /></el-icon>
          </el-button>
          <span class="scale-text">{{ Math.round(imageScale * 100) }}%</span>
          <el-button circle @click="zoomIn">
            <el-icon><ZoomIn /></el-icon>
          </el-button>
          <el-button circle @click="resetScale">
            <el-icon><RefreshRight /></el-icon>
          </el-button>
        </div>
      </div>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { getAllDetectionRecords, getGlobalDetectionStats, getDiseaseNames, exportDataset, batchDeleteRecords } from '@/api/detection'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Refresh, Document, Calendar, TrendCharts, Download, Delete, Close, ZoomIn, ZoomOut, RefreshRight } from '@element-plus/icons-vue'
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
const deleting = ref(false)
const imagePreviewVisible = ref(false)
const currentPreviewImage = ref('')
const imageScale = ref(1)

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

const previewImage = (url) => {
  currentPreviewImage.value = url
  imageScale.value = 1
  imagePreviewVisible.value = true
}

const handleWheel = (event) => {
  if (event.deltaY < 0) {
    zoomIn()
  } else {
    zoomOut()
  }
}

const zoomIn = () => {
  if (imageScale.value < 3) {
    imageScale.value += 0.2
  }
}

const zoomOut = () => {
  if (imageScale.value > 0.5) {
    imageScale.value -= 0.2
  }
}

const resetScale = () => {
  imageScale.value = 1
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

const handleBatchDelete = async () => {
  if (selectedRecords.value.length === 0) {
    ElMessage.warning('请先选择要删除的记录')
    return
  }

  try {
    await ElMessageBox.confirm(
      `确定要删除选中的 ${selectedRecords.value.length} 条记录吗？此操作不可恢复！`,
      '警告',
      {
        confirmButtonText: '确定删除',
        cancelButtonText: '取消',
        type: 'warning',
        confirmButtonClass: 'el-button--danger'
      }
    )

    deleting.value = true
    const recordIds = selectedRecords.value.map(r => r.id)

    await batchDeleteRecords(recordIds)

    ElMessage.success(`成功删除 ${selectedRecords.value.length} 条记录`)
    
    // 清空选择
    selectedRecords.value = []
    
    // 重新加载数据
    await loadRecords()
    await loadStats()
    
  } catch (error) {
    if (error !== 'cancel') {
      console.error('删除失败:', error)
      ElMessage.error('删除失败，请重试')
    }
  } finally {
    deleting.value = false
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

// 图片预览对话框样式
:deep(.image-preview-dialog) {
  .el-dialog__header {
    display: none;
  }
  
  .el-dialog__body {
    padding: 0;
    background: rgba(0, 0, 0, 0.9);
    height: 80vh;
    display: flex;
    align-items: center;
    justify-content: center;
  }
}

.preview-container {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
  overflow: hidden;
  
  .preview-image-wrapper {
    display: flex;
    align-items: center;
    justify-content: center;
    transform-origin: center;
    
    .preview-image {
      max-width: 90%;
      max-height: 90%;
      object-fit: contain;
      user-select: none;
    }
  }
  
  .close-btn {
    position: absolute;
    top: 20px;
    right: 20px;
    z-index: 9999;
    background: rgba(255, 255, 255, 0.9);
    border: none;
    width: 50px;
    height: 50px;
    
    &:hover {
      background: white;
      transform: scale(1.1);
    }
  }
  
  .scale-controls {
    position: absolute;
    bottom: 30px;
    left: 50%;
    transform: translateX(-50%);
    background: rgba(255, 255, 255, 0.95);
    border-radius: 30px;
    padding: 10px 20px;
    display: flex;
    align-items: center;
    gap: 12px;
    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.3);
    z-index: 9999;
    
    .el-button {
      border: none;
      background: transparent;
      
      &:hover {
        background: rgba(0, 0, 0, 0.05);
      }
    }
    
    .scale-text {
      font-size: 14px;
      font-weight: 600;
      color: #333;
      min-width: 50px;
      text-align: center;
    }
  }
}
</style>
