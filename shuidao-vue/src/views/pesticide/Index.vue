<template>
  <div class="pesticide-management">
    <!-- 页面标题 -->
    <div class="page-header">
      <div class="header-left">
        <h2 class="page-title">🌿 农药管理</h2>
        <p class="page-desc">管理农药信息，包括类型、价格、用量等</p>
      </div>
      <div class="header-right">
        <el-button type="primary" :icon="Plus" @click="showAddDialog">添加农药</el-button>
        <el-button :icon="Refresh" @click="loadPesticideList">刷新</el-button>
      </div>
    </div>

    <!-- 筛选区域 -->
    <div class="filter-section">
      <el-radio-group v-model="filter.type" size="large" @change="loadPesticideList">
        <el-radio-button value="">全部类型</el-radio-button>
        <el-radio-button value="杀虫剂">杀虫剂</el-radio-button>
        <el-radio-button value="杀菌剂">杀菌剂</el-radio-button>
        <el-radio-button value="除草剂">除草剂</el-radio-button>
      </el-radio-group>
      
      <el-input
        v-model="filter.keyword"
        placeholder="搜索农药名称、成分或适用病虫害..."
        :prefix-icon="Search"
        clearable
        @keyup.enter="loadPesticideList"
        style="width: 350px; margin-left: 20px;"
      />
      
      <el-button type="primary" :icon="Search" @click="loadPesticideList">搜索</el-button>
    </div>

    <!-- 统计卡片 -->
    <div class="stats-cards">
      <div class="stat-card">
        <div class="stat-icon" style="background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);">
          <el-icon :size="24"><Box /></el-icon>
        </div>
        <div class="stat-info">
          <div class="stat-value">{{ stats.total }}</div>
          <div class="stat-label">农药总数</div>
        </div>
      </div>
      
      <div class="stat-card">
        <div class="stat-icon" style="background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);">
          <el-icon :size="24"><Sugar /></el-icon>
        </div>
        <div class="stat-info">
          <div class="stat-value">{{ stats.insecticideCount }}</div>
          <div class="stat-label">杀虫剂</div>
        </div>
      </div>
      
      <div class="stat-card">
        <div class="stat-icon" style="background: linear-gradient(135deg, #4facfe 0%, #00f2fe 100%);">
          <el-icon :size="24"><Smoking /></el-icon>
        </div>
        <div class="stat-info">
          <div class="stat-value">{{ stats.fungicideCount }}</div>
          <div class="stat-label">杀菌剂</div>
        </div>
      </div>
      
      <div class="stat-card">
        <div class="stat-icon" style="background: linear-gradient(135deg, #43e97b 0%, #38f9d7 100%);">
          <el-icon :size="24"><Grape /></el-icon>
        </div>
        <div class="stat-info">
          <div class="stat-value">{{ stats.herbicideCount }}</div>
          <div class="stat-label">除草剂</div>
        </div>
      </div>
    </div>

    <!-- 农药列表表格 -->
    <el-card class="table-card" shadow="hover">
      <el-table
        :data="pesticideList"
        v-loading="loading"
        stripe
        style="width: 100%"
        :header-cell-style="{ background: '#f5f7fa' }"
      >
        <el-table-column prop="id" label="ID" width="60" align="center" />
        
        <el-table-column prop="name" label="农药名称" width="200">
          <template #default="{ row }">
            <div style="display: flex; align-items: center; gap: 8px;">
              <el-tag :type="getTypeColor(row.type)" size="small">
                {{ row.type }}
              </el-tag>
              <span style="font-weight: 500;">{{ row.name }}</span>
            </div>
          </template>
        </el-table-column>
        
        <el-table-column prop="ingredient" label="主要成分" width="150" show-overflow-tooltip />
        
        <el-table-column prop="targetPests" label="适用病虫害" width="200" show-overflow-tooltip />
        
        <el-table-column prop="unitPrice" label="单价" width="80" align="center">
          <template #default="{ row }">
            <span style="color: #f56c6c; font-weight: 600;">¥{{ row.unitPrice }}</span>
          </template>
        </el-table-column>
        
        <el-table-column prop="specification" label="规格" width="100" align="center" show-overflow-tooltip />
        
        <el-table-column prop="dosage" label="推荐用量" width="120" align="center" show-overflow-tooltip />
        
        <el-table-column label="状态" width="120" align="center">
          <template #default="{ row }">
            <el-tag v-if="row.recommended" type="success" size="small">推荐</el-tag>
            <el-tag v-if="row.inStock" type="info" size="small" style="margin-left: 4px;">有货</el-tag>
          </template>
        </el-table-column>
        
        <el-table-column label="操作" width="220" align="center" fixed="right">
          <template #default="{ row }">
            <div style="display: flex; gap: 4px; justify-content: center;">
              <el-button type="primary" size="small" :icon="View" @click="viewDetail(row)">详情</el-button>
              <el-button type="warning" size="small" :icon="Edit" @click="showEditDialog(row)">编辑</el-button>
              <el-button type="danger" size="small" :icon="Delete" @click="handleDelete(row)">删除</el-button>
            </div>
          </template>
        </el-table-column>
      </el-table>

      <!-- 分页 -->
      <div class="pagination-wrapper">
        <el-pagination
          :current-page="pagination.current"
          :page-size="pagination.size"
          :page-sizes="[10, 20, 50, 100]"
          :total="pagination.total"
          layout="total, sizes, prev, pager, next, jumper"
          @size-change="handleSizeChange"
          @current-change="handlePageChange"
        />
      </div>
    </el-card>

    <!-- 添加/编辑对话框 -->
    <el-dialog
      v-model="dialogVisible"
      :title="dialogTitle"
      width="800px"
      :close-on-click-modal="false"
    >
      <el-form :model="formData" :rules="rules" ref="formRef" label-width="120px">
        <el-row :gutter="20">
          <el-col :span="12">
            <el-form-item label="农药名称" prop="name">
              <el-input v-model="formData.name" placeholder="请输入农药名称" />
            </el-form-item>
          </el-col>
          
          <el-col :span="12">
            <el-form-item label="类型" prop="type">
              <el-select v-model="formData.type" placeholder="请选择类型" style="width: 100%">
                <el-option label="杀虫剂" value="杀虫剂" />
                <el-option label="杀菌剂" value="杀菌剂" />
                <el-option label="除草剂" value="除草剂" />
              </el-select>
            </el-form-item>
          </el-col>
        </el-row>
        
        <el-row :gutter="20">
          <el-col :span="12">
            <el-form-item label="主要成分" prop="ingredient">
              <el-input v-model="formData.ingredient" placeholder="请输入主要成分" />
            </el-form-item>
          </el-col>
          
          <el-col :span="12">
            <el-form-item label="规格" prop="specification">
              <el-input v-model="formData.specification" placeholder="例如：500ml/瓶" />
            </el-form-item>
          </el-col>
        </el-row>
        
        <el-row :gutter="20">
          <el-col :span="12">
            <el-form-item label="单价(元)" prop="unitPrice">
              <el-input-number v-model="formData.unitPrice" :min="0" :precision="2" style="width: 100%" />
            </el-form-item>
          </el-col>
          
          <el-col :span="12">
            <el-form-item label="推荐用量" prop="dosage">
              <el-input v-model="formData.dosage" placeholder="例如：20g/亩" />
            </el-form-item>
          </el-col>
        </el-row>
        
        <el-form-item label="适用病虫害" prop="targetPests">
          <el-input
            v-model="formData.targetPests"
            type="textarea"
            :rows="2"
            placeholder="请输入适用的病虫害，多个用逗号分隔"
          />
        </el-form-item>
        
        <el-form-item label="使用方法" prop="usageMethod">
          <el-input
            v-model="formData.usageMethod"
            type="textarea"
            :rows="2"
            placeholder="请输入使用方法"
          />
        </el-form-item>
        
        <el-row :gutter="20">
          <el-col :span="12">
            <el-form-item label="安全间隔期" prop="safetyInterval">
              <el-input-number v-model="formData.safetyInterval" :min="0" placeholder="天数" style="width: 100%" />
            </el-form-item>
          </el-col>
          
          <el-col :span="12">
            <el-form-item label="生产厂家" prop="manufacturer">
              <el-input v-model="formData.manufacturer" placeholder="请输入生产厂家" />
            </el-form-item>
          </el-col>
        </el-row>
        
        <el-form-item label="产品描述">
          <el-input
            v-model="formData.description"
            type="textarea"
            :rows="3"
            placeholder="请输入产品描述"
          />
        </el-form-item>
        
        <el-form-item label="注意事项">
          <el-input
            v-model="formData.precautions"
            type="textarea"
            :rows="3"
            placeholder="请输入注意事项"
          />
        </el-form-item>
        
        <el-row :gutter="20">
          <el-col :span="12">
            <el-form-item label="推荐农药">
              <el-switch v-model="formData.recommended" />
            </el-form-item>
          </el-col>
          
          <el-col :span="12">
            <el-form-item label="是否有货">
              <el-switch v-model="formData.inStock" />
            </el-form-item>
          </el-col>
        </el-row>
      </el-form>
      
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleSubmit" :loading="submitting">确定</el-button>
      </template>
    </el-dialog>

    <!-- 详情对话框 -->
    <el-dialog
      v-model="detailVisible"
      title="农药详情"
      width="700px"
    >
      <div v-if="currentPesticide" class="detail-content">
        <el-descriptions :column="2" border>
          <el-descriptions-item label="农药名称">
            <el-tag :type="getTypeColor(currentPesticide.type)">{{ currentPesticide.type }}</el-tag>
            <span style="margin-left: 8px; font-weight: 600;">{{ currentPesticide.name }}</span>
          </el-descriptions-item>
          
          <el-descriptions-item label="主要成分">{{ currentPesticide.ingredient }}</el-descriptions-item>
          
          <el-descriptions-item label="单价">
            <span style="color: #f56c6c; font-weight: 600;">¥{{ currentPesticide.unitPrice }}</span>
          </el-descriptions-item>
          
          <el-descriptions-item label="规格">{{ currentPesticide.specification }}</el-descriptions-item>
          
          <el-descriptions-item label="推荐用量" :span="2">{{ currentPesticide.dosage }}</el-descriptions-item>
          
          <el-descriptions-item label="适用病虫害" :span="2">{{ currentPesticide.targetPests }}</el-descriptions-item>
          
          <el-descriptions-item label="使用方法" :span="2">{{ currentPesticide.usageMethod }}</el-descriptions-item>
          
          <el-descriptions-item label="安全间隔期">{{ currentPesticide.safetyInterval }}天</el-descriptions-item>
          
          <el-descriptions-item label="生产厂家">{{ currentPesticide.manufacturer }}</el-descriptions-item>
          
          <el-descriptions-item label="状态" :span="2">
            <el-tag v-if="currentPesticide.recommended" type="success" size="small">推荐</el-tag>
            <el-tag v-if="currentPesticide.inStock" type="info" size="small" style="margin-left: 8px;">有货</el-tag>
          </el-descriptions-item>
          
          <el-descriptions-item label="产品描述" :span="2">
            {{ currentPesticide.description || '暂无' }}
          </el-descriptions-item>
          
          <el-descriptions-item label="注意事项" :span="2">
            {{ currentPesticide.precautions || '暂无' }}
          </el-descriptions-item>
        </el-descriptions>
      </div>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted, computed } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  Plus, Refresh, Search, Edit, Delete, View,
  Box, Sugar, Smoking, Grape
} from '@element-plus/icons-vue'
import {
  getPesticideList,
  getPesticideStatistics,
  addPesticide,
  updatePesticide,
  deletePesticide
} from '@/api/pesticide'

