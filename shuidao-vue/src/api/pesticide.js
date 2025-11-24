import request from '@/utils/request'

/**
 * 农药管理API
 */

// 分页查询农药列表
export function getPesticideList(params) {
  return request({
    url: '/pesticides',
    method: 'get',
    params
  })
}

// 获取农药统计数据
export function getPesticideStatistics() {
  return request({
    url: '/pesticides/statistics',
    method: 'get'
  })
}

// 根据ID查询农药详情
export function getPesticideById(id) {
  return request({
    url: `/pesticides/${id}`,
    method: 'get'
  })
}

// 根据病虫害名称查找推荐农药
export function findByTargetPest(pestName) {
  return request({
    url: '/pesticides/find-by-pest',
    method: 'get',
    params: { pestName }
  })
}

// 计算农药使用成本
export function calculateCost(pesticideId, fieldArea) {
  return request({
    url: '/pesticides/calculate-cost',
    method: 'post',
    params: { pesticideId, fieldArea }
  })
}

// AI智能推荐农药
export function aiRecommendPesticides(data) {
  return request({
    url: '/pesticides/ai-recommend',
    method: 'post',
    params: data,
    timeout: 60000 // AI推荐需要更长的超时时间
  })
}

// 添加农药
export function addPesticide(data) {
  return request({
    url: '/pesticides',
    method: 'post',
    data
  })
}

// 更新农药
export function updatePesticide(id, data) {
  return request({
    url: `/pesticides/${id}`,
    method: 'put',
    data
  })
}

// 删除农药
export function deletePesticide(id) {
  return request({
    url: `/pesticides/${id}`,
    method: 'delete'
  })
}
