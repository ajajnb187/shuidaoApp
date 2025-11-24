<template>
  <div class="posts-management">
    <!-- 页面标题 -->
    <div class="page-header">
      <div class="header-left">
        <h2 class="page-title">📝 帖子管理</h2>
        <p class="page-desc">管理社区帖子，设置推荐和可见性</p>
      </div>
      <div class="header-right">
        <el-button type="primary" :icon="Refresh" @click="loadPosts">刷新</el-button>
      </div>
    </div>

    <!-- 筛选区域 -->
    <div class="filter-section">
      <el-radio-group v-model="filter" size="large" @change="loadPosts">
        <el-radio-button value="all">全部帖子</el-radio-button>
        <el-radio-button value="featured">推荐帖子</el-radio-button>
        <el-radio-button value="hot">热门帖子</el-radio-button>
      </el-radio-group>
      
      <el-input
        v-model="keyword"
        placeholder="搜索帖子标题..."
        :prefix-icon="Search"
        clearable
        @keyup.enter="loadPosts"
        style="width: 300px; margin-left: 20px;"
      />
      
      <el-button type="primary" :icon="Search" @click="loadPosts">搜索</el-button>
    </div>

    <!-- 帖子列表 -->
    <div class="posts-grid">
      <div
        v-for="post in postList"
        :key="post.id"
        class="post-card"
      >
        <!-- 卡片头部 -->
        <div class="card-header">
          <div class="author-info">
            <el-avatar :size="40" style="background: linear-gradient(135deg, #52c41a, #73d13d)">
              {{ post.authorName?.charAt(0).toUpperCase() }}
            </el-avatar>
            <div class="author-details">
              <div class="author-name">{{ post.authorName }}</div>
              <div class="post-time">{{ formatDateTime(post.createTime) }}</div>
            </div>
          </div>
          
          <el-tag v-if="post.isFeatured" type="danger" effect="dark">
            <el-icon><Star /></el-icon> 推荐
          </el-tag>
        </div>

        <!-- 帖子内容 -->
        <div class="card-content">
          <h3 class="post-title">{{ post.title }}</h3>
          <p class="post-excerpt">{{ post.content }}</p>
          
          <div class="post-topics" v-if="post.topics && post.topics.length">
            <el-tag
              v-for="topic in post.topics"
              :key="topic"
              size="small"
              type="info"
              effect="plain"
            >
              #{{ topic }}
            </el-tag>
          </div>
        </div>

        <!-- 统计信息 -->
        <div class="card-stats">
          <div class="stat-item">
            <el-icon><View /></el-icon>
            <span>{{ post.viewCount || 0 }}</span>
          </div>
          <div class="stat-item">
            <el-icon><ChatDotRound /></el-icon>
            <span>{{ post.commentCount || 0 }}</span>
          </div>
          <div class="stat-item">
            <el-icon><Star /></el-icon>
            <span>{{ post.likeCount || 0 }}</span>
          </div>
        </div>

        <!-- 操作按钮 -->
        <div class="card-actions">
          <el-button
            :type="post.isFeatured ? 'warning' : 'primary'"
            size="small"
            @click="toggleFeatured(post)"
          >
            {{ post.isFeatured ? '取消推荐' : '设为推荐' }}
          </el-button>
          
          <el-button
            :type="post.visible ? 'warning' : 'success'"
            size="small"
            @click="toggleVisible(post)"
          >
            {{ post.visible ? '隐藏' : '显示' }}
          </el-button>
          
          <el-button
            type="danger"
            size="small"
            @click="handleDelete(post)"
          >
            删除
          </el-button>
        </div>
      </div>
    </div>

    <!-- 空状态 -->
    <el-empty v-if="!loading && postList.length === 0" description="暂无帖子数据" />

    <!-- 分页 -->
    <div class="pagination-wrapper" v-if="total > 0">
      <el-pagination
        :current-page="currentPage"
        :page-size="pageSize"
        :total="total"
        :page-sizes="[12, 24, 48]"
        layout="total, sizes, prev, pager, next"
        @size-change="handleSizeChange"
        @current-change="handlePageChange"
      />
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { getPosts, deletePost, setPostFeatured, setPostVisible } from '@/api/community'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Refresh, Search, Star, View, ChatDotRound } from '@element-plus/icons-vue'
import dayjs from 'dayjs'

const loading = ref(false)
const postList = ref([])
const filter = ref('all')
const keyword = ref('')
const currentPage = ref(1)
const pageSize = ref(12)
const total = ref(0)

