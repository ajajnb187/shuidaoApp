import request from '@/utils/request'

/**
 * 获取仪表板统计数据
 */
export function getDashboardStats() {
  return request({
    url: '/admin/dashboard/stats',
    method: 'get'
  })
}

/**
 * 获取用户增长趋势
 */
export function getUserGrowthTrend(days) {
  return request({
    url: '/admin/dashboard/user-growth',
    method: 'get',
    params: { days }
  })
}

/**
 * 获取检测使用趋势
 */
export function getDetectionTrend(days) {
  return request({
    url: '/admin/dashboard/detection-trend',
    method: 'get',
    params: { days }
  })
}

/**
 * 获取社区活跃度
 */
export function getCommunityActivity(days) {
  return request({
    url: '/admin/dashboard/community-activity',
    method: 'get',
    params: { days }
  })
}

