import request from '@/utils/request'

/**
 * 上传文档
 */
export function uploadDocument(formData) {
  return request({
    url: '/documents/upload',
    method: 'post',
    data: formData,
    headers: {
      'Content-Type': 'multipart/form-data'
    }
  })
}

/**
 * 将文档导入到向量库
 */
export function importToVector(documentId) {
  return request({
    url: `/documents/${documentId}/import-to-vector`,
    method: 'post'
  })
}

/**
 * 从向量库移除文档
 */
export function removeFromVector(documentId) {
  return request({
    url: `/documents/${documentId}/remove-from-vector`,
    method: 'post'
  })
}

/**
 * 搜索向量库内容
 */
export function searchDocuments(params) {
  return request({
    url: '/documents/search',
    method: 'get',
    params
  })
}

/**
 * 获取文档统计
 */
export function getDocumentStats() {
  return request({
    url: '/documents/stats',
    method: 'get'
  })
}

/**
 * 获取文档列表
 */
export function getDocumentList() {
  return request({
    url: '/documents/list',
    method: 'get'
  })
}

/**
 * 删除文档（同时删除MinIO文件和向量库数据）
 */
export function deleteDocument(documentId) {
  return request({
    url: `/documents/${documentId}`,
    method: 'delete'
  })
}

/**
 * 清空知识库
 */
export function clearKnowledgeBase() {
  return request({
    url: '/documents/clear',
    method: 'delete'
  })
}

