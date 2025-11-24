<template>
  <div class="documents-management">
    <div class="page-header">
      <div class="header-left">
        <h2 class="page-title">📚 RAG知识库管理</h2>
        <p class="page-desc">管理AI诊断知识库文档，上传文档到MinIO，选择性导入向量库</p>
      </div>
    </div>

    <!-- 统计卡片 -->
    <el-row :gutter="16" class="stats-row">
      <el-col :xs="24" :sm="8">
        <div class="mini-stat-card card-green">
          <div class="stat-icon"><el-icon><Document /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.totalDocuments }}</div>
            <div class="stat-label">总文档数</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="8">
        <div class="mini-stat-card card-blue">
          <div class="stat-icon"><el-icon><Connection /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.importedDocuments }}</div>
            <div class="stat-label">已导入向量库</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="8">
        <div class="mini-stat-card card-orange">
          <div class="stat-icon"><el-icon><FolderOpened /></el-icon></div>
          <div class="stat-content">
            <div class="stat-value">{{ formatFileSize(stats.totalSize) }}</div>
            <div class="stat-label">总存储大小</div>
          </div>
        </div>
      </el-col>
    </el-row>

    <!-- 搜索和操作栏 -->
    <el-card class="search-card" shadow="never">
      <el-row :gutter="16">
        <el-col :xs="24" :sm="12" :md="8">
          <el-input
            v-model="searchKeyword"
            placeholder="搜索文档名称或类别"
            clearable
            @clear="handleSearch"
            @keyup.enter="handleSearch"
          >
            <template #prefix>
              <el-icon><Search /></el-icon>
            </template>
          </el-input>
        </el-col>
        <el-col :xs="24" :sm="12" :md="6">
          <el-select v-model="filterCategory" placeholder="筛选类别" clearable @change="handleSearch">
            <el-option label="全部类别" value="" />
            <el-option label="病虫害防治" value="病虫害防治" />
            <el-option label="栽培技术" value="栽培技术" />
            <el-option label="用药安全" value="用药安全" />
            <el-option label="通用知识" value="通用知识" />
          </el-select>
        </el-col>
        <el-col :xs="24" :sm="12" :md="5">
          <el-select v-model="filterStatus" placeholder="导入状态" clearable @change="handleSearch">
            <el-option label="全部状态" value="" />
            <el-option label="已导入向量库" value="imported" />
            <el-option label="未导入向量库" value="not_imported" />
          </el-select>
        </el-col>
        <el-col :xs="12" :sm="6" :md="2">
          <el-button :icon="RefreshRight" @click="handleRefresh" title="刷新数据" style="width: 100%">
            刷新
          </el-button>
        </el-col>
        <el-col :xs="12" :sm="6" :md="3">
          <el-button type="primary" :icon="Upload" @click="uploadDialogVisible = true" style="width: 100%">
            上传
          </el-button>
        </el-col>
      </el-row>
      
      <!-- 批量操作 -->
      <el-row v-if="selectedDocs.length > 0" :gutter="16" style="margin-top: 12px">
        <el-col :span="24">
          <el-alert type="info" :closable="false">
            <template #default>
              已选择 <strong>{{ selectedDocs.length }}</strong> 个文档
              <el-button-group style="margin-left: 16px">
                <el-button size="small" :icon="Download" @click="handleBatchImport">
                  批量导入向量库
                </el-button>
                <el-button size="small" :icon="Delete" type="danger" @click="handleBatchDelete">
                  批量删除
                </el-button>
              </el-button-group>
            </template>
          </el-alert>
        </el-col>
      </el-row>
    </el-card>

    <!-- 文档表格 -->
    <el-card class="table-card" shadow="never">
      <el-table
        v-loading="loading"
        :data="filteredDocuments"
        style="width: 100%"
        @selection-change="handleSelectionChange"
        stripe
        :default-sort="{ prop: 'createTime', order: 'descending' }"
      >
        <!-- 多选列 -->
        <el-table-column type="selection" width="55" />
        
        <!-- 文档名称 -->
        <el-table-column prop="name" label="文档名称" min-width="200" show-overflow-tooltip>
          <template #default="{ row }">
            <div class="doc-name-cell">
              <el-icon class="doc-icon-inline" :size="18"><Document /></el-icon>
              <span class="doc-name-text">{{ row.name }}</span>
            </div>
          </template>
        </el-table-column>
        
        <!-- 类别 -->
        <el-table-column prop="category" label="类别" width="120">
          <template #default="{ row }">
            <el-tag size="small" type="info">{{ row.category || '未分类' }}</el-tag>
          </template>
        </el-table-column>
        
        <!-- 主题 -->
        <el-table-column prop="subject" label="主题" width="100" show-overflow-tooltip>
          <template #default="{ row }">
            <span>{{ row.subject || '-' }}</span>
          </template>
        </el-table-column>
        
        <!-- 文件大小 -->
        <el-table-column prop="size" label="大小" width="100" sortable>
          <template #default="{ row }">
            {{ formatFileSize(row.size) }}
          </template>
        </el-table-column>
        
        <!-- 向量库状态 -->
        <el-table-column prop="importedToVector" label="向量库状态" width="180" :filters="[
          { text: '已导入', value: true },
          { text: '未导入', value: false }
        ]" :filter-method="filterVector">
          <template #default="{ row }">
            <el-tag v-if="row.importedToVector" type="success" size="small">
              <el-icon><Connection /></el-icon>
              已导入 ({{ row.vectorCount }} chunks)
            </el-tag>
            <el-tag v-else type="info" size="small">
              <el-icon><CircleClose /></el-icon>
              未导入
            </el-tag>
          </template>
        </el-table-column>
        
        <!-- 上传时间 -->
        <el-table-column prop="uploadTime" label="上传时间" width="160" sortable>
          <template #default="{ row }">
            <div class="time-cell">
              <el-icon><Calendar /></el-icon>
              <span>{{ formatDateTime(row.uploadTime) }}</span>
            </div>
          </template>
        </el-table-column>
        
        <!-- 操作 -->
        <el-table-column label="操作" width="240" fixed="right">
          <template #default="{ row }">
            <el-button-group>
              <el-tooltip v-if="!row.importedToVector" content="导入到向量库" placement="top">
                <el-button
                  type="primary"
                  size="small"
                  :icon="Download"
                  @click="handleImportToVector(row)"
                >
                  导入
                </el-button>
              </el-tooltip>
              <el-tooltip v-else content="从向量库移除" placement="top">
                <el-button
                  type="warning"
                  size="small"
                  :icon="CircleClose"
                  @click="handleRemoveFromVector(row)"
                >
                  移除
                </el-button>
              </el-tooltip>
              <el-tooltip content="删除文档" placement="top">
                <el-button
                  type="danger"
                  size="small"
                  :icon="Delete"
                  @click="handleDelete(row)"
                >
                  删除
                </el-button>
              </el-tooltip>
            </el-button-group>
          </template>
        </el-table-column>
      </el-table>
      
      <!-- 分页 -->
      <el-pagination
        v-if="filteredList.length > 0"
        :current-page="currentPage"
        :page-size="pageSize"
        :page-sizes="[10, 20, 50, 100]"
        :total="filteredList.length"
        layout="total, sizes, prev, pager, next, jumper"
        style="margin-top: 20px; justify-content: flex-end"
        @size-change="handleSizeChange"
        @current-change="handleCurrentChange"
      />
    </el-card>

    <!-- 上传对话框 -->
    <el-dialog v-model="uploadDialogVisible" title="上传知识库文档" width="500px" @close="handleDialogClose">
      <el-upload
        ref="uploadRef"
        drag
        :auto-upload="false"
        :on-change="handleFileChange"
        :before-upload="beforeUpload"
        :limit="1"
        accept=".txt,.pdf,.doc,.docx"
      >
        <el-icon class="upload-icon"><Upload /></el-icon>
        <div class="upload-text">将文件拖到此处，或<em>点击上传</em></div>
        <div class="upload-tip">支持 .txt, .pdf, .doc, .docx 格式文件（最大10MB）</div>
      </el-upload>
      <template #footer>
        <el-button @click="uploadDialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleUploadSubmit" :loading="uploading" :disabled="!selectedFile">
          确定上传
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import { getDocumentStats, getDocumentList, deleteDocument, importToVector, removeFromVector, uploadDocument } from '@/api/document'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Upload, Document, Calendar, View, Delete, Download, Connection, CircleClose, Search, FolderOpened, RefreshRight } from '@element-plus/icons-vue'
import { useUserStore } from '@/stores/user'
import dayjs from 'dayjs'

