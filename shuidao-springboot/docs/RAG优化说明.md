# RAG（检索增强生成）实现优化说明

## 📋 优化概览

本次优化解决了RAG实现中的关键问题，确保AI能够正确使用知识库内容，同时避免提示词混乱导致的回答问题。

---

## 🔍 发现的问题

### 1. **提示词拼接逻辑混乱**（最严重）

**问题描述**：
- 无论用户问什么问题，都会添加"必须严格基于检测结果"的指令
- 这导致AI在回答普通问题时也会试图寻找"检测结果"，造成回答混乱
- 没有区分"病虫害诊断"和"知识问答"两种不同场景

**示例问题**：
```
用户：水稻纹枯病怎么预防？
旧逻辑：【检测结果】水稻纹枯病怎么预防？【分析要求】必须严格基于上述检测结果...
结果：AI困惑，因为这不是检测结果，而是普通问题
```

### 2. **未正确使用Spring AI推荐的RAG模式**

根据Spring AI官方文档，推荐使用：
- `QuestionAnswerAdvisor`：简单RAG场景
- `RetrievalAugmentationAdvisor` + `allowEmptyContext(true)`：允许空上下文

你的代码中这些Advisor被注释掉了，改用手动实现，但手动实现的逻辑不够完善。

### 3. **系统提示词过于复杂**

系统提示词中包含大量"禁止重复诊断"的规则，这些规则在AI首次诊断时反而会限制其表现。

---

## ✅ 优化方案

### 1. **智能场景识别**（核心改进）

在`ManualRAGService.java`中新增：

```java
/**
 * RAG增强核心方法
 * @param isDiagnosis 是否为诊断场景（true=诊断，false=问答）
 */
private String enhanceMessageWithRAG(String originalMessage, int topK, double threshold, boolean isDiagnosis)
```

**关键改进**：
- **诊断场景**（`isDiagnosis=true`）：强调基于检测结果，参考资料为辅
- **问答场景**（`isDiagnosis=false`）：平等对待问题和参考资料，AI自然回答

### 2. **区分无文档和有文档的提示词策略**

#### 无文档时：
```java
// 诊断场景
"【重要提示】知识库中暂无相关参考资料，请基于你的专业知识和上述检测结果，
提供准确、实用的诊断分析和防治方案。"

// 问答场景
return originalMessage;  // 直接返回，AI用自有知识回答
```

#### 有文档时：
```java
// 诊断场景
【知识库参考资料】
...参考资料内容...
---
【用户输入/检测结果】
...用户原始消息...
【分析指导】
1. 优先基于用户输入/检测结果
2. 参考知识库资料丰富细节
3. 如有冲突，以检测结果为准

// 问答场景
【知识库参考资料】
...参考资料内容...
---
【用户问题】
...用户原始消息...
【回答指导】
请结合参考资料和专业知识回答
```

### 3. **优化系统提示词**

简化了`STREAM_DIAGNOSIS_SYSTEM_PROMPT`：
- 移除了大量"禁止"规则
- 改为"场景识别"逻辑：AI自动识别是诊断还是问答
- 提供清晰的输出格式示例

### 4. **优化检索参数**

```java
// 诊断场景
enhanceDiagnosisMessageWithRAG(): topK=30, threshold=0.60

// 问答场景
enhanceChatMessageWithRAG(): topK=20, threshold=0.55
```

**参数说明**：
- `topK`：检索文档数量（诊断需要更多上下文）
- `threshold`：相似度阈值（0-1之间，越低越严格）
  - 使用余弦距离：distance < threshold 才返回
  - 0.55-0.60 是平衡召回率和精准度的合适范围

---

## 📊 技术实现细节

### RAG工作流程

```
用户输入
    ↓
清理查询文本（移除标记符号）
    ↓
向量检索（EmbeddingModel + VectorStore）
    ↓
判断场景类型（诊断 or 问答）
    ↓
    ├─→ 无文档 → handleEmptyContext()
    │            ├─→ 诊断：添加简单提示
    │            └─→ 问答：直接返回原始消息
    │
    └─→ 有文档 → handleWithContext()
                 ├─→ 诊断：强调检测结果优先
                 └─→ 问答：平等对待资料和问题
    ↓
增强后的消息传给ChatClient
    ↓
AI生成回答
```

