<template>
  <div class="app-version-container">
    <!-- 页面标题和操作按钮 -->
    <div class="header">
      <h2>APP版本管理</h2>
      <el-button type="primary" @click="showCreateDialog">
        <el-icon><Plus /></el-icon>
        新建版本
      </el-button>
    </div>

    <!-- 搜索筛选 -->
    <div class="filter-section">
      <el-form :inline="true" :model="searchForm">
        <el-form-item label="平台">
          <el-select v-model="searchForm.platform" placeholder="请选择平台" clearable @change="loadVersionList">
            <el-option label="HarmonyOS" value="harmonyos" />
            <el-option label="Android" value="android" />
            <el-option label="iOS" value="ios" />
          </el-select>
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="loadVersionList">查询</el-button>
          <el-button @click="resetSearch">重置</el-button>
        </el-form-item>
      </el-form>
    </div>

    <!-- 版本列表表格 -->
    <el-table
      :data="versionList"
      border
      stripe
      v-loading="loading"
      style="width: 100%"
    >
      <el-table-column prop="id" label="ID" width="80" />
      <el-table-column prop="versionName" label="版本号" width="120" />
      <el-table-column prop="versionCode" label="版本代码" width="120" />
      <el-table-column prop="platform" label="平台" width="120">
        <template #default="{ row }">
          <el-tag v-if="row.platform === 'harmonyos'" type="success">HarmonyOS</el-tag>
          <el-tag v-else-if="row.platform === 'android'" type="warning">Android</el-tag>
          <el-tag v-else-if="row.platform === 'ios'" type="info">iOS</el-tag>
          <el-tag v-else>{{ row.platform }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="updateTitle" label="更新标题" width="200" show-overflow-tooltip />
      <el-table-column prop="fileSize" label="文件大小(MB)" width="120" />
      <el-table-column label="强制更新" width="100" align="center">
        <template #default="{ row }">
          <el-tag v-if="row.isForceUpdate" type="danger">是</el-tag>
          <el-tag v-else type="info">否</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="状态" width="100" align="center">
        <template #default="{ row }">
          <el-tag v-if="row.isEnabled" type="success">启用</el-tag>
          <el-tag v-else type="info">禁用</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="releaseTime" label="发布时间" width="180" />
      <el-table-column label="操作" width="280" fixed="right">
        <template #default="{ row }">
          <el-button size="small" @click="showDetail(row)">详情</el-button>
          <el-button size="small" type="primary" @click="showEditDialog(row)">编辑</el-button>
          <el-button
            size="small"
            :type="row.isEnabled ? 'warning' : 'success'"
            @click="toggleStatus(row)"
          >
            {{ row.isEnabled ? '禁用' : '启用' }}
          </el-button>
          <el-button size="small" type="danger" @click="deleteVersion(row)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <!-- 分页 -->
    <div class="pagination">
      <el-pagination
        v-model:current-page="pagination.page"
        v-model:page-size="pagination.size"
        :page-sizes="[10, 20, 50, 100]"
        :total="pagination.total"
        layout="total, sizes, prev, pager, next, jumper"
        @size-change="loadVersionList"
        @current-change="loadVersionList"
      />
    </div>

    <!-- 创建/编辑对话框 -->
    <el-dialog
      v-model="dialogVisible"
      :title="dialogTitle"
      width="700px"
      @close="resetForm"
    >
      <el-form
        ref="formRef"
        :model="form"
        :rules="rules"
        label-width="140px"
      >
        <el-form-item label="版本号" prop="versionName">
          <el-input v-model="form.versionName" placeholder="例如: 1.0.4" />
        </el-form-item>
        <el-form-item label="版本代码" prop="versionCode">
          <el-input-number v-model="form.versionCode" :min="1" :step="1" placeholder="例如: 1000002" style="width: 100%;" />
          <div style="color: #E6A23C; font-size: 12px; margin-top: 5px;">
            ⚠️ <strong>重要：</strong>版本代码必须大于当前最新版本！当前：v1.0.3 (1000001)，新版本建议 ≥ 1000002
          </div>
        </el-form-item>
        <el-form-item label="平台" prop="platform">
          <el-select v-model="form.platform" placeholder="请选择平台">
            <el-option label="HarmonyOS" value="harmonyos" />
            <el-option label="Android" value="android" />
            <el-option label="iOS" value="ios" />
          </el-select>
        </el-form-item>
        <el-form-item label="更新标题" prop="updateTitle">
          <el-input v-model="form.updateTitle" placeholder="例如: 发现新版本 v1.0.4" />
        </el-form-item>
        <el-form-item label="更新描述">
          <el-input
            v-model="form.updateDescription"
            type="textarea"
            :rows="3"
            placeholder="简短描述更新内容"
          />
        </el-form-item>
        <el-form-item label="AppGallery地址">
          <el-input v-model="form.appGalleryUrl" placeholder="例如: https://appgallery.huawei.com/app/..." />
        </el-form-item>
        <el-form-item label="下载地址">
          <el-input v-model="form.downloadUrl" placeholder="自建下载地址（可选）" />
        </el-form-item>
        <el-form-item label="文件大小(MB)">
          <el-input-number v-model="form.fileSize" :min="0" :precision="2" :step="0.1" />
        </el-form-item>
        <el-form-item label="更新日志">
          <el-input
            v-model="form.changeLog"
            type="textarea"
            :rows="6"
            placeholder="详细的更新内容，支持换行和emoji"
          />
        </el-form-item>
        <el-form-item label="最低支持版本">
          <el-input-number v-model="form.minSupportVersion" :min="0" :step="1" />
        </el-form-item>
        <el-form-item label="强制更新">
          <el-switch v-model="form.isForceUpdate" />
        </el-form-item>
        <el-form-item label="启用">
          <el-switch v-model="form.isEnabled" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="submitForm" :loading="submitting">确定</el-button>
      </template>
    </el-dialog>

    <!-- 详情对话框 -->
    <el-dialog v-model="detailVisible" title="版本详情" width="700px">
      <el-descriptions :column="2" border v-if="currentVersion">
        <el-descriptions-item label="ID">{{ currentVersion.id }}</el-descriptions-item>
        <el-descriptions-item label="版本号">{{ currentVersion.versionName }}</el-descriptions-item>
        <el-descriptions-item label="版本代码">{{ currentVersion.versionCode }}</el-descriptions-item>
        <el-descriptions-item label="平台">{{ currentVersion.platform }}</el-descriptions-item>
        <el-descriptions-item label="更新标题" :span="2">{{ currentVersion.updateTitle }}</el-descriptions-item>
        <el-descriptions-item label="更新描述" :span="2">{{ currentVersion.updateDescription }}</el-descriptions-item>
        <el-descriptions-item label="文件大小">{{ currentVersion.fileSize }} MB</el-descriptions-item>
        <el-descriptions-item label="强制更新">
          <el-tag v-if="currentVersion.isForceUpdate" type="danger">是</el-tag>
          <el-tag v-else type="info">否</el-tag>
        </el-descriptions-item>
        <el-descriptions-item label="状态">
          <el-tag v-if="currentVersion.isEnabled" type="success">启用</el-tag>
          <el-tag v-else type="info">禁用</el-tag>
        </el-descriptions-item>
        <el-descriptions-item label="AppGallery地址" :span="2">
          <a :href="currentVersion.appGalleryUrl" target="_blank">{{ currentVersion.appGalleryUrl }}</a>
        </el-descriptions-item>
        <el-descriptions-item label="下载地址" :span="2">
          <a :href="currentVersion.downloadUrl" target="_blank">{{ currentVersion.downloadUrl }}</a>
        </el-descriptions-item>
        <el-descriptions-item label="发布时间" :span="2">{{ currentVersion.releaseTime }}</el-descriptions-item>
        <el-descriptions-item label="创建时间">{{ currentVersion.createTime }}</el-descriptions-item>
        <el-descriptions-item label="创建人">{{ currentVersion.creator }}</el-descriptions-item>
        <el-descriptions-item label="更新日志" :span="2">
          <pre style="white-space: pre-wrap; font-family: inherit;">{{ currentVersion.changeLog }}</pre>
        </el-descriptions-item>
      </el-descriptions>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Plus } from '@element-plus/icons-vue'
