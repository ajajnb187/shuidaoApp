# 流式AI诊断完整实现文档

## 概述

本文档详细说明了水稻病虫害检测系统中流式AI诊断功能的完整实现方案，包括后端SSE流式响应和前端HarmonyOS rcp模块实时接收处理。

---

## 一、技术架构

### 1.1 技术栈

**后端**
- Spring Boot 3.5.4
- Spring WebFlux（响应式编程）
- Spring AI（ChatClient）
- Server-Sent Events (SSE)
- Reactor（Flux响应式流）

**前端**
- HarmonyOS ArkTS
- RemoteCommunicationKit (rcp模块)
- 响应式状态管理 (@State)

### 1.2 核心流程

```
用户输入 → 前端发起请求 → 后端AI流式生成 → SSE推送 → 前端实时接收 → UI逐字更新
```

---

## 二、后端实现

### 2.1 配置流式专用ChatClient

**位置**: `AIConfig.java`

**关键点**：创建专门用于流式输出的ChatClient，使用用户友好的文本格式提示词

```java
/**
 * 流式响应专用系统提示词（输出纯文本，用户友好格式）
 */
private static final String STREAM_DIAGNOSIS_SYSTEM_PROMPT = 
    "你是一位资深的水稻病虫害专家，拥有30年的田间诊断和防治经验。\n\n" +
    
    "## 输出格式要求\n" +
    "请用清晰、友好的文本格式输出，使用以下结构：\n\n" +
    
    "🔬 诊断结果\n" +
    "病害名称：[病害名称]\n" +
    "严重程度：[轻微/中等/严重/极高风险]\n" +
    "病害描述：[详细描述]\n\n" +
    
    "📋 症状特征\n" +
    "• [症状1]\n" +
    "• [症状2]\n\n" +
    
    "🔍 发病原因\n" +
    "[分析发病原因]\n\n" +
    
    "💊 治疗方案\n" +
    "紧急措施：\n" +
    "• [措施1]\n\n" +
    
    "推荐药剂：\n" +
    "• [药剂1：剂量和使用方法]\n\n" +
    
    "🛡️ 预防措施\n" +
    "• [预防1]\n\n" +
    
    "⚠️ 注意事项\n" +
    "• [注意1]\n\n" +
    
    "## 回答原则\n" +
    "- 语言简洁明了，便于农民理解\n" +
    "- 使用emoji图标使内容更清晰\n" +
    "- 不要输出JSON格式，只输出用户友好的文本";

/**
 * 流式响应专用ChatClient
 */
@Bean("streamChatClient")
public ChatClient streamChatClient(ChatModel chatModel, ChatMemory chatMemory) {
    return ChatClient.builder(chatModel)
            .defaultSystem(STREAM_DIAGNOSIS_SYSTEM_PROMPT)
            .defaultAdvisors(
                MessageChatMemoryAdvisor.builder(chatMemory).build()
            )
            .build();
}
```

### 2.2 流式诊断方法

**位置**: `App.java`

**关键点**：
1. 使用`streamChatClient`（不强制JSON输出）
2. 调用`.stream().chatResponse()`获取流式响应
3. 使用`Flux.create()`包装，支持进度消息
4. 每个AI delta块包装为JSON发送

