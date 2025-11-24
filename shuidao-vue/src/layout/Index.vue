<template>
  <div class="rice-admin-layout">
    <!-- 侧边栏 -->
    <aside :class="['sidebar', { 'sidebar-collapsed': isCollapse }]">
      <!-- Logo区域 -->
      <div class="logo-section">
        <div class="logo-wrapper">
          <div class="logo-icon">🌾</div>
          <transition name="fade">
            <div v-show="!isCollapse" class="logo-text">
              <div class="main-title">水稻诊断</div>
              <div class="sub-title">智能管理平台</div>
            </div>
          </transition>
        </div>
      </div>

      <!-- 菜单导航 -->
      <el-scrollbar class="menu-scrollbar">
        <el-menu
          :default-active="activeMenu"
          :collapse="isCollapse"
          :unique-opened="true"
          :collapse-transition="false"
          router
          class="sidebar-menu"
        >
          <el-menu-item index="/dashboard" class="menu-item">
            <el-icon class="menu-icon"><DataAnalysis /></el-icon>
            <template #title>
              <span class="menu-title">数据统计</span>
            </template>
          </el-menu-item>
          
          <el-menu-item index="/users" class="menu-item">
            <el-icon class="menu-icon"><User /></el-icon>
            <template #title>
              <span class="menu-title">用户管理</span>
            </template>
          </el-menu-item>
          
          <el-sub-menu index="community" class="menu-submenu">
            <template #title>
              <el-icon class="menu-icon"><ChatDotRound /></el-icon>
              <span class="menu-title">社区管理</span>
            </template>
            <el-menu-item index="/community/posts" class="submenu-item">
              <span>📝 帖子管理</span>
            </el-menu-item>
                   <el-menu-item index="/community/topics" class="submenu-item">
              <span>🏷️ 话题管理</span>
            </el-menu-item>
          </el-sub-menu>
          
          <el-menu-item index="/detection" class="menu-item">
            <el-icon class="menu-icon"><Document /></el-icon>
            <template #title>
              <span class="menu-title">检测记录</span>
            </template>
          </el-menu-item>
          
          <el-menu-item index="/pesticides" class="menu-item">
            <el-icon class="menu-icon"><Management /></el-icon>
            <template #title>
              <span class="menu-title">农药管理</span>
            </template>
          </el-menu-item>
          
          <el-menu-item index="/documents" class="menu-item">
            <el-icon class="menu-icon"><FolderOpened /></el-icon>
            <template #title>
              <span class="menu-title">知识库</span>
            </template>
          </el-menu-item>
          
          <el-menu-item index="/settings" class="menu-item">
            <el-icon class="menu-icon"><Setting /></el-icon>
            <template #title>
              <span class="menu-title">系统设置</span>
            </template>
          </el-menu-item>
        </el-menu>
      </el-scrollbar>

      <!-- 折叠按钮 -->
      <div class="collapse-trigger" @click="toggleCollapse">
        <el-icon>
          <DArrowLeft v-if="!isCollapse" />
          <DArrowRight v-else />
        </el-icon>
      </div>
    </aside>

    <!-- 主内容区 -->
    <section class="main-section">
      <!-- 顶部导航栏 -->
      <header class="top-header">
        <div class="header-left">
          <div class="breadcrumb-wrapper">
            <el-icon class="location-icon"><Location /></el-icon>
            <span class="current-path">{{ currentPageTitle }}</span>
          </div>
        </div>
        
        <div class="header-right">
          <!-- 快捷操作 -->
          <div class="quick-actions">
            <el-tooltip content="全屏" placement="bottom">
              <div class="action-btn" @click="toggleFullscreen">
                <el-icon><FullScreen /></el-icon>
              </div>
            </el-tooltip>
            
            <el-tooltip content="刷新" placement="bottom">
              <div class="action-btn" @click="refreshPage">
                <el-icon><Refresh /></el-icon>
              </div>
            </el-tooltip>
          </div>

          <!-- 用户信息 -->
          <el-dropdown class="user-dropdown" @command="handleCommand">
            <div class="user-info-wrapper">
              <el-avatar :size="36" class="user-avatar">
                <el-icon><UserFilled /></el-icon>
              </el-avatar>
              <div class="user-details">
                <div class="user-name">{{ userStore.username || '管理员' }}</div>
                <div class="user-role">系统管理员</div>
              </div>
              <el-icon class="dropdown-icon"><ArrowDown /></el-icon>
            </div>
            <template #dropdown>
              <el-dropdown-menu class="user-dropdown-menu">
                <el-dropdown-item command="profile">
                  <el-icon><User /></el-icon>
                  个人中心
                </el-dropdown-item>
                <el-dropdown-item command="password">
                  <el-icon><Lock /></el-icon>
                  修改密码
                </el-dropdown-item>
                <el-dropdown-item divided command="logout">
                  <el-icon><SwitchButton /></el-icon>
                  退出登录
                </el-dropdown-item>
              </el-dropdown-menu>
            </template>
          </el-dropdown>
        </div>
      </header>

      <!-- 页面内容 -->
      <main class="page-content">
        <router-view v-slot="{ Component }">
          <transition name="page-fade" mode="out-in">
            <keep-alive>
              <component :is="Component" />
            </keep-alive>
          </transition>
        </router-view>
      </main>
    </section>

    <!-- 装饰性背景元素 -->
    <div class="bg-decoration">
      <div class="rice-pattern rice-1">🌾</div>
      <div class="rice-pattern rice-2">🌾</div>
      <div class="rice-pattern rice-3">🌾</div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useUserStore } from '@/stores/user'