// 数据
const loading = ref(false)
const submitting = ref(false)
const pesticideList = ref([])
const dialogVisible = ref(false)
const detailVisible = ref(false)
const currentPesticide = ref(null)
const formRef = ref(null)
const isEdit = ref(false)

// 筛选条件
const filter = reactive({
  type: '',
  keyword: ''
})

// 分页
const pagination = reactive({
  current: 1,
  size: 10,
  total: 0
})

// 统计数据（从后端获取）
const stats = reactive({
  total: 0,
  insecticideCount: 0,
  fungicideCount: 0,
  herbicideCount: 0
})

// 表单数据
const formData = reactive({
  id: null,
  name: '',
  type: '',
  ingredient: '',
  targetPests: '',
  unitPrice: 0,
  specification: '',
  dosage: '',
  usageMethod: '',
  safetyInterval: 0,
  manufacturer: '',
  description: '',
  precautions: '',
  recommended: false,
  inStock: true
})

// 表单验证规则
const rules = {
  name: [{ required: true, message: '请输入农药名称', trigger: 'blur' }],
  type: [{ required: true, message: '请选择类型', trigger: 'change' }],
  ingredient: [{ required: true, message: '请输入主要成分', trigger: 'blur' }],
  targetPests: [{ required: true, message: '请输入适用病虫害', trigger: 'blur' }],
  unitPrice: [{ required: true, message: '请输入单价', trigger: 'blur' }]
}