import appVersionApi from '@/api/appVersion'

// 数据
const loading = ref(false)
const submitting = ref(false)
const versionList = ref([])
const dialogVisible = ref(false)
const detailVisible = ref(false)
const dialogTitle = ref('')
const currentVersion = ref(null)
const formRef = ref(null)
const editingId = ref(null)

// 搜索表单
const searchForm = reactive({
  platform: ''
})

// 分页
const pagination = reactive({
  page: 1,
  size: 10,
  total: 0
})

// 表单数据
const form = reactive({
  versionName: '',
  versionCode: null,
  platform: 'harmonyos',
  isForceUpdate: false,
  isEnabled: true,
  updateTitle: '',
  updateDescription: '',
  downloadUrl: '',
  appGalleryUrl: '',
  fileSize: null,
  changeLog: '',
  minSupportVersion: null
})

// 表单验证规则
const rules = {
  versionName: [
    { required: true, message: '请输入版本号', trigger: 'blur' }
  ],
  versionCode: [
    { required: true, message: '请输入版本代码', trigger: 'blur' }
  ],
  platform: [
    { required: true, message: '请选择平台', trigger: 'change' }
  ],
  updateTitle: [
    { required: true, message: '请输入更新标题', trigger: 'blur' }
  ]
}

// 方法
// 加载版本列表
const loadVersionList = async () => {
  loading.value = true
  try {
    const params = {
      page: pagination.page,
      size: pagination.size,
      platform: searchForm.platform || undefined
    }
    const response = await appVersionApi.getVersionList(params)
    console.log('版本列表响应:', response)
    
    if (response.success) {
      versionList.value = response.data.records || []
      pagination.total = response.data.total || 0
    } else {
      ElMessage.error(response.message || '加载失败')
    }
  } catch (error) {
    console.error('加载版本列表失败:', error)
    ElMessage.error('加载失败: ' + (error.message || ''))
  } finally {
    loading.value = false
  }
}