import { ElMessageBox, ElMessage } from 'element-plus'
import {
  DataAnalysis,
  User,
  ChatDotRound,
  Document,
  Management,
  FolderOpened,
  Setting,
  DArrowLeft,
  DArrowRight,
  Location,
  FullScreen,
  Refresh,
  UserFilled,
  ArrowDown,
  Lock,
  SwitchButton
} from '@element-plus/icons-vue'

const route = useRoute()
const router = useRouter()
const userStore = useUserStore()

const isCollapse = ref(false)

// 当前激活菜单
const activeMenu = computed(() => route.path)

// 当前页面标题
const currentPageTitle = computed(() => {
  const titles = {
    '/dashboard': '数据统计',
    '/users': '用户管理',
    '/community/posts': '帖子管理',
    '/community/comments': '评论管理',
    '/community/topics': '话题管理',
    '/detection': '检测记录',
    '/pesticides': '农药管理',
    '/documents': '知识库管理',
    '/settings': '系统设置'
  }
  return titles[route.path] || '管理平台'
})

// 切换侧边栏折叠
const toggleCollapse = () => {
  isCollapse.value = !isCollapse.value
}

// 全屏切换
const toggleFullscreen = () => {
  if (!document.fullscreenElement) {
    document.documentElement.requestFullscreen()
    ElMessage.success('已进入全屏模式')
  } else {
    document.exitFullscreen()
    ElMessage.info('已退出全屏模式')
  }
}

// 刷新页面
const refreshPage = () => {
  window.location.reload()
}

// 用户菜单操作
const handleCommand = (command) => {
  switch (command) {
    case 'profile':
      ElMessage.info('个人中心功能开发中...')
      break
    case 'password':
      ElMessage.info('修改密码功能开发中...')
      break
    case 'logout':
      handleLogout()
      break
  }
}

// 退出登录
const handleLogout = () => {
  ElMessageBox.confirm(
    '确定要退出登录吗？',
    '退出提示',
    {
      confirmButtonText: '确定',
      cancelButtonText: '取消',
      type: 'warning'
    }
  ).then(async () => {
    // 先执行退出操作
    await userStore.logout()
    // 立即跳转到登录页
    router.replace('/login')
    // 显示成功消息
    ElMessage.success('已安全退出')
  }).catch(() => {
    // 用户取消退出
  })
}
</script>

<style scoped lang="scss">
@use '@/assets/styles/variables.scss' as *;