// 对话框标题
const dialogTitle = computed(() => isEdit.value ? '编辑农药' : '添加农药')

// 加载统计数据
const loadStatistics = async () => {
  try {
    const res = await getPesticideStatistics()
    if (res.success) {
      stats.total = res.data.total
      stats.insecticideCount = res.data.insecticideCount
      stats.fungicideCount = res.data.fungicideCount
      stats.herbicideCount = res.data.herbicideCount
    }
  } catch (error) {
    console.error('加载统计数据失败:', error)
  }
}

// 加载农药列表
const loadPesticideList = async () => {
  loading.value = true
  try {
    const params = {
      current: pagination.current,
      size: pagination.size,
      keyword: filter.keyword || undefined,
      type: filter.type || undefined
    }
    
    const res = await getPesticideList(params)
    console.log('🔍 农药列表API响应:', res)
    if (res.success) {
      pesticideList.value = res.data.records
      pagination.total = res.data.total
      console.log('✅ 农药列表加载成功:', {
        records数量: res.data.records.length,
        total: res.data.total,
        当前页: res.data.current
      })
    } else {
      ElMessage.error(res.message || '加载失败')
    }
  } catch (error) {
    console.error('加载农药列表失败:', error)
    ElMessage.error('加载失败，请重试')
  } finally {
    loading.value = false
  }
}