```java
public Flux<String> diagnosisAndTreatmentStream(String message, String conversationId) {
    log.info("开始AI病虫害流式诊断，会话ID: {}, 输入信息: {}", conversationId, message);
    
    return Flux.create(fluxSink -> {
        try {
            // 发送开始消息
            fluxSink.next("{\"type\":\"start\",\"content\":\"🤖 AI专家开始分析...\"}");
            
            // 发送进度消息
            fluxSink.next("{\"type\":\"progress\",\"content\":\"📋 正在分析病虫害特征...\"}");
            
            // 使用流式专用ChatClient（输出用户友好文本）
            streamChatClient
                .prompt()
                .user(message)
                .toolCallbacks(toolCallbackProvider)
                .advisors(advisor -> advisor.param(ChatMemory.CONVERSATION_ID, conversationId))
                .stream()
                .chatResponse()
                .subscribe(
                    chatResponse -> {
                        // 每个chunk到达时立即发送
                        String content = chatResponse.getResult().getOutput().getText();
                        if (content != null && !content.isEmpty()) {
                            try {
                                // 转义JSON特殊字符
                                String escapedContent = content
                                    .replace("\\", "\\\\")
                                    .replace("\"", "\\\"")
                                    .replace("\n", "\\n")
                                    .replace("\r", "\\r")
                                    .replace("\t", "\\t");
                                
                                // 发送delta块
                                String deltaMessage = "{\"type\":\"delta\",\"content\":\"" + 
                                    escapedContent + "\"}";
                                fluxSink.next(deltaMessage);
                                
                                log.debug("发送流式chunk，长度: {}", content.length());
                            } catch (Exception e) {
                                log.error("处理流式响应chunk异常", e);
                            }
                        }
                    },
                    error -> {
                        // 错误处理
                        log.error("流式AI诊断异常", error);
                        fluxSink.next("{\"type\":\"error\",\"content\":\"❌ AI诊断异常: " + 
                            error.getMessage() + "\"}");
                        fluxSink.complete();
                    },
                    () -> {
                        // 完成
                        log.info("流式AI诊断完成");
                        fluxSink.next("{\"type\":\"complete\",\"content\":\"✅ 诊断完成\"}");
                        fluxSink.complete();
                    }
                );
        } catch (Exception e) {
            log.error("启动流式诊断异常", e);
            fluxSink.next("{\"type\":\"error\",\"content\":\"❌ 启动诊断失败\"}");
            fluxSink.complete();
        }
    });
}
```

### 2.3 控制器SSE端点

**位置**: `ChatController.java`

**关键点**：
1. 使用`MediaType.TEXT_EVENT_STREAM_VALUE`
2. 返回`Flux<String>`
3. Spring WebFlux自动添加`data: `前缀和`\n\n`分隔符

```java
@GetMapping(value = "/chat-flux", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
public Flux<String> chatFlux(
    @RequestParam String message, 
    @RequestParam(required = false) String conversationId) {
    
    if (conversationId == null || conversationId.isEmpty()) {
        return Flux.just("{\"type\":\"error\",\"content\":\"❌ 聊天模式需要提供会话ID\"}");
    }
    
    return app.chatWithMemoryStream(message, conversationId)
        .onErrorResume(error -> 
            Flux.just("{\"type\":\"error\",\"content\":\"❌ 服务异常: " + 
                error.getMessage() + "\"}")
        );
}
```

### 2.4 SSE消息格式

Spring WebFlux自动生成的SSE格式：

```
data: {"type":"start","content":"🤖 AI专家开始分析..."}

data: {"type":"progress","content":"📋 正在分析病虫害特征..."}

data: {"type":"delta","content":"🔬"}

data: {"type":"delta","content":"🔬 诊断"}

data: {"type":"delta","content":"🔬 诊断结果"}

data: {"type":"delta","content":"🔬 诊断结果\n病害名称："}

...

data: {"type":"complete","content":"✅ 诊断完成"}

```

---

## 三、前端实现

### 3.1 使用rcp模块发起流式请求

**位置**: `ApiService.ets`

**关键点**：
1. 使用`rcp.Session`而非`http.request`
2. 创建`onDataReceive`回调实时接收数据
3. 累积接收的数据并解析SSE格式
4. 提取delta内容并实时回调

