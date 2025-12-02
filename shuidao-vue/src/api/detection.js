import request from '@/utils/request'

/**
 * 获取检测历史列表
 */
export function getDetectionHistory(params) {
  return request({
    url: '/detection/history',
    method: 'get',
    params
  })
}

/**
 * 获取检测统计
 */
export function getDetectionStats() {
  return request({
    url: '/detection/stats',
    method: 'get'
  })
}

/**
 * 获取检测记录详情
 */
export function getDetectionRecord(recordId) {
  return request({
    url: `/detection/${recordId}`,
    method: 'get'
  })
}

/**
 * 删除检测记录（用户端软删除）
 */
export function deleteDetectionRecord(recordId) {
  return request({
    url: `/detection-records/${recordId}`,
    method: 'delete'
  })
}

/**
 * 批量删除检测记录（用户端软删除）
 */
export function batchDeleteDetectionRecords(recordIds) {
  return request({
    url: '/detection-records/batch',
    method: 'delete',
    data: recordIds
  })
}

/**
 * 清空检测历史（用户端软删除）
 */
export function clearDetectionHistory() {
  return request({
    url: '/detection-records/clear',
    method: 'delete'
  })
}

// ============ 管理员功能 ============

/**
 * 获取所有用户的检测记录(管理员)
 */
export function getAllDetectionRecords(params) {
  return request({
    url: '/admin/detection/records',
    method: 'get',
    params
  })
}

/**
 * 获取全局检测统计(管理员)
 */
export function getGlobalDetectionStats() {
  return request({
    url: '/admin/detection/stats',
    method: 'get'
  })
}

/**
 * 获取所有病虫害名称列表
 */
export function getDiseaseNames() {
  return request({
    url: '/detection/disease-names',
    method: 'get'
  })
}

/**
 * 导出检测图片数据集
 * @param {Object} data - { diseaseName, recordIds }
 */
export function exportDataset(data) {
  return request({
    url: '/detection/export-dataset',
    method: 'post',
    params: data.diseaseName ? { diseaseName: data.diseaseName } : {},
    data: data.recordIds || [],
    responseType: 'blob'
  })
}

/**
 * 管理员批量物理删除检测记录（不可恢复）
 */
export function batchDeleteRecords(recordIds) {
  return request({
    url: '/admin/detection/records/batch',
    method: 'delete',
    data: recordIds
  })
}

/**
 * 管理员恢复已删除的记录
 */
export function restoreRecords(recordIds) {
  return request({
    url: '/admin/detection/records/restore',
    method: 'post',
    data: recordIds
  })
}


