const userStore = useUserStore()
const uploadDialogVisible = ref(false)
const uploadRef = ref(null)
const uploading = ref(false)
const selectedFile = ref(null)

// 搜索和筛选
const searchKeyword = ref('')
const filterCategory = ref('')
const filterStatus = ref('')

// 分页
const currentPage = ref(1)
const pageSize = ref(20)

// 多选
const selectedDocs = ref([])

const documentList = ref([])
const stats = ref({
  totalDocuments: 0,
  importedDocuments: 0,
  totalSize: 0
})
const loading = ref(false)

// 过滤后的文档列表（不包含分页）
const filteredList = computed(() => {
  let list = documentList.value
  
  // 关键词搜索
  if (searchKeyword.value) {
    const keyword = searchKeyword.value.toLowerCase()
    list = list.filter(doc => 
      doc.name.toLowerCase().includes(keyword) ||
      (doc.category && doc.category.toLowerCase().includes(keyword))
    )
  }
  
  // 类别筛选
  if (filterCategory.value) {
    list = list.filter(doc => doc.category === filterCategory.value)
  }
  
  // 状态筛选
  if (filterStatus.value === 'imported') {
    list = list.filter(doc => doc.importedToVector === true)
  } else if (filterStatus.value === 'not_imported') {
    list = list.filter(doc => doc.importedToVector === false)
  }
  
  return list
})