```typescript
private async receiveStreamingResponse(
  url: string,
  onProgress: (message: string) => void,
  onResult: (result: string) => void
): Promise<void> {
  console.info('[API] 🚀 使用rcp发起真正的流式请求:', url);
  
  let accumulatedData = ''; // 累积接收的数据
  let fullContent = ''; // 累积AI返回的完整内容
  let buffer = ''; // 未处理完的数据缓冲

  try {
    // 创建rcp会话
    const session = rcp.createSession();
    
    // 创建SSE流式事件处理器
    const customHttpEventsHandler: rcp.HttpEventsHandler = {
      onDataReceive: (incomingData: ArrayBuffer) => {
        try {
          // 解码接收到的数据
          const textDecoder = util.TextDecoder.create('utf-8');
          const chunk = textDecoder.decodeToString(incomingData);
          
          // 添加到缓冲区
          buffer += chunk;
          
          // 按行分割（SSE格式：data: ...\n\n）
          const lines = buffer.split('\n');
          
          // 保留最后一个不完整的行
          buffer = lines.pop() || '';
          
          // 处理每一行
          for (const line of lines) {
            if (line.startsWith('data:')) {
              // 提取data后的内容（去掉"data:"前缀和空格）
              const dataContent = line.substring(5).trim();
              
              if (dataContent) {
                try {
                  // 解析JSON
                  const eventData = JSON.parse(dataContent);
                  
                  if (eventData.type === 'start' || eventData.type === 'progress') {
                    // 进度消息
                    console.info('[API] 🔔 实时进度:', eventData.content);
                    onProgress(eventData.content);
                    
                  } else if (eventData.type === 'delta') {
                    // 🔥 关键：累积AI内容
                    fullContent += eventData.content;
                    
                    // 每次delta都触发回调，传递累积的完整内容
                    console.info('[API] ✨ 实时delta块，当前总长度:', fullContent.length);
                    onResult(fullContent);
                    
                  } else if (eventData.type === 'complete') {
                    console.info('[API] ✅ 流式响应完成，最终长度:', fullContent.length);
                    
                  } else if (eventData.type === 'error') {
                    console.error('[API] ❌ 服务端错误:', eventData.content);
                    onResult('❌ ' + eventData.content);
                  }
                } catch (parseError) {
                  console.warn('[API] JSON解析失败，跳过:', dataContent);
                }
              }
            }
          }
        } catch (error) {
          console.error('[API] 处理接收数据异常:', error);
        }
      },
      
      onDataReceiveProgress: (progress: rcp.DataReceiveProgress) => {
        console.debug('[API] 数据接收进度:', progress.receiveSize);
      }
    };

    // 创建请求
    const request = new rcp.Request(url, rcp.RequestMethod.GET);
    request.timeout = 300000; // 5分钟超时
    
    // 发起流式请求
    await session.fetch(request, customHttpEventsHandler);
    
    console.info('[API] 🎉 rcp请求完成，状态: 200');
    
  } catch (error) {
    console.error('[API] ❌ rcp流式请求失败:', error);
    onResult('❌ 网络请求失败');
    throw error;
  }
}
```

### 3.2 调用流式API

**位置**: `ApiService.ets`

```typescript
public async getDiagnosisAndTreatmentStream(
  diseases: string[],
  detectionId: string,
  conversationId?: string,
  onProgress?: (message: string) => void,
  onResult?: (result: string) => void
): Promise<void> {
  const baseUrl = `${this.apiConfig.getBaseUrl()}/ai`;
  
  // 构建URL
  let url: string;
  if (conversationId) {
    // 带会话ID的流式诊断
    const message = `检测到病虫害：${diseases.join('、')}。检测ID：${detectionId}`;
    url = `${baseUrl}/chat-flux?message=${encodeURIComponent(message)}&conversationId=${conversationId}`;
  } else {
    // 无会话的流式诊断
    const diseasesParam = diseases.map(d => encodeURIComponent(d)).join(',');
    url = `${baseUrl}/diagnosis-flux?diseases=${diseasesParam}&detectionId=${encodeURIComponent(detectionId)}`;
  }
  
  console.info('[API] 准备发起流式诊断请求:', url);
  
  // 使用rcp发起流式请求
  await this.receiveStreamingResponse(
    url,
    onProgress || (() => {}),
    onResult || (() => {})
  );
}
```

### 3.3 UI层处理流式更新

**位置**: `Detection.ets`

**关键点**：
1. 使用临时变量`streamAccumulatedContent`避免频繁保存
2. **重新赋值整个消息对象**触发HarmonyOS响应式更新
3. 流式完成后才保存到缓存

