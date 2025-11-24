# 🌾 水稻病虫害智能诊断系统 - 管理员平台

> 基于 Vue 3 + Element Plus + Vite 的现代化管理后台

## 📋 项目简介

这是一个功能完善的管理员平台，用于管理水稻病虫害智能诊断系统的所有后台功能，包括用户管理、社区管理、检测记录管理、RAG知识库管理和数据统计分析。

### ✨ 主要特性

- 🎨 **现代化UI** - 基于 Element Plus 的精美界面设计
- 📊 **数据可视化** - 使用 ECharts 展示丰富的统计图表
- 🔐 **权限管理** - 完善的登录认证和权限控制
- 📱 **响应式设计** - 适配各种屏幕尺寸
- ⚡ **高性能** - Vite 构建，开发体验极佳
- 🔄 **自动化** - 组件和API自动导入

## 🚀 快速开始

### 前置要求

- Node.js >= 20.19.0 或 >= 22.12.0
- npm 或 yarn 或 pnpm

### 安装依赖

```bash
npm install
```

### 开发模式

```bash
npm run dev
```

访问: http://localhost:5173

默认管理员账号:
- 用户名: `admin`
- 密码: `admin123`

### 生产构建

```bash
npm run build
```

构建产物在 `dist` 目录

### 预览生产构建

```bash
npm run preview
```

## 📁 项目结构

```
shuidao-vue/
├── src/
│   ├── api/                    # API接口模块
│   │   ├── user.js            # 用户相关API
│   │   ├── community.js       # 社区相关API
│   │   ├── detection.js       # 检测记录API
│   │   ├── document.js        # 文档管理API
│   │   └── dashboard.js       # 统计数据API
│   ├── assets/                # 静态资源
│   ├── components/            # 公共组件
│   ├── layout/                # 布局组件
│   │   └── Index.vue         # 主布局
│   ├── router/                # 路由配置
│   │   └── index.js
│   ├── stores/                # Pinia状态管理
│   │   ├── index.js
│   │   └── user.js           # 用户状态
│   ├── utils/                 # 工具函数
│   │   └── request.js        # Axios封装
│   ├── views/                 # 页面组件
│   │   ├── Login.vue         # 登录页
│   │   ├── Dashboard.vue     # 数据统计仪表板
│   │   ├── Settings.vue      # 系统设置
│   │   ├── user/             # 用户管理
│   │   │   └── Index.vue
│   │   ├── community/        # 社区管理
│   │   │   ├── Posts.vue    # 帖子管理
│   │   │   ├── Comments.vue # 评论管理
│   │   │   └── Topics.vue   # 话题管理
│   │   ├── detection/        # 检测记录
│   │   │   └── Index.vue
│   │   └── documents/        # 文档管理
│   │       └── Index.vue
│   ├── App.vue               # 根组件
│   └── main.js               # 入口文件
├── public/                   # 公共资源
├── index.html               # HTML模板
├── vite.config.js          # Vite配置
└── package.json            # 依赖配置
```

## 🎯 核心功能模块

### 1. 数据统计仪表板 📊

- **总览数据卡片**
  - 总用户数
  - 社区帖子数
  - 检测记录数
  - 知识文档数

- **趋势图表**
  - 用户增长趋势
  - 检测使用趋势
  - 病害类型分布
  - 社区活跃度

### 2. 用户管理 👥

- **用户列表**
  - 分页查看所有用户
  - 搜索用户（用户名/手机号）
  - 查看用户详情

- **用户操作**
  - 启用/禁用用户
  - 删除用户
  - 用户统计分析

### 3. 社区管理 💬

#### 帖子管理
- 帖子列表展示
- 帖子类型筛选（分享/求助/讨论）
- 搜索帖子
- 设置精华帖
- 控制帖子可见性
- 删除不当帖子

#### 评论管理
- 查看所有评论
- 评论详情查看
- 删除不当评论

#### 话题管理
- 话题列表
- 添加新话题
- 编辑话题信息
- 删除话题

### 4. 检测记录管理 🔬

- **记录查看**
  - 所有用户的检测记录
  - 按日期筛选
  - 分页查看

- **记录详情**
  - 检测病害类型
  - 置信度
  - AI诊断内容
  - 用户和位置信息

- **统计分析**
  - 病害类型分布
  - 检测趋势图表
  - 地区分布统计

### 5. RAG知识库管理 📚

- **文档管理**
  - 上传知识文档（支持多文件）
  - 文档分类（病害知识/防治方法/种植技术/其他）
  - 文档搜索
  - 查看文档详情
  - 删除文档
  - 批量删除

- **统计信息**
  - 总文档数
  - 向量数量
  - 今日上传
  - 总存储大小

### 6. 系统设置 ⚙️

#### 基本设置
- 系统名称
- 系统描述
- 联系方式

#### AI配置
- AI模型选择（qwen-plus/qwen-max/qwen-turbo）
- API密钥配置
- 温度参数调整
- 最大Token数设置
- 测试AI连接

#### RAG配置
- 向量数据库选择
- 嵌入模型配置
- 相似度阈值设置

#### 缓存配置
- Redis连接配置
- 缓存过期时间
- 清空缓存

#### 快捷操作
- 重启系统
- 导出数据
- 导入数据
- 清理日志

## 🔌 技术栈