// 分页大小变化
const handleSizeChange = (size) => {
  pagination.size = size
  pagination.current = 1
  loadPesticideList()
}

// 页码变化
const handlePageChange = (page) => {
  pagination.current = page
  loadPesticideList()
}

// 显示添加对话框
const showAddDialog = () => {
  isEdit.value = false
  resetForm()
  dialogVisible.value = true
}

// 显示编辑对话框
const showEditDialog = (row) => {
  isEdit.value = true
  Object.keys(formData).forEach(key => {
    formData[key] = row[key]
  })
  dialogVisible.value = true
}

// 查看详情
const viewDetail = (row) => {
  currentPesticide.value = row
  detailVisible.value = true
}

// 重置表单
const resetForm = () => {
  Object.assign(formData, {
    id: null,
    name: '',
    type: '',
    ingredient: '',
    targetPests: '',
    unitPrice: 0,
    specification: '',
    dosage: '',
    usageMethod: '',
    safetyInterval: 0,
    manufacturer: '',
    description: '',
    precautions: '',
    recommended: false,
    inStock: true
  })
  formRef.value?.resetFields()
}

// 提交表单
const handleSubmit = async () => {
  if (!formRef.value) return
  
  await formRef.value.validate(async (valid) => {
    if (!valid) return
    
    submitting.value = true
    try {
      // 转换布尔值为数字
      const submitData = {
        ...formData,
        recommended: formData.recommended ? 1 : 0,
        inStock: formData.inStock ? 1 : 0
      }
      
      let res
      if (isEdit.value) {
        res = await updatePesticide(formData.id, submitData)
      } else {
        res = await addPesticide(submitData)
      }
      
      if (res.success) {
        ElMessage.success(isEdit.value ? '更新成功' : '添加成功')
        dialogVisible.value = false
        loadPesticideList()
        loadStatistics() // 刷新统计数据
      } else {
        ElMessage.error(res.message || '操作失败')
      }
    } catch (error) {
      console.error('提交失败:', error)
      ElMessage.error('操作失败，请重试')
    } finally {
      submitting.value = false
    }
  })
}

