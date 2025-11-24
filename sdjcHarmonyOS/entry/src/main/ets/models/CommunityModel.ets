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
  createTime: string;
  updateTime?: string;
  location?: string;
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





