.rice-admin-layout {
  width: 100%;
  height: 100vh;
  display: flex;
  position: relative;
  overflow: hidden;
  background: linear-gradient(135deg, #f0f9ff 0%, #e6f7ff 50%, #fff 100%);
}

// ============ 侧边栏样式 ============
.sidebar {
  width: 260px;
  height: 100vh;
  background: linear-gradient(180deg, #1a3a1a 0%, #2d5016 100%);
  box-shadow: 2px 0 8px rgba(0, 0, 0, 0.1);
  display: flex;
  flex-direction: column;
  transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
  position: relative;
  z-index: 1000;
  
  &.sidebar-collapsed {
    width: 64px;
  }
}

.logo-section {
  padding: 20px 16px;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.logo-wrapper {
  display: flex;
  align-items: center;
  gap: 12px;
}

.logo-icon {
  font-size: 36px;
  animation: bounce 2s infinite;
  filter: drop-shadow(0 2px 4px rgba(0, 0, 0, 0.3));
}

.logo-text {
  flex: 1;
  
  .main-title {
    font-size: 18px;
    font-weight: 700;
    color: #fff;
    line-height: 1.2;
    letter-spacing: 1px;
  }
  
  .sub-title {
    font-size: 12px;
    color: rgba(255, 255, 255, 0.7);
    margin-top: 2px;
  }
}

.menu-scrollbar {
  flex: 1;
  overflow-y: auto;
  
  :deep(.el-scrollbar__view) {
    padding: 12px 0;
  }
}

.sidebar-menu {
  border: none;
  background: transparent;
  
  :deep(.el-menu-item),
  :deep(.el-sub-menu__title) {
    height: 48px;
    line-height: 48px;
    color: rgba(255, 255, 255, 0.85);
    margin: 4px 12px;
    border-radius: 8px;
    transition: all 0.3s;
    
    &:hover {
      background: rgba(82, 196, 26, 0.15);
      color: #fff;
    }
  }
  
  :deep(.el-menu-item.is-active) {
    background: linear-gradient(90deg, rgba(82, 196, 26, 0.3), rgba(82, 196, 26, 0.15));
    color: #fff;
    font-weight: 600;
    border-left: 3px solid #52c41a;
  }
  
  :deep(.el-sub-menu) {
    .el-menu {
      background: rgba(0, 0, 0, 0.2);
      
      .el-menu-item {
        padding-left: 52px !important;
      }
    }
  }
}

.menu-icon {
  font-size: 18px;
  margin-right: 8px;
}

.menu-title {
  font-size: 14px;
}

.collapse-trigger {
  height: 48px;
  display: flex;
  align-items: center;
  justify-content: center;
  color: rgba(255, 255, 255, 0.65);
  border-top: 1px solid rgba(255, 255, 255, 0.1);
  cursor: pointer;
  transition: all 0.3s;
  
  &:hover {
    background: rgba(82, 196, 26, 0.15);
    color: #fff;
  }
  
  .el-icon {
    font-size: 18px;
  }
}

// ============ 主内容区样式 ============
.main-section {
  flex: 1;
  display: flex;
  flex-direction: column;
  height: 100vh;
  overflow: hidden;
}

.top-header {
  height: 60px;
  background: rgba(255, 255, 255, 0.95);
  backdrop-filter: blur(10px);
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0 24px;
  z-index: 999;
}

.header-left {
  flex: 1;
}

.breadcrumb-wrapper {
  display: flex;
  align-items: center;
  gap: 8px;
  
  .location-icon {
    font-size: 18px;
    color: $primary-color;
  }
  
  .current-path {
    font-size: 16px;
    font-weight: 600;
    color: $text-primary;
  }
}

.header-right {
  display: flex;
  align-items: center;
  gap: 20px;
}

.quick-actions {
  display: flex;
  gap: 8px;
}

.action-btn {
  width: 36px;
  height: 36px;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 8px;
  cursor: pointer;
  transition: all 0.3s;
  color: $text-secondary;
  
  &:hover {
    background: $bg-hover;
    color: $primary-color;
  }
  
  .el-icon {
    font-size: 18px;
  }
}

.user-dropdown {
  cursor: pointer;
}

.user-info-wrapper {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 6px 12px;
  border-radius: 20px;
  transition: all 0.3s;
  
  &:hover {
    background: $bg-hover;
  }
}

.user-avatar {
  background: $gradient-green;
  color: #fff;
  font-weight: 600;
}

.user-details {
  .user-name {
    font-size: 14px;
    font-weight: 600;
    color: $text-primary;
    line-height: 1.2;
  }
  
  .user-role {
    font-size: 12px;
    color: $text-tertiary;
  }
}

.dropdown-icon {
  font-size: 14px;
  color: $text-tertiary;
  transition: transform 0.3s;
}

.user-dropdown:hover .dropdown-icon {
  transform: rotate(180deg);
}

// ============ 页面内容区 ============
.page-content {
  flex: 1;
  padding: 20px;
  overflow-y: auto;
  overflow-x: hidden;
}

// ============ 页面切换动画 ============
.page-fade-enter-active,
.page-fade-leave-active {
  transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
}

.page-fade-enter-from {
  opacity: 0;
  transform: translateY(20px);
}

.page-fade-leave-to {
  opacity: 0;
  transform: translateY(-20px);
}

// ============ 背景装饰 ============
.bg-decoration {
  position: fixed;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  pointer-events: none;
  z-index: 0;
  overflow: hidden;
}

.rice-pattern {
  position: absolute;
  font-size: 120px;
  opacity: 0.03;
  animation: float 20s infinite ease-in-out;
  
  &.rice-1 {
    top: 10%;
    right: 10%;
    animation-delay: 0s;
  }
  
  &.rice-2 {
    bottom: 20%;
    right: 30%;
    animation-delay: 5s;
  }
  
  &.rice-3 {
    top: 60%;
    right: 5%;
    animation-delay: 10s;
  }
}

@keyframes float {
  0%, 100% {
    transform: translateY(0) rotate(0deg);
  }
  50% {
    transform: translateY(-30px) rotate(10deg);
  }
}

@keyframes bounce {
  0%, 100% {
    transform: translateY(0);
  }
  50% {
    transform: translateY(-5px);
  }
}

// ============ 淡入淡出动画 ============
.fade-enter-active,
.fade-leave-active {
  transition: opacity 0.3s;
}

.fade-enter-from,
.fade-leave-to {
  opacity: 0;
}
</style>
