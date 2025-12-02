import request from '@/utils/request'

const API_BASE_URL = '/admin/app-version'

/**
 * APP版本管理API
 */
export default {
  /**
   * 获取版本列表（分页）
   */
  getVersionList(params) {
    return request.get(`${API_BASE_URL}/list`, { params })
  },

  /**
   * 创建版本
   */
  createVersion(data) {
    return request.post(API_BASE_URL, data)
  },

  /**
   * 更新版本
   */
  updateVersion(id, data) {
    return request.put(`${API_BASE_URL}/${id}`, data)
  },

  /**
   * 删除版本
   */
  deleteVersion(id) {
    return request.delete(`${API_BASE_URL}/${id}`)
  },

  /**
   * 启用/禁用版本
   */
  toggleStatus(id, enabled) {
    return request.put(`${API_BASE_URL}/${id}/toggle-status`, null, {
      params: { enabled }
    })
  },

  /**
   * 获取最新版本
   */
  getLatestVersion(platform = 'harmonyos') {
    return request.get(`${API_BASE_URL}/latest`, {
      params: { platform }
    })
  }
}