### 核心框架
- **Vue 3.5.22** - 渐进式JavaScript框架
- **Vite 7.1.7** - 下一代前端构建工具
- **Vue Router 4.5.0** - 官方路由管理器
- **Pinia 2.3.0** - Vue状态管理库

### UI组件
- **Element Plus 2.9.2** - Vue 3 组件库
- **@element-plus/icons-vue** - Element Plus 图标库

### 数据可视化
- **ECharts 5.6.0** - 强大的图表库

### 工具库
- **Axios 1.7.9** - HTTP客户端
- **Day.js 1.11.13** - 日期处理库
- **NProgress 0.2.0** - 页面加载进度条

### 开发工具
- **unplugin-vue-components** - 组件自动导入
- **unplugin-auto-import** - API自动导入
- **Sass 1.83.4** - CSS预处理器

## 🔧 配置说明

### Vite配置 (vite.config.js)

```javascript
export default defineConfig({
  plugins: [
    vue(),
    AutoImport({
      resolvers: [ElementPlusResolver()],
      imports: ['vue', 'vue-router', 'pinia']
    }),
    Components({
      resolvers: [ElementPlusResolver()],
    }),
  ],
  server: {
    port: 5173,
    proxy: {
      '/api': {
        target: 'http://localhost:8880', // 后端API地址
        changeOrigin: true,
      }
    }
  }
})
```

### 路由配置

- 使用路由守卫进行登录认证
- 支持嵌套路由
- 路由懒加载优化性能

### 状态管理

使用 Pinia 管理全局状态：
- 用户信息
- 登录状态
- Token管理

## 🌐 后端API接口

### 用户相关
```
POST   /api/user/login           # 登录
POST   /api/user/logout          # 登出
GET    /api/user/info            # 获取用户信息
GET    /api/admin/users          # 管理员获取用户列表
PUT    /api/admin/users/:id/status  # 更新用户状态
DELETE /api/admin/users/:id      # 删除用户
GET    /api/admin/users/stats    # 用户统计
```

### 社区相关
```
GET    /api/community/posts                    # 获取帖子列表
GET    /api/community/posts/:id                # 获取帖子详情
DELETE /api/community/posts/:id                # 删除帖子
PUT    /api/community/admin/posts/:id/featured # 设置精华
PUT    /api/community/admin/posts/:id/visible  # 设置可见性
GET    /api/community/posts/:id/comments       # 获取评论
DELETE /api/community/comments/:id             # 删除评论
GET    /api/community/topics                   # 获取话题列表
```

### 检测记录
```
GET    /api/admin/detection/records  # 获取所有检测记录
GET    /api/admin/detection/stats    # 全局检测统计
GET    /api/admin/detection/trend    # 检测趋势
```

### 文档管理
```
POST   /api/documents/upload         # 上传文档
GET    /api/documents/search         # 搜索文档
GET    /api/documents/stats          # 文档统计
DELETE /api/documents/:id            # 删除文档
POST   /api/documents/batch-delete   # 批量删除
```

### 仪表板统计
```
GET    /api/admin/dashboard/stats              # 仪表板统计
GET    /api/admin/dashboard/user-growth        # 用户增长趋势
GET    /api/admin/dashboard/detection-trend    # 检测趋势
GET    /api/admin/dashboard/community-activity # 社区活跃度
```

## 📝 开发指南

### 添加新页面

1. 在 `src/views/` 下创建页面组件
2. 在 `src/router/index.js` 中添加路由配置
3. 在布局组件中添加菜单项（如需要）

### 添加新API

1. 在 `src/api/` 下创建或编辑API模块
2. 使用封装的 `request` 方法发起请求
3. 在组件中导入并使用

### 状态管理

```javascript
// 定义store
import { defineStore } from 'pinia'

export const useMyStore = defineStore('my', {
  state: () => ({
    data: null
  }),
  actions: {
    async fetchData() {
      // 业务逻辑
    }
  }
})

// 使用store
import { useMyStore } from '@/stores/my'
const myStore = useMyStore()
myStore.fetchData()
```

## 🎨 自定义主题

Element Plus 支持自定义主题，可以在项目中配置：

```javascript
// main.js
app.use(ElementPlus, {
  locale: zhCn,
  // 自定义主题变量
})
```

## 📦 部署

### 使用 Nginx

1. 构建项目
```bash
npm run build
```

2. 配置 Nginx
```nginx
server {
    listen 80;
    server_name your-domain.com;
    
    location / {
        root /path/to/dist;
        try_files $uri $uri/ /index.html;
    }
    
    location /api {
        proxy_pass http://localhost:8880;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

### 使用 Docker

```dockerfile
FROM nginx:alpine
COPY dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

## 🐛 常见问题

### 1. 安装依赖失败

尝试清除缓存重新安装：
```bash
rm -rf node_modules package-lock.json
npm cache clean --force
npm install
```

### 2. 跨域问题

确保 `vite.config.js` 中的代理配置正确，或在后端配置CORS。

### 3. 图表不显示

检查容器是否有固定高度，ECharts需要明确的容器尺寸。

## 📄 许可证

MIT License

## 👥 贡献

欢迎提交 Issue 和 Pull Request！

## 📧 联系方式

如有问题，请联系: admin@example.com

---

**🌾 让管理更智能、更高效！**