// 分页后的文档列表
const filteredDocuments = computed(() => {
  const start = (currentPage.value - 1) * pageSize.value
  const end = start + pageSize.value
  return filteredList.value.slice(start, end)
})

const formatDateTime = (dateTime) => {
  return dayjs(dateTime).format('YYYY-MM-DD')
}

const formatFileSize = (bytes) => {
  if (!bytes) return '0 B'
  const k = 1024
  const sizes = ['B', 'KB', 'MB', 'GB']
  const i = Math.floor(Math.log(bytes) / Math.log(k))
  return (bytes / Math.pow(k, i)).toFixed(2) + ' ' + sizes[i]
}

// 加载统计信息
const loadStats = async () => {
  try {
    const res = await getDocumentStats()
    const data = res.data || res || {}
    stats.value = {
      totalDocuments: data.totalDocuments || 0,
      importedDocuments: data.importedDocuments || 0,
      totalSize: data.totalSize || 0
    }
    console.log('统计数据加载成功:', stats.value)
  } catch (error) {
    console.error('加载统计失败:', error)
  }
}

// 加载文档列表
const loadDocuments = async () => {
  loading.value = true
  try {
    const res = await getDocumentList()
    const data = res.data || res
    documentList.value = Array.isArray(data) ? data : []
    console.log('加载到', documentList.value.length, '个文档')
  } catch (error) {
    console.error('加载文档列表失败:', error)
  } finally {
    loading.value = false
  }
}

const showUploadDialog = () => {
  uploadDialogVisible.value = true
}

// 对话框关闭处理
const handleDialogClose = () => {
  selectedFile.value = null
  if (uploadRef.value) {
    uploadRef.value.clearFiles()
  }
}

// 文件选择处理
const handleFileChange = (file) => {
  selectedFile.value = file.raw
  console.log('选择的文件:', file.name, file.size)
}