// 重置搜索
const resetSearch = () => {
  searchForm.platform = ''
  pagination.page = 1
  loadVersionList()
}

// 显示创建对话框
const showCreateDialog = () => {
  dialogTitle.value = '新建版本'
  editingId.value = null
  resetForm()
  dialogVisible.value = true
}

// 显示编辑对话框
const showEditDialog = (row) => {
  dialogTitle.value = '编辑版本'
  editingId.value = row.id
  Object.assign(form, row)
  dialogVisible.value = true
}

// 显示详情
const showDetail = (row) => {
  currentVersion.value = row
  detailVisible.value = true
}

// 重置表单
const resetForm = () => {
  if (formRef.value) {
    formRef.value.resetFields()
  }
  Object.assign(form, {
    versionName: '',
    versionCode: null,
    platform: 'harmonyos',
    isForceUpdate: false,
    isEnabled: true,
    updateTitle: '',
    updateDescription: '',
    downloadUrl: '',
    appGalleryUrl: '',
    fileSize: null,
    changeLog: '',
    minSupportVersion: null
  })
}

// 提交表单
const submitForm = async () => {
  if (!formRef.value) return
  
  await formRef.value.validate(async (valid) => {
    if (!valid) return
    
    submitting.value = true
    try {
      let response
      if (editingId.value) {
        response = await appVersionApi.updateVersion(editingId.value, form)
      } else {
        response = await appVersionApi.createVersion(form)
      }
      
      if (response.success) {
        ElMessage.success(editingId.value ? '更新成功' : '创建成功')
        dialogVisible.value = false
        loadVersionList()
      } else {
        ElMessage.error(response.message || '操作失败')
      }
    } catch (error) {
      console.error('提交失败:', error)
      ElMessage.error('操作失败: ' + (error.message || ''))
    } finally {
      submitting.value = false
    }
  })
}

// 切换状态
const toggleStatus = async (row) => {
  try {
    const action = row.isEnabled ? '禁用' : '启用'
    await ElMessageBox.confirm(`确定要${action}该版本吗？`, '提示', {
      type: 'warning'
    })
    
    const response = await appVersionApi.toggleStatus(row.id, !row.isEnabled)
    if (response.success) {
      ElMessage.success(`${action}成功`)
      loadVersionList()
    } else {
      ElMessage.error(response.message || '操作失败')
    }
  } catch (error) {
    if (error !== 'cancel') {
      console.error('切换状态失败:', error)
      ElMessage.error('操作失败: ' + (error.message || ''))
    }
  }
}

// 删除版本
const deleteVersion = async (row) => {
  try {
    await ElMessageBox.confirm('确定要删除该版本吗？此操作不可恢复！', '警告', {
      type: 'warning',
      confirmButtonText: '确定删除',
      cancelButtonText: '取消'
    })
    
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
      ElMessage.error('删除失败: ' + (error.message || ''))
    }
  }
}

// 生命周期
onMounted(() => {
  loadVersionList()
})
</script>

<style scoped>
.app-version-container {
  padding: 20px;
}

.header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 20px;
}

.header h2 {
  margin: 0;
  font-size: 24px;
  font-weight: 600;
}

.filter-section {
  background: #fff;
  padding: 20px;
  border-radius: 4px;
  margin-bottom: 20px;
}

.pagination {
  margin-top: 20px;
  display: flex;
  justify-content: flex-end;
}

pre {
  margin: 0;
  padding: 10px;
  background: #f5f7fa;
  border-radius: 4px;
  max-height: 300px;
  overflow-y: auto;
}
</style>
