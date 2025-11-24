import request from '@/utils/request'

/**
 * 用户登录
 */
export function login(data) {
  return request({
    url: '/user/login',
    method: 'post',
    data
  })
}

/**
 * 用户登出
 */
export function logout() {
  return request({
    url: '/user/logout',
    method: 'post'
  })
}

/**
 * 获取当前用户信息
 */
export function getCurrentUser() {
  return request({
    url: '/user/info',
    method: 'get'
  })
}

/**
 * 获取登录状态
 */
export function getLoginStatus() {
  return request({
    url: '/user/status',
    method: 'get'
  })
}

/**
 * 更新用户资料
 */
export function updateProfile(data) {
  return request({
    url: '/user/profile',
    method: 'put',
    data
  })
}

/**
 * 修改密码
 */
export function changePassword(data) {
  return request({
    url: '/user/password',
    method: 'put',
    data
  })
}

// ============ 管理员功能 ============

/**
 * 获取所有用户列表(管理员)
 */
export function getUserList(params) {
  return request({
    url: '/admin/users',
    method: 'get',
    params
  })
}

/**
 * 更新用户状态(管理员)
 */
export function updateUserStatus(userId, status) {
  // 确保 status 是数字类型
  const statusNum = Number(status)
  console.log('API调用 updateUserStatus:', { userId, status, statusNum, type: typeof statusNum })
  
  return request({
    url: `/admin/users/${userId}/status`,
    method: 'put',
    data: { status: statusNum }
  })
}

/**
 * 删除用户(管理员)
 */
export function deleteUser(userId) {
  return request({
    url: `/admin/users/${userId}`,
    method: 'delete'
  })
}

/**
 * 获取用户统计(管理员)
 */
export function getUserStats() {
  return request({
    url: '/admin/users/stats',
    method: 'get'
  })
}