```typescript
export struct Detection {
  @State chatMessages: ChatMessage[] = [];
  
  // 流式响应临时累积内容
  private streamAccumulatedContent: string = '';
  
  private async sendMessageToAI(message: string, isAutoGenerated: boolean = false) {
    // 添加加载消息
    const loadingMessage: ChatMessage = {
      id: this.generateMessageId(),
      type: MessageType.AI,
      content: '🤖 AI专家正在分析中...',
      timestamp: Date.now(),
      isLoading: true
    };
    this.chatMessages.push(loadingMessage);
    
    // 重置流式累积内容
    this.streamAccumulatedContent = '';
    
    await this.apiService.getDiagnosisAndTreatmentStream(
      diseases,
      detectionId,
      sessionId,
      
      // 进度回调
      (progressMessage: string) => {
        const messageIndex = this.chatMessages.length - 1;
        if (messageIndex >= 0 && this.chatMessages[messageIndex].isLoading) {
          const oldMsg = this.chatMessages[messageIndex];
          
          // 🔥 关键：重新赋值整个对象，触发响应式更新
          this.chatMessages[messageIndex] = {
            id: oldMsg.id,
            type: oldMsg.type,
            content: progressMessage,
            timestamp: oldMsg.timestamp,
            isLoading: oldMsg.isLoading
          };
        }
      },
      
      // 结果回调（流式追加更新）
      (deltaContent: string) => {
        const messageIndex = this.chatMessages.length - 1;
        
        if (messageIndex >= 0) {
          const lastMessage = this.chatMessages[messageIndex];
          
          // 🔥 关键：重新赋值整个消息对象，触发响应式更新
          this.chatMessages[messageIndex] = {
            id: lastMessage.id || this.generateMessageId(),
            type: MessageType.AI,
            content: deltaContent, // API已经累积了内容
            timestamp: lastMessage.timestamp || Date.now(),
            isLoading: false
          };
          
          console.info('[流式追加] 更新AI消息，当前长度:', deltaContent.length);
        }
        
        // 保存累积内容，但不立即写入缓存
        this.streamAccumulatedContent = deltaContent;
      }
    );
    
    // 🔥 流式完成后才保存一次到缓存
    if (this.streamAccumulatedContent.length > 0) {
      console.info('[流式完成] 保存最终结果到缓存，长度:', this.streamAccumulatedContent.length);
      await this.saveDetectionToCache(this.streamAccumulatedContent);
      this.streamAccumulatedContent = '';
    }
  }
}
```

---

## 四、关键技术要点

### 4.1 后端要点

**✅ 做到的**
1. 使用专门的`streamChatClient`，避免强制JSON输出
2. 系统提示词要求输出用户友好的文本格式
3. 使用`Flux<String>`返回流式数据
4. 每个AI chunk包装为JSON delta事件
5. Spring WebFlux自动添加SSE格式

**❌ 避免的**
1. 不要手动添加`data: `前缀（WebFlux自动添加）
2. 不要使用`BeanOutputConverter`（会强制JSON）
3. 不要在非流式方法中使用`.stream()`

### 4.2 前端要点

**✅ 做到的**
1. 使用`rcp`模块而非`http.request`
2. `onDataReceive`回调中累积内容
3. 解析SSE格式（`data: ...\n\n`）
4. 每次delta触发回调，传递累积的完整内容
5. **重新赋值整个对象**触发响应式更新
6. 流式完成后才保存缓存

**❌ 避免的**
1. 不要直接修改对象属性（不会触发UI更新）
2. 不要使用对象展开运算符`...`（ArkTS不支持）
3. 不要每次delta都保存缓存（浪费资源）
4. 不要每次回调都创建新消息（会显示多个气泡）

### 4.3 HarmonyOS响应式更新机制

```typescript
// ❌ 错误：直接修改属性不会触发UI更新
this.chatMessages[index].content = newContent;

// ✅ 正确：重新赋值整个对象
this.chatMessages[index] = {
    id: oldMsg.id,
    type: oldMsg.type,
    content: newContent,
    timestamp: oldMsg.timestamp,
    isLoading: false
};
```

