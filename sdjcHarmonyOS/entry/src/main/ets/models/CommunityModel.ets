// 社区讨论相关模型

// 帖子类型
export enum PostType {
  EXPERIENCE = 'experience',    // 经验分享
  QUESTION = 'question',        // 问题求助
  DISCUSSION = 'discussion',    // 讨论
  NEWS = 'news'                // 资讯
}

// 帖子
export interface Post {
  id: string;
  authorId: string;
  authorName: string;
  authorAvatar?: string;
  type: PostType;
  title: string;
  content: string;
  images?: string[];
  tags?: string[];
  likes: number;
  comments: number;
  views: number;
  isLiked: boolean;
  isBookmarked: boolean;
  isPrivate?: boolean;       // 是否私密（仅自己可见），AI检测到敏感内容时自动设置
  createTime: string;
  updateTime?: string;
  location?: string;
  detectionResult?: string;  // 检测结果原始文本（病害名称和置信度信息）
}

// 评论
export interface Comment {
  id: string;
  postId: string;
  authorId: string;
  authorName: string;
  authorAvatar?: string;
  content: string;
  parentId?: string; // 父评论ID，用于回复
  likes: number;
  isLiked: boolean;
  createTime: string;
  replies?: Comment[];
}

// 话题标签
export interface Topic {
  id: string;
  name: string;
  description: string;
  postCount: number;
  followerCount: number;
  isFollowing: boolean;
}

// 用户互动统计
export interface UserInteractionStats {
  postsCount: number;
  likesReceived: number;
  commentsReceived: number;
  followersCount: number;
  followingCount: number;
}

// 创建帖子请求
export interface PostCreateRequest {
  type: PostType;
  title: string;
  content: string;
  images?: string[];
  tags?: string[];
  location?: string;
  detectionResult?: string;  // 检测结果原始文本（病害名称和置信度信息）
}

// 分享检测结果到社区的数据结构
export interface ShareDetectionData {
  imageUrl: string;           // 检测图片URL
  detectionResult: string;    // 检测结果文本
  diseases: string[];         // 病害名称列表
  timestamp: number;          // 分享时间戳
}

// AI生成帖子内容选项
export interface ContentOption {
  style: string;              // 风格名称
  styleDescription: string;   // 风格描述
  content: string;            // 内容
}

// AI生成帖子响应
export interface PostGenerateResponse {
  recommendedType: PostType;  // 推荐的帖子类型
  title: string;              // 生成的标题
  contentOptions: ContentOption[];  // 多种风格的内容选项
}

// 更新帖子请求  
export interface PostUpdateRequest {
  id: string;
  type: PostType;
  title: string;
  content: string;
  images?: string[];
  tags?: string[];
  location?: string;
}

// 帖子分页结果
export interface PostPageResult {
  posts: Post[];
  currentPage: number;
  pageSize: number;
  total: number;
  totalPages: number;
  hasNext: boolean;
  hasPrevious: boolean;
}





















