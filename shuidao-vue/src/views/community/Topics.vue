<template>
  <div class="topics-management">
    <div class="page-header">
      <div class="header-left">
        <h2 class="page-title">🏷️ 话题管理</h2>
        <p class="page-desc">管理社区话题标签</p>
      </div>
      <el-button type="primary" :icon="Refresh" @click="loadTopics">刷新</el-button>
    </div>

    <div class="topics-grid">
      <div v-for="topic in topicList" :key="topic.id" class="topic-card">
        <div class="topic-header">
          <div class="topic-icon">#</div>
          <h3 class="topic-name">{{ topic.name }}</h3>
        </div>
        
        <div class="topic-stats">
          <div class="stat-item">
            <span class="stat-label">帖子数：</span>
            <span class="stat-value">{{ topic.postCount }}</span>
          </div>
          <div class="stat-item">
            <span class="stat-label">关注数：</span>
            <span class="stat-value">{{ topic.followCount }}</span>
          </div>
        </div>
        
        <div class="topic-desc" v-if="topic.description">
          {{ topic.description }}
        </div>
        
        <div class="topic-time">
          创建于 {{ formatDateTime(topic.createTime) }}
        </div>
      </div>
    </div>

    <el-empty v-if="!loading && topicList.length === 0" description="暂无话题数据" />
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { getTopics } from '@/api/community'
import { ElMessage } from 'element-plus'
import { Refresh } from '@element-plus/icons-vue'
import dayjs from 'dayjs'

const loading = ref(false)
const topicList = ref([])

const formatDateTime = (dateTime) => {
  return dayjs(dateTime).format('YYYY-MM-DD')
}

const loadTopics = async () => {
  loading.value = true
  try {
    const res = await getTopics()
    const data = res.data || res
    topicList.value = Array.isArray(data) ? data : []
  } catch (error) {
    ElMessage.error('加载失败')
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  loadTopics()
})
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.topics-management {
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

.topics-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
  gap: 20px;
}

.topic-card {
  background: white;
  border-radius: $radius-lg;
  padding: 24px;
  box-shadow: $shadow-sm;
  transition: $transition-base;
  
  &:hover {
    transform: translateY(-4px);
    box-shadow: $shadow-hover;
  }
}

.topic-header {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 16px;
}

.topic-icon {
  width: 48px;
  height: 48px;
  background: $gradient-green;
  border-radius: $radius-md;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 24px;
  font-weight: 700;
  color: white;
}

.topic-name {
  font-size: 18px;
  font-weight: 600;
  color: $text-primary;
}

.topic-stats {
  display: flex;
  gap: 24px;
  margin-bottom: 12px;
  padding-bottom: 12px;
  border-bottom: 1px solid $border-light;
}

.stat-item {
  display: flex;
  gap: 4px;
  font-size: 14px;
  
  .stat-label {
    color: $text-tertiary;
  }
  
  .stat-value {
    color: $primary-color;
    font-weight: 600;
  }
}

.topic-desc {
  font-size: 14px;
  color: $text-secondary;
  line-height: 1.6;
  margin-bottom: 12px;
}

.topic-time {
  font-size: 12px;
  color: $text-tertiary;
}
</style>