### 向量存储配置

```yaml
spring:
  ai:
    dashscope:
      embedding:
        options:
          model: text-embedding-v4    # 阿里云最新模型
          dimensions: 1024             # 向量维度
    
    vectorstore:
      pgvector:
        table-name: ai_knowledge_vectors
        dimensions: 1024
        distance-type: COSINE_DISTANCE  # 余弦距离
```

### 文档分割优化

```java
// VectorStoreConfig.java
TokenTextSplitter(
    250,    // chunkSize: 每个chunk 250 tokens
    100,    // overlap: 重叠 100 tokens
    5,      // minChunkSizeChars
    10000,  // minChunkLengthToEmbed
    true    // maxNumChunks
)
```

**为什么用这些参数**：
- **250 tokens**：较小的chunk提高检索精度，适合精确匹配
- **100 tokens重叠**：确保语义完整性，避免重要信息被切断

---

## 🎯 使用场景对比

### 场景1：病虫害诊断

**用户输入**：
```
检测到病虫害：纹枯病
检测ID：123456
严重程度：中等
```

**RAG增强后**（`isDiagnosis=true`）：
```
【知识库参考资料】
参考资料1 - 来源：水稻病虫害防治手册
纹枯病是水稻常见病害，由立枯丝核菌引起...
[更多参考资料]

---
【用户输入/检测结果】
检测到病虫害：纹枯病
检测ID：123456
严重程度：中等

【分析指导】
1. 优先基于上述【用户输入/检测结果】进行分析和诊断
2. 参考【知识库参考资料】中的专业知识，丰富防治方案的细节
3. 如果检测结果明确了病害名称，以此为准
4. 提供实用、可操作的防治建议和注意事项
```

**AI输出**：完整的诊断报告（包含症状、原因、治疗方案等）

---

### 场景2：知识问答

**用户输入**：
```
水稻纹枯病怎么预防？
```

**RAG增强后**（`isDiagnosis=false`）：
```
【知识库参考资料】
参考资料1 - 来源：水稻栽培管理技术
预防纹枯病的措施包括：选用抗病品种...
[更多参考资料]

---
【用户问题】
水稻纹枯病怎么预防？

【回答指导】
请结合上述【知识库参考资料】和你的专业知识，准确、全面地回答用户的问题。
如果参考资料不完全相关，可以补充你的专业见解。
```

**AI输出**：简洁的预防措施说明

---

### 场景3：无相关文档

**用户输入**：
```
水稻什么时候施肥最好？
```

**RAG检索结果**：无相关文档（阈值过滤）

**增强后**（问答场景，无文档）：
```
水稻什么时候施肥最好？
```

**AI输出**：基于自有知识回答，不会出现"检测结果"等混乱提示

---

## 🔧 代码变更总结

### 修改的文件

1. **ManualRAGService.java**
   - 新增 `isDiagnosis` 参数，区分场景
   - 拆分为 `handleEmptyContext()` 和 `handleWithContext()` 方法
   - 优化检索参数（诊断: topK=30, threshold=0.60；问答: topK=20, threshold=0.55）

2. **AIConfig.java**
   - 简化 `STREAM_DIAGNOSIS_SYSTEM_PROMPT`
   - 改为场景识别逻辑，移除过多的"禁止"规则
   - 提供清晰的格式示例

### 未修改的文件（但需要注意）

- **VectorStoreService.java**：文档分割和检索逻辑保持不变
- **ChatController.java**：接口调用保持不变
- **App.java**：ChatClient配置保持不变

---

## 📝 最佳实践建议

### 1. **根据场景选择合适的方法**

```java
// 病虫害诊断场景
String enhanced = manualRAGService.enhanceDiagnosisMessageWithRAG(message);

// 知识问答场景
String enhanced = manualRAGService.enhanceChatMessageWithRAG(message);
```

### 2. **调整检索参数**

如果发现检索效果不好，可以调整：

