import { createRouter, createWebHistory } from 'vue-router'
import { useUserStore } from '@/stores/user'
import NProgress from 'nprogress'
import 'nprogress/nprogress.css'

const routes = [
  {
    path: '/login',
    name: 'Login',
    component: () => import('@/views/Login.vue'),
    meta: { title: '登录', requiresAuth: false }
  },
  {
    path: '/',
    component: () => import('@/layout/Index.vue'),
    redirect: '/dashboard',
    meta: { requiresAuth: true },
    children: [
      {
        path: 'dashboard',
        name: 'Dashboard',
        component: () => import('@/views/Dashboard.vue'),
        meta: { title: '数据统计', icon: 'DataAnalysis' }
      },
      {
        path: 'users',
        name: 'Users',
        component: () => import('@/views/user/Index.vue'),
        meta: { title: '用户管理', icon: 'User' }
      },
      {
        path: 'community',
        name: 'Community',
        redirect: '/community/posts',
        meta: { title: '社区管理', icon: 'ChatDotRound' },
        children: [
          {
            path: 'posts',
            name: 'CommunityPosts',
            component: () => import('@/views/community/Posts.vue'),
            meta: { title: '帖子管理' }
          },
              {
            path: 'topics',
            name: 'CommunityTopics',
            component: () => import('@/views/community/Topics.vue'),
            meta: { title: '话题管理' }
          }
        ]
      },
      {
        path: 'detection',
        name: 'Detection',
        component: () => import('@/views/detection/Index.vue'),
        meta: { title: '检测记录', icon: 'Document' }
      },
      {
        path: 'pesticides',
        name: 'Pesticides',
        component: () => import('@/views/pesticide/Index.vue'),
        meta: { title: '农药管理', icon: 'Management' }
      },
      {
        path: 'documents',
        name: 'Documents',
        component: () => import('@/views/documents/Index.vue'),
        meta: { title: 'RAG知识库', icon: 'FolderOpened' }
      },
      {
        path: 'settings',
        name: 'Settings',
        component: () => import('@/views/Settings.vue'),
        meta: { title: '系统设置', icon: 'Setting' }
      }
    ]
  }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

// 路由守卫
router.beforeEach((to, from, next) => {
  NProgress.start()
  
  const userStore = useUserStore()
  
  // 设置页面标题
  document.title = to.meta.title ? `${to.meta.title} - 管理员平台` : '管理员平台'
  
  // 检查是否需要登录
  if (to.meta.requiresAuth !== false) {
    if (!userStore.isLoggedIn) {
      next('/login')
      NProgress.done()
      return
    }
  }
  
  // 已登录用户访问登录页，重定向到首页
  if (to.path === '/login' && userStore.isLoggedIn) {
    next('/')
    NProgress.done()
    return
  }
  
  next()
})

router.afterEach(() => {
  NProgress.done()
})

export default router


















