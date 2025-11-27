/**
 * 动态粒子背景组件
 * 提供优美的动态粒子效果作为聊天背景
 */
import { Colors } from '../../constants/AppConstants';

interface Particle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  radius: number;
  opacity: number;
}

@Component
export struct ParticleBackground {
  private canvasWidth: number = 0;
  private canvasHeight: number = 0;
  private particles: Particle[] = [];
  private particleCount: number = 25; // 粒子数量（减少以提升性能）
  private animationTimer: number = -1;
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private settings: RenderingContextSettings = new RenderingContextSettings(true);

  aboutToAppear() {
    this.initParticles();
  }

  aboutToDisappear() {
    if (this.animationTimer !== -1) {
      clearInterval(this.animationTimer);
      this.animationTimer = -1;
    }
  }

  // 初始化粒子
  private initParticles() {
    this.particles = [];
    for (let i = 0; i < this.particleCount; i++) {
      this.particles.push({
        x: Math.random() * 100, // 使用百分比
        y: Math.random() * 100,
        vx: (Math.random() - 0.5) * 0.3,
        vy: (Math.random() - 0.5) * 0.3,
        radius: Math.random() * 2 + 1,
        opacity: Math.random() * 0.3 + 0.1
      });
    }
  }

  // 更新粒子位置
  private updateParticles() {
    this.particles.forEach(particle => {
      // 更新位置（百分比）
      particle.x += particle.vx;
      particle.y += particle.vy;

      // 边界检测
      if (particle.x < 0 || particle.x > 100) particle.vx *= -1;
      if (particle.y < 0 || particle.y > 100) particle.vy *= -1;

      // 确保在边界内
      particle.x = Math.max(0, Math.min(100, particle.x));
      particle.y = Math.max(0, Math.min(100, particle.y));
    });
  }

  // 绘制粒子
  private drawParticles() {
    if (this.canvasWidth === 0 || this.canvasHeight === 0) {
      return;
    }

    const ctx = this.canvasContext;

    // 清空画布
    ctx.clearRect(0, 0, this.canvasWidth, this.canvasHeight);

    // 绘制渐变背景
    const gradient = ctx.createLinearGradient(0, 0, 0, this.canvasHeight);
    gradient.addColorStop(0, '#E8F5E9');
    gradient.addColorStop(1, '#F1F8E9');
    ctx.fillStyle = gradient;
    ctx.fillRect(0, 0, this.canvasWidth, this.canvasHeight);

    // 绘制粒子
    this.particles.forEach(particle => {
      const x = (particle.x / 100) * this.canvasWidth;
      const y = (particle.y / 100) * this.canvasHeight;

      ctx.beginPath();
      ctx.arc(x, y, particle.radius, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(76, 175, 80, ${particle.opacity})`;
      ctx.fill();
    });

    // 绘制连线（粒子之间的连接）
    for (let i = 0; i < this.particles.length; i++) {
      for (let j = i + 1; j < this.particles.length; j++) {
        const p1 = this.particles[i];
        const p2 = this.particles[j];

        const x1 = (p1.x / 100) * this.canvasWidth;
        const y1 = (p1.y / 100) * this.canvasHeight;
        const x2 = (p2.x / 100) * this.canvasWidth;
        const y2 = (p2.y / 100) * this.canvasHeight;

        const distance = Math.sqrt((x2 - x1) ** 2 + (y2 - y1) ** 2);

        // 只连接距离较近的粒子
        if (distance < 150) {
          ctx.beginPath();
          ctx.moveTo(x1, y1);
          ctx.lineTo(x2, y2);
          ctx.strokeStyle = `rgba(76, 175, 80, ${0.1 * (1 - distance / 150)})`;
          ctx.lineWidth = 1;
          ctx.stroke();
        }
      }
    }
  }

  // 动画循环
  private animate = () => {
    this.updateParticles();
    this.drawParticles();
  }
  
  // 启动动画
  private startAnimation() {
    if (this.animationTimer === -1) {
      // 使用setInterval，60fps约等于16.67ms
      this.animationTimer = setInterval(() => {
        this.animate();
      }, 33); // 30fps，性能更好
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
        
        console.info('[ParticleBackground] Canvas ready:', this.canvasWidth, 'x', this.canvasHeight);
        
        // 开始动画
        this.startAnimation();
      })
  }
}