```java
// 提高召回率（可能降低精准度）
- 增加 topK
- 提高 threshold（如 0.70）

// 提高精准度（可能降低召回率）
- 减少 topK  
- 降低 threshold（如 0.50）
```

### 3. **知识库文档质量**

RAG效果取决于知识库质量：
- ✅ 文档内容准确、权威
- ✅ 覆盖完整的病虫害知识
- ✅ 定期更新维护
- ✅ 合适的元数据标注（category, source等）

### 4. **监控检索效果**

日志中会输出检索详情：
```
检索到 5 个文档，相似度分数：
  [1] 来源: 水稻病虫害防治手册, 相似度距离: 0.3521
  [2] 来源: 农药安全使用指南, 相似度距离: 0.4182
```

**距离值解读**：
- < 0.4：高度相关
- 0.4-0.6：相关
- 0.6-0.8：弱相关
- > 0.8：不太相关

---

## 🚀 后续优化建议

### 1. **启用Spring AI官方Advisor**（推荐）

当前使用手动实现，未来可以改用官方Advisor：

```java
@Bean
public ChatClient conversationChatClient(ChatModel chatModel, ChatMemory chatMemory, VectorStore vectorStore) {
    return ChatClient.builder(chatModel)
        .defaultSystem(CHAT_SYSTEM_PROMPT)
        .defaultAdvisors(
            MessageChatMemoryAdvisor.builder(chatMemory).build(),
            
            // 使用官方QuestionAnswerAdvisor
            QuestionAnswerAdvisor.builder(vectorStore)
                .similarityThreshold(0.60)
                .topK(20)
                .build()
        )
        .build();
}
```

**优势**：
- Spring AI团队维护，更稳定
- 自动处理提示词模板
- 支持更多高级特性

### 2. **添加查询改写（Query Rewriting）**

使用 `RewriteQueryTransformer` 改进检索效果：

```java
RetrievalAugmentationAdvisor.builder()
    .queryTransformers(
        RewriteQueryTransformer.builder()
            .chatClientBuilder(chatClientBuilder.build().mutate())
            .build()
    )
    .build()
```

### 3. **实现混合检索**

结合关键词检索和向量检索：
- 向量检索：语义相似度
- 关键词检索：精确匹配
- 融合结果：提高准确性

### 4. **添加重排序（Re-ranking）**

使用专门的重排序模型对检索结果进行二次排序，提高最终结果的质量。

---

## 🧪 测试建议

### 测试用例1：诊断场景

```bash
POST /api/ai/chat-flux?message=检测到病虫害：稻瘟病&conversationId=test-001
```

**预期**：完整的诊断报告，包含症状、治疗方案等

### 测试用例2：问答场景

```bash
POST /api/ai/chat-flux?message=水稻纹枯病怎么预防？&conversationId=test-002
```

**预期**：简洁的预防措施说明

### 测试用例3：无相关文档

```bash
POST /api/ai/chat-flux?message=水稻什么时候收割？&conversationId=test-003
```

**预期**：AI基于自有知识回答，不会出现混乱提示

---

## 📚 参考文档

- [Spring AI RAG官方文档](https://docs.spring.io/spring-ai/reference/api/retrieval-augmented-generation.html)
- [RAG提示工程指南](https://www.promptingguide.ai/techniques/rag)
- [PGVector向量数据库](https://github.com/pgvector/pgvector)
- [阿里云DashScope Embedding](https://help.aliyun.com/zh/dashscope/developer-reference/text-embedding-api)

---

## 💡 总结

本次优化的核心思想是：**根据用户输入的场景（诊断 vs 问答），使用不同的提示词策略**。

**关键改进**：
1. ✅ 区分诊断和问答场景，避免提示词混乱
2. ✅ 优化无文档时的处理逻辑
3. ✅ 简化系统提示词，让AI更自然地回答
4. ✅ 调整检索参数，平衡召回率和精准度

**效果**：
- 诊断场景：AI能正确基于检测结果诊断，参考资料为辅
- 问答场景：AI自然回答问题，不会出现"检测结果"等混乱提示
- 无文档场景：AI使用自有知识，不会因为没有文档而拒绝回答

---

*最后更新：2024年11月25日*