// 文件上传前验证
const beforeUpload = (file) => {
  const allowedTypes = ['text/plain', 'application/pdf', 'application/msword', 
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document']
  
  if (!allowedTypes.includes(file.type)) {
    ElMessage.error('只能上传 txt/pdf/doc/docx 格式的文件')
    selectedFile.value = null
    return false
  }
  
  if (file.size / 1024 / 1024 > 10) {
    ElMessage.error('文件大小不能超过 10MB')
    selectedFile.value = null
    return false
  }
  
  return true
}

// 提交上传
const handleUploadSubmit = async () => {
  if (!selectedFile.value) {
    ElMessage.warning('请先选择文件')
    return
  }
  
  uploading.value = true
  
  try {
    // 创建FormData
    const formData = new FormData()
    formData.append('file', selectedFile.value)
    formData.append('category', '通用知识')
    formData.append('subject', '农业')
    
    // 使用axios发送请求
    const response = await uploadDocument(formData)
    
    if (response.success) {
      ElMessage.success('上传成功')
      uploadDialogVisible.value = false
      selectedFile.value = null
      // 清空上传组件
      if (uploadRef.value) {
        uploadRef.value.clearFiles()
      }
      loadStats()
      loadDocuments()
    } else {
      ElMessage.error(response.message || '上传失败')
    }
  } catch (error) {
    console.error('上传失败:', error)
    const errorMsg = error.response?.data?.message || error.message || '上传失败，请稍后重试'
    ElMessage.error(errorMsg)
  } finally {
    uploading.value = false
  }
}

// 导入到向量库
const handleImportToVector = async (doc) => {
  // 先检查文档当前状态
  if (doc.importedToVector) {
    ElMessage.warning('该文档已导入向量库')
    // 刷新数据以同步状态
    loadDocuments()
    return
  }
  
  ElMessageBox.confirm(
    `确定要将文档 "${doc.name}" 导入到向量库吗？`, 
    '确认导入', 
    {
      confirmButtonText: '确定导入',
      cancelButtonText: '取消',
      type: 'info'
    }
  ).then(async () => {
    try {
      const res = await importToVector(doc.id)
      ElMessage.success(`导入成功，生成了 ${res.data?.vectorCount || 0} 个向量片段`)
      loadStats()
      loadDocuments()
    } catch (error) {
      // 提取后端返回的详细错误信息
      const errorMsg = error.response?.data?.message || error.message || '请稍后重试'
      ElMessage.error('导入失败：' + errorMsg)
      // 刷新数据以同步最新状态
      loadDocuments()
    }
  }).catch(() => {})
}

// 从向量库移除
const handleRemoveFromVector = async (doc) => {
  // 先检查文档当前状态
  if (!doc.importedToVector) {
    ElMessage.warning('该文档未导入向量库，无需移除')
    // 刷新数据以同步状态
    loadDocuments()
    return
  }
  
  ElMessageBox.confirm(
    `确定要将文档 "${doc.name}" 从向量库移除吗？移除后AI将无法检索此文档内容。`, 
    '确认移除', 
    {
      confirmButtonText: '确定移除',
      cancelButtonText: '取消',
      type: 'warning'
    }
  ).then(async () => {
    try {
      await removeFromVector(doc.id)
      ElMessage.success('已从向量库移除')
      loadStats()
      loadDocuments()
    } catch (error) {
      // 提取后端返回的详细错误信息
      const errorMsg = error.response?.data?.message || error.message || '请稍后重试'
      ElMessage.error('移除失败：' + errorMsg)
      // 刷新数据以同步最新状态
      loadDocuments()
    }
  }).catch(() => {})
}

const handleDelete = async (doc) => {
  const tipText = doc.importedToVector 
    ? `文档 "${doc.name}" 已导入向量库，删除后将同时从MinIO和向量库中移除。此操作不可恢复！`
    : `确定要删除文档 "${doc.name}" 吗？此操作不可恢复！`
    
  ElMessageBox.confirm(
    tipText, 
    '确认删除', 
    {
      confirmButtonText: '确定删除',
      cancelButtonText: '取消',
      type: 'error'
    }
  ).then(async () => {
    try {
      await deleteDocument(doc.id)
      ElMessage.success('删除成功')
      loadStats()
      loadDocuments()
    } catch (error) {
      ElMessage.error('删除失败：' + (error.message || '请稍后重试'))
    }
  }).catch(() => {})
}

// 搜索处理
const handleSearch = () => {
  currentPage.value = 1 // 重置到第一页
}

// 刷新数据
const handleRefresh = async () => {
  loading.value = true
  try {
    await Promise.all([loadStats(), loadDocuments()])
    ElMessage.success('数据已刷新')
  } catch (error) {
    console.error('刷新失败:', error)
    ElMessage.error('刷新失败')
  } finally {
    loading.value = false
  }
}

// 多选处理
const handleSelectionChange = (selection) => {
  selectedDocs.value = selection
}

// 向量库状态筛选
const filterVector = (value, row) => {
  return row.importedToVector === value
}

// 批量导入向量库
const handleBatchImport = async () => {
  const notImported = selectedDocs.value.filter(doc => !doc.importedToVector)
  
  if (notImported.length === 0) {
    ElMessage.warning('所选文档都已导入向量库')
    return
  }
  
  ElMessageBox.confirm(
    `确定要批量导入 ${notImported.length} 个文档到向量库吗？`,
    '批量导入',
    {
      confirmButtonText: '确定导入',
      cancelButtonText: '取消',
      type: 'info'
    }
  ).then(async () => {
    let successCount = 0
    let failCount = 0
    
    for (const doc of notImported) {
      try {
        await importToVector(doc.id)
        successCount++
      } catch (error) {
        failCount++
      }
    }
    
    if (failCount === 0) {
      ElMessage.success(`成功导入 ${successCount} 个文档`)
    } else {
      ElMessage.warning(`成功 ${successCount} 个，失败 ${failCount} 个`)
    }
    
    loadStats()
    loadDocuments()
  }).catch(() => {})
}

// 批量删除
const handleBatchDelete = async () => {
  ElMessageBox.confirm(
    `确定要删除选中的 ${selectedDocs.value.length} 个文档吗？此操作不可恢复！`,
    '批量删除',
    {
      confirmButtonText: '确定删除',
      cancelButtonText: '取消',
      type: 'error'
    }
  ).then(async () => {
    let successCount = 0
    let failCount = 0
    
    for (const doc of selectedDocs.value) {
      try {
        await deleteDocument(doc.id)
        successCount++
      } catch (error) {
        failCount++
      }
    }
    
    if (failCount === 0) {
      ElMessage.success(`成功删除 ${successCount} 个文档`)
    } else {
      ElMessage.warning(`成功 ${successCount} 个，失败 ${failCount} 个`)
    }
    
    selectedDocs.value = []
    loadStats()
    loadDocuments()
  }).catch(() => {})
}

// 分页处理
const handleSizeChange = (val) => {
  pageSize.value = val
  currentPage.value = 1
}

const handleCurrentChange = (val) => {
  currentPage.value = val
}

onMounted(() => {
  loadStats()
  loadDocuments()
})
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.documents-management {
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
    .stat-value {
      font-size: 28px;
      font-weight: 700;
      color: $text-primary;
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
}

// 搜索卡片
.search-card {
  margin-bottom: 20px;
  
  :deep(.el-card__body) {
    padding: 20px;
  }
  
  .el-select, .el-input {
    width: 100%;
  }
}

// 表格卡片
.table-card {
  :deep(.el-card__body) {
    padding: 0;
  }
  
  .el-table {
    border-radius: $radius-lg;
  }
}

// 文档名称单元格
.doc-name-cell {
  display: flex;
  align-items: center;
  gap: 8px;
  
  .doc-icon-inline {
    color: $primary-color;
    flex-shrink: 0;
  }
  
  .doc-name-text {
    flex: 1;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
    font-weight: 500;
    color: $text-primary;
  }
}

// 时间单元格
.time-cell {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 13px;
  color: $text-secondary;
  
  .el-icon {
    color: $text-tertiary;
  }
}

// 表格行hover效果
:deep(.el-table) {
  .el-table__row {
    transition: all 0.3s ease;
    
    &:hover {
      background-color: rgba(64, 158, 255, 0.05) !important;
    }
  }
  
  .el-table__header th {
    background-color: #f5f7fa;
    font-weight: 600;
    color: $text-primary;
  }
  
  .el-tag {
    display: inline-flex;
    align-items: center;
    gap: 4px;
  }
}

// 分页样式
:deep(.el-pagination) {
  display: flex;
  justify-content: flex-end;
  padding: 20px;
  
  button, .el-pager li {
    min-width: 32px;
    height: 32px;
    line-height: 32px;
  }
}

.upload-icon {
  font-size: 60px;
  color: $primary-color;
  margin-bottom: 16px;
}

.upload-text {
  font-size: 14px;
  color: $text-secondary;
  margin-bottom: 8px;
  
  em {
    color: $primary-color;
    font-style: normal;
  }
}

.upload-tip {
  font-size: 12px;
  color: $text-tertiary;
}
</style>
