// ── Particle System ──
class Particle {
  constructor(x, y, vx, vy, color, life, size, opts = {}) {
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.color = color;
    this.life = life;
    this.maxLife = life;
    this.size = size;
    this.gravity = opts.gravity || 0;
    this.friction = opts.friction || 0.98;
    this.shrink = opts.shrink !== false;
    this.glow = opts.glow || false;
    this.shape = opts.shape || 'circle';
    this.rotation = Math.random() * Math.PI * 2;
    this.rotSpeed = (Math.random() - 0.5) * 0.2;
  }

  update(dt) {
    this.vx *= this.friction;
    this.vy *= this.friction;
    this.vy += this.gravity * dt;
    this.x += this.vx * dt;
    this.y += this.vy * dt;
    this.life -= dt;
    this.rotation += this.rotSpeed;
  }

  draw(ctx) {
    const alpha = Math.max(0, this.life / this.maxLife);
    const s = this.shrink ? this.size * alpha : this.size;
    ctx.save();
    ctx.globalAlpha = alpha;

    if (this.glow) {
      ctx.shadowColor = this.color;
      ctx.shadowBlur = s * 3;
    }

    ctx.fillStyle = this.color;
    ctx.translate(this.x, this.y);
    ctx.rotate(this.rotation);

    if (this.shape === 'square') {
      ctx.fillRect(-s / 2, -s / 2, s, s);
    } else if (this.shape === 'star') {
      drawStar(ctx, 0, 0, 5, s, s / 2);
    } else {
      ctx.beginPath();
      ctx.arc(0, 0, s, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  get dead() { return this.life <= 0; }
}

function drawStar(ctx, cx, cy, spikes, outerR, innerR) {
  let rot = Math.PI / 2 * 3;
  const step = Math.PI / spikes;
  ctx.beginPath();
  ctx.moveTo(cx, cy - outerR);
  for (let i = 0; i < spikes; i++) {
    ctx.lineTo(cx + Math.cos(rot) * outerR, cy + Math.sin(rot) * outerR);
    rot += step;
    ctx.lineTo(cx + Math.cos(rot) * innerR, cy + Math.sin(rot) * innerR);
    rot += step;
  }
  ctx.lineTo(cx, cy - outerR);
  ctx.closePath();
  ctx.fill();
}

class ParticleSystem {
  constructor() {
    this.particles = [];
  }

  add(p) { this.particles.push(p); }

  burst(x, y, count, color, opts = {}) {
    for (let i = 0; i < count; i++) {
      const angle = Math.random() * Math.PI * 2;
      const speed = (opts.speed || 200) * (0.3 + Math.random() * 0.7);
      this.add(new Particle(
        x, y,
        Math.cos(angle) * speed,
        Math.sin(angle) * speed,
        color,
        opts.life || (0.3 + Math.random() * 0.5),
        opts.size || (2 + Math.random() * 4),
        { gravity: opts.gravity || 200, glow: opts.glow, shape: opts.shape, friction: opts.friction }
      ));
    }
  }

  trail(x, y, color, opts = {}) {
    this.add(new Particle(
      x + (Math.random() - 0.5) * 8,
      y + (Math.random() - 0.5) * 8,
      (Math.random() - 0.5) * 30,
      (Math.random() - 0.5) * 30,
      color,
      opts.life || 0.3,
      opts.size || 3,
      { gravity: 0, glow: true, friction: 0.95 }
    ));
  }

  ring(x, y, radius, count, color, opts = {}) {
    for (let i = 0; i < count; i++) {
      const angle = (i / count) * Math.PI * 2;
      this.add(new Particle(
        x + Math.cos(angle) * radius,
        y + Math.sin(angle) * radius,
        Math.cos(angle) * (opts.speed || 100),
        Math.sin(angle) * (opts.speed || 100),
        color,
        opts.life || 0.4,
        opts.size || 3,
        { gravity: 0, glow: true, friction: 0.96 }
      ));
    }
  }

  update(dt) {
    for (let i = this.particles.length - 1; i >= 0; i--) {
      this.particles[i].update(dt);
      if (this.particles[i].dead) this.particles.splice(i, 1);
    }
  }

  draw(ctx) {
    for (const p of this.particles) p.draw(ctx);
  }

  get count() { return this.particles.length; }
}