// 格式化时间
const formatDateTime = (dateTime) => {
  return dayjs(dateTime).format('YYYY-MM-DD HH:mm')
}

// 加载帖子列表
const loadPosts = async () => {
  loading.value = true
  try {
    const params = {
      page: currentPage.value,
      size: pageSize.value
    }
    
    if (keyword.value) params.keyword = keyword.value
    if (filter.value === 'featured') params.featured = true
    if (filter.value === 'hot') params.hot = true
    
    const res = await getPosts(params)
    const data = res.data || res || {}
    
    // 后端返回CommunityPostInfo，需要映射字段
    const posts = (data.records || []).map(post => ({
      id: post.id,
      title: post.title,
      content: post.content,
      authorName: post.authorName,
      createTime: post.createTime,
      viewCount: post.views,
      likeCount: post.likes,
      commentCount: post.comments,
      topics: post.tags || [],
      isFeatured: post.isFeatured,
      visible: post.visible
    }))
    
    postList.value = posts
    total.value = data.total || 0
  } catch (error) {
    ElMessage.error('加载帖子失败')
    console.error(error)
  } finally {
    loading.value = false
  }
}

// 分页大小变化
const handleSizeChange = (size) => {
  pageSize.value = size
  currentPage.value = 1
  loadPosts()
}

// 页码变化
const handlePageChange = (page) => {
  currentPage.value = page
  loadPosts()
}

// 切换推荐状态
const toggleFeatured = async (post) => {
  try {
    await setPostFeatured(post.id, !post.isFeatured)
    ElMessage.success(post.isFeatured ? '已取消推荐' : '已设为推荐')
    loadPosts()
  } catch (error) {
    ElMessage.error('操作失败')
  }
}

// 切换可见性
const toggleVisible = async (post) => {
  try {
    await setPostVisible(post.id, !post.visible)
    ElMessage.success(post.visible ? '已隐藏' : '已显示')
    loadPosts()
  } catch (error) {
    ElMessage.error('操作失败')
  }
}

// 删除帖子
const handleDelete = (post) => {
  ElMessageBox.confirm(
    `确定要删除帖子 "${post.title}" 吗？`,
    '确认删除',
    {
      confirmButtonText: '确定',
      cancelButtonText: '取消',
      type: 'error'
    }
  ).then(async () => {
    try {
      await deletePost(post.id)
      ElMessage.success('删除成功')
      loadPosts()
    } catch (error) {
      ElMessage.error('删除失败')
    }
  }).catch(() => {})
}

onMounted(() => {
  loadPosts()
})
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.posts-management {
  padding: 10px;
}

.page-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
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

.filter-section {
  background: white;
  border-radius: $radius-md;
  padding: 20px;
  margin-bottom: 20px;
  box-shadow: $shadow-sm;
  display: flex;
  align-items: center;
}

.posts-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(350px, 1fr));
  gap: 20px;
  margin-bottom: 20px;
}

.post-card {
  background: white;
  border-radius: $radius-lg;
  padding: 20px;
  box-shadow: $shadow-sm;
  transition: $transition-base;
  display: flex;
  flex-direction: column;
  gap: 16px;
  
  &:hover {
    transform: translateY(-4px);
    box-shadow: $shadow-hover;
  }
}

.card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.author-info {
  display: flex;
  align-items: center;
  gap: 12px;
}

.author-details {
  .author-name {
    font-size: 14px;
    font-weight: 600;
    color: $text-primary;
  }
  
  .post-time {
    font-size: 12px;
    color: $text-tertiary;
  }
}

.card-content {
  .post-title {
    font-size: 16px;
    font-weight: 600;
    color: $text-primary;
    margin-bottom: 8px;
    line-height: 1.4;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }
  
  .post-excerpt {
    font-size: 14px;
    color: $text-secondary;
    line-height: 1.6;
    display: -webkit-box;
    -webkit-line-clamp: 3;
    -webkit-box-orient: vertical;
    overflow: hidden;
    margin-bottom: 12px;
  }
  
  .post-topics {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
  }
}

.card-stats {
  display: flex;
  gap: 20px;
  padding-top: 12px;
  border-top: 1px solid $border-light;
}

.stat-item {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 14px;
  color: $text-tertiary;
  
  .el-icon {
    font-size: 16px;
  }
}

.card-actions {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
}

.pagination-wrapper {
  display: flex;
  justify-content: center;
  margin-top: 20px;
}
</style>
