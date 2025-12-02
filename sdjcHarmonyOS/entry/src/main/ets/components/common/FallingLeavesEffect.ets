/**
 * 落叶特效组件
 * 优美的落叶动画效果，不遮挡聊天消息
 */

interface Leaf {
  x: number;        // 横坐标（百分比）
  y: number;        // 纵坐标（百分比）
  rotation: number; // 旋转角度
  speed: number;    // 下落速度
  swing: number;    // 摆动幅度
  swingSpeed: number; // 摆动速度
  size: number;     // 叶子大小
  opacity: number;  // 透明度
  emoji: string;    // 使用emoji表示叶子
}

@Component
export struct FallingLeavesEffect {
  private canvasWidth: number = 0;
  private canvasHeight: number = 0;
  private leaves: Leaf[] = [];
  private leafCount: number = 12; // 叶子数量（较少以免遮挡内容）
  private animationTimer: number = -1;
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private leafEmojis: string[] = ['🍃', '🍂', '🌿']; // 不同的叶子样式

  aboutToAppear() {
    this.initLeaves();
  }

  aboutToDisappear() {
    if (this.animationTimer !== -1) {
      clearInterval(this.animationTimer);
      this.animationTimer = -1;
    }
  }

  // 初始化叶子
  private initLeaves() {
    this.leaves = [];
    for (let i = 0; i < this.leafCount; i++) {
      this.leaves.push(this.createLeaf(Math.random() * 100));
    }
  }

  // 创建单个叶子
  private createLeaf(yPosition: number): Leaf {
    return {
      x: Math.random() * 100,
      y: yPosition,
      rotation: Math.random() * 360,
      speed: Math.random() * 0.5 + 0.3, // 下落速度 0.3-0.8
      swing: Math.random() * 3 + 1,      // 摆动幅度 1-4
      swingSpeed: Math.random() * 0.05 + 0.02, // 摆动速度
      size: Math.random() * 15 + 15,     // 叶子大小 15-30
      opacity: Math.random() * 0.4 + 0.2, // 透明度 0.2-0.6（较低避免遮挡）
      emoji: this.leafEmojis[Math.floor(Math.random() * this.leafEmojis.length)]
    };
  }

  // 更新叶子位置
  private updateLeaves() {
    this.leaves.forEach((leaf, index) => {
      // 下落
      leaf.y += leaf.speed;
      
      // 左右摆动
      leaf.x += Math.sin(leaf.y * leaf.swingSpeed) * leaf.swing * 0.1;
      
      // 旋转
      leaf.rotation += 2;

      // 如果叶子落到底部，重新从顶部开始
      if (leaf.y > 105) {
        this.leaves[index] = this.createLeaf(-5);
      }

      // 如果叶子飘出左右边界，调整位置
      if (leaf.x < -10) leaf.x = 100;
      if (leaf.x > 110) leaf.x = 0;
    });
  }

  // 绘制叶子
  private drawLeaves() {
    if (this.canvasWidth === 0 || this.canvasHeight === 0) {
      return;
    }

    const ctx = this.canvasContext;

    // 清空画布
    ctx.clearRect(0, 0, this.canvasWidth, this.canvasHeight);

    // 绘制每片叶子
    this.leaves.forEach(leaf => {
      const x = (leaf.x / 100) * this.canvasWidth;
      const y = (leaf.y / 100) * this.canvasHeight;

      ctx.save();
      
      // 设置透明度
      ctx.globalAlpha = leaf.opacity;
      
      // 移动到叶子位置
      ctx.translate(x, y);
      
      // 旋转
      ctx.rotate((leaf.rotation * Math.PI) / 180);
      
      // 绘制叶子（使用文字emoji）
      ctx.font = `${leaf.size}px Arial`;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(leaf.emoji, 0, 0);
      
      ctx.restore();
    });
  }

  // 动画循环
  private animate = () => {
    this.updateLeaves();
    this.drawLeaves();
  }
  
  // 启动动画
  private startAnimation() {
    if (this.animationTimer === -1) {
      // 使用setInterval，30fps
      this.animationTimer = setInterval(() => {
        this.animate();
      }, 50); // 20fps，流畅且性能友好
    }
  }

  build() {
    Canvas(this.canvasContext)
      .width('100%')
      .height('100%')
      .backgroundColor('transparent')
      .onReady(() => {
        // 获取画布尺寸
        this.canvasWidth = this.canvasContext.width;
        this.canvasHeight = this.canvasContext.height;
        
        console.info('[FallingLeavesEffect] Canvas ready:', this.canvasWidth, 'x', this.canvasHeight);
        
        // 开始动画
        this.startAnimation();
      })
  }
}