---

## 五、完整数据流

```
┌─────────────┐
│  用户发送消息 │
└──────┬──────┘
       │
       ▼
┌─────────────────────────┐
│ 前端 Detection.ets      │
│ - 添加加载消息           │
│ - 调用ApiService        │
└──────┬──────────────────┘
       │
       ▼
┌─────────────────────────┐
│ 前端 ApiService.ets     │
│ - rcp.Session发起请求   │
│ - 注册onDataReceive回调 │
└──────┬──────────────────┘
       │ HTTP GET
       │ /ai/chat-flux?message=...&conversationId=...
       ▼
┌─────────────────────────┐
│ 后端 ChatController     │
│ - 接收请求参数           │
│ - 调用App流式方法        │
│ - 返回Flux<String>      │
└──────┬──────────────────┘
       │
       ▼
┌─────────────────────────┐
│ 后端 App.java           │
│ - streamChatClient      │
│ - .stream().chatResponse()│
│ - 包装为JSON delta事件   │
└──────┬──────────────────┘
       │
       ▼
┌─────────────────────────┐
│ Spring WebFlux SSE      │
│ - 自动添加"data: "前缀   │
│ - 自动添加"\n\n"分隔符   │
└──────┬──────────────────┘
       │ SSE Stream
       │ data: {"type":"start",...}
       │ data: {"type":"delta","content":"🔬"}
       │ data: {"type":"delta","content":"🔬 诊断"}
       │ ...
       ▼
┌─────────────────────────┐
│ 前端 onDataReceive      │
│ - 接收ArrayBuffer       │
│ - 解码为字符串           │
│ - 按行分割SSE           │
│ - 提取delta内容         │
│ - 累积完整内容           │
└──────┬──────────────────┘
       │ 每次delta回调
       │ onResult(累积内容)
       ▼
┌─────────────────────────┐
│ 前端 Detection.ets      │
│ - 重新赋值消息对象       │
│ - 触发响应式更新         │
│ - UI显示流式内容        │
└──────┬──────────────────┘
       │ 流式完成
       ▼
┌─────────────────────────┐
│ 保存到缓存               │
│ - 只保存一次最终结果     │
└─────────────────────────┘
```

---

## 六、性能优化

### 6.1 后端优化
- 使用响应式编程（Reactor）非阻塞
- 流式传输减少客户端等待时间
- 自动背压管理

### 6.2 前端优化
- 累积内容在内存中，避免频繁IO
- 流式完成后才保存缓存（从N次减少到1次）
- 使用rcp模块高效处理流式数据

### 6.3 用户体验
- 实时显示AI思考过程
- 打字机效果提升交互感
- 清晰的emoji和段落格式

---

## 七、故障排查

### 7.1 前端显示多个消息气泡
**原因**: 每次回调都创建新消息  
**解决**: 更新同一个消息对象

### 7.2 前端不显示内容
**原因**: 直接修改属性不触发响应式更新  
**解决**: 重新赋值整个对象

### 7.3 输出仍是JSON格式
**原因**: 使用了带`BeanOutputConverter`的ChatClient  
**解决**: 使用专门的`streamChatClient`

### 7.4 频繁保存缓存
**原因**: 每次delta都调用保存方法  
**解决**: 流式完成后才保存一次

---

## 八、总结

### 8.1 核心价值
1. **真正的流式体验**: 用户看到AI逐字思考过程
2. **用户友好输出**: 清晰的文本格式而非JSON
3. **性能优化**: 响应式编程 + 减少缓存写入
4. **技术创新**: Spring WebFlux + HarmonyOS rcp完美结合

### 8.2 技术亮点
1. **后端**: 分离结构化和流式ChatClient，精准控制输出格式
2. **前端**: rcp模块实时接收 + 响应式对象更新
3. **优化**: 内存累积 + 流式完成才保存

### 8.3 适用场景
- AI对话系统
- 实时数据推送
- 长文本生成
- 进度监控

---

**文档版本**: 1.0  
**更新时间**: 2025-11-21  
**作者**: Cascade AI Assistant
