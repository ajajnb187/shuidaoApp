import request from '@/utils/request'

/**
 * 获取帖子列表（管理员）
 */
export function getPosts(params) {
  return request({
    url: '/admin/community/posts',
    method: 'get',
    params
  })
}

/**
 * 获取帖子列表（用户）
 */
export function getPostList(params) {
  return request({
    url: '/community/posts',
    method: 'get',
    params
  })
}

/**
 * 获取帖子详情
 */
export function getPostDetail(postId) {
  return request({
    url: `/community/posts/${postId}`,
    method: 'get'
  })
}

/**
 * 删除帖子
 */
export function deletePost(postId) {
  return request({
    url: `/community/posts/${postId}`,
    method: 'delete'
  })
}

/**
 * 获取热门帖子
 */
export function getHotPosts(params) {
  return request({
    url: '/community/posts/hot',
    method: 'get',
    params
  })
}

/**
 * 获取话题列表
 */
export function getTopics() {
  return request({
    url: '/community/topics',
    method: 'get'
  })
}

/**
 * 获取热门话题
 */
export function getHotTopics(params) {
  return request({
    url: '/community/topics/hot',
    method: 'get',
    params
  })
}

/**
 * 获取帖子的评论列表（用户）
 */
export function getPostComments(postId, params) {
  return request({
    url: `/community/posts/${postId}/comments`,
    method: 'get',
    params
  })
}

/**
 * 删除评论
 */
export function deleteComment(commentId) {
  return request({
    url: `/community/comments/${commentId}`,
    method: 'delete'
  })
}

// ============ 管理员功能 ============

/**
 * 设置精华帖
 */
export function setPostFeatured(postId, featured) {
  return request({
    url: `/community/admin/posts/${postId}/featured`,
    method: 'put',
    params: { featured }
  })
}

/**
 * 设置帖子可见性
 */
export function setPostVisible(postId, visible) {
  return request({
    url: `/community/admin/posts/${postId}/visible`,
    method: 'put',
    params: { visible }
  })
}

/**
 * 获取社区统计数据
 */
export function getCommunityStats() {
  return request({
    url: '/admin/community/stats',
    method: 'get'
  })
}