// 删除农药
const handleDelete = (row) => {
  ElMessageBox.confirm(
    `确定要删除农药"${row.name}"吗？此操作不可恢复。`,
    '删除确认',
    {
      confirmButtonText: '确定',
      cancelButtonText: '取消',
      type: 'warning'
    }
  ).then(async () => {
    try {
      const res = await deletePesticide(row.id)
      if (res.success) {
        ElMessage.success('删除成功')
        loadPesticideList()
        loadStatistics() // 刷新统计数据
      } else {
        ElMessage.error(res.message || '删除失败')
      }
    } catch (error) {
      console.error('删除失败:', error)
      ElMessage.error('删除失败，请重试')
    }
  }).catch(() => {
    // 用户取消
  })
}

// 获取类型颜色
const getTypeColor = (type) => {
  const colorMap = {
    '杀虫剂': 'danger',
    '杀菌剂': 'primary',
    '除草剂': 'success'
  }
  return colorMap[type] || 'info'
}

// 初始化
onMounted(() => {
  loadPesticideList()
  loadStatistics()
})
</script>

<style scoped>
.pesticide-management {
  padding: 20px;
}

/* 页面头部 */
.page-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 24px;
  padding: 20px;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  border-radius: 12px;
  color: white;
}

.header-left {
  flex: 1;
}

.page-title {
  font-size: 24px;
  font-weight: 600;
  margin: 0 0 8px 0;
}

.page-desc {
  font-size: 14px;
  margin: 0;
  opacity: 0.9;
}

.header-right {
  display: flex;
  gap: 10px;
}

/* 筛选区域 */
.filter-section {
  display: flex;
  align-items: center;
  margin-bottom: 24px;
  padding: 20px;
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08);
}

/* 统计卡片 */
.stats-cards {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
  gap: 20px;
  margin-bottom: 24px;
}

.stat-card {
  display: flex;
  align-items: center;
  gap: 16px;
  padding: 20px;
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08);
  transition: all 0.3s ease;
}

.stat-card:hover {
  transform: translateY(-4px);
  box-shadow: 0 4px 16px rgba(0, 0, 0, 0.12);
}

.stat-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 56px;
  height: 56px;
  border-radius: 12px;
  color: white;
}

.stat-info {
  flex: 1;
}

.stat-value {
  font-size: 28px;
  font-weight: 700;
  color: #303133;
  line-height: 1;
  margin-bottom: 6px;
}

.stat-label {
  font-size: 14px;
  color: #909399;
}

/* 表格卡片 */
.table-card {
  border-radius: 12px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08);
}

.table-card :deep(.el-card__body) {
  padding: 24px;
}

/* 分页 */
.pagination-wrapper {
  display: flex;
  justify-content: center;
  margin-top: 24px;
}

/* 详情内容 */
.detail-content {
  padding: 0;
}

.detail-content :deep(.el-descriptions__label) {
  font-weight: 600;
}
</style>
