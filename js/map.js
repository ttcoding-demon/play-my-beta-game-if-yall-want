// ── Map System ──
const MAPS = {
  islands: {
    name: 'Floating Islands',
    bg: ['#0a0a2e', '#1a0a3e'],
    deathY: 1200,
    gravity: 900,
    platforms: [
      // Main ground platforms
      { x: -200, y: 500, w: 600, h: 40, color: '#2a4a3a', type: 'solid' },
      { x: 500, y: 500, w: 400, h: 40, color: '#2a4a3a', type: 'solid' },
      { x: 1000, y: 500, w: 600, h: 40, color: '#2a4a3a', type: 'solid' },
      { x: 1700, y: 500, w: 500, h: 40, color: '#2a4a3a', type: 'solid' },
      { x: 2300, y: 500, w: 400, h: 40, color: '#2a4a3a', type: 'solid' },

      // Mid platforms
      { x: 100, y: 350, w: 200, h: 25, color: '#3a5a4a', type: 'solid' },
      { x: 600, y: 300, w: 250, h: 25, color: '#3a5a4a', type: 'solid' },
      { x: 1100, y: 320, w: 200, h: 25, color: '#3a5a4a', type: 'solid' },
      { x: 1600, y: 280, w: 300, h: 25, color: '#3a5a4a', type: 'solid' },
      { x: 2100, y: 340, w: 200, h: 25, color: '#3a5a4a', type: 'solid' },

      // High platforms
      { x: 300, y: 180, w: 180, h: 20, color: '#4a6a5a', type: 'solid' },
      { x: 800, y: 140, w: 220, h: 20, color: '#4a6a5a', type: 'solid' },
      { x: 1350, y: 160, w: 200, h: 20, color: '#4a6a5a', type: 'solid' },
      { x: 1900, y: 120, w: 250, h: 20, color: '#4a6a5a', type: 'solid' },

      // Small floating islands
      { x: 50, y: 50, w: 120, h: 20, color: '#5a7a6a', type: 'solid' },
      { x: 1050, y: 30, w: 150, h: 20, color: '#5a7a6a', type: 'solid' },
      { x: 2000, y: 60, w: 130, h: 20, color: '#5a7a6a', type: 'solid' },

      // Moving platforms
      { x: 450, y: 400, w: 120, h: 20, color: '#6a8aff', type: 'moving', moveX: 150, moveSpeed: 0.8 },
      { x: 950, y: 220, w: 100, h: 20, color: '#6a8aff', type: 'moving', moveY: 100, moveSpeed: 1.2 },
      { x: 1500, y: 420, w: 130, h: 20, color: '#6a8aff', type: 'moving', moveX: 200, moveSpeed: 0.6 },
      { x: 2200, y: 200, w: 110, h: 20, color: '#6a8aff', type: 'moving', moveY: 150, moveSpeed: 1.0 },
    ],
    decorations: [
      // Stars in background
      ...Array.from({ length: 80 }, () => ({
        x: Math.random() * 3000 - 200,
        y: Math.random() * 600 - 200,
        size: Math.random() * 2 + 0.5,
        twinkle: Math.random() * Math.PI * 2,
        speed: 0.5 + Math.random() * 2
      }))
    ],
    spawnPoints: [
      { x: 100, y: 440 }, { x: 600, y: 440 }, { x: 1200, y: 440 },
      { x: 1800, y: 440 }, { x: 2400, y: 440 }, { x: 350, y: 120 },
      { x: 900, y: 80 }, { x: 1700, y: 220 }, { x: 2100, y: 280 }
    ]
  },

  rooftops: {
    name: 'City Rooftops',
    bg: ['#0a0a1a', '#1a1a2e'],
    deathY: 1200,
    gravity: 950,
    platforms: [
      // Buildings (wide platforms)
      { x: -100, y: 480, w: 400, h: 200, color: '#2a2a3a', type: 'solid' },
      { x: 400, y: 420, w: 300, h: 260, color: '#252535', type: 'solid' },
      { x: 800, y: 500, w: 350, h: 180, color: '#2a2a3a', type: 'solid' },
      { x: 1250, y: 380, w: 280, h: 300, color: '#222232', type: 'solid' },
      { x: 1650, y: 450, w: 350, h: 230, color: '#2a2a3a', type: 'solid' },
      { x: 2100, y: 400, w: 400, h: 280, color: '#252535', type: 'solid' },

      // AC units and ledges
      { x: 50, y: 420, w: 80, h: 60, color: '#3a3a4a', type: 'solid' },
      { x: 500, y: 360, w: 100, h: 60, color: '#3a3a4a', type: 'solid' },
      { x: 1300, y: 320, w: 90, h: 60, color: '#3a3a4a', type: 'solid' },
      { x: 2200, y: 340, w: 100, h: 60, color: '#3a3a4a', type: 'solid' },

      // Antenna platforms
      { x: 150, y: 300, w: 60, h: 15, color: '#4a4a5a', type: 'solid' },
      { x: 530, y: 240, w: 60, h: 15, color: '#4a4a5a', type: 'solid' },
      { x: 1350, y: 200, w: 70, h: 15, color: '#4a4a5a', type: 'solid' },
      { x: 2250, y: 220, w: 60, h: 15, color: '#4a4a5a', type: 'solid' },

      // Zipline platforms
      { x: 700, y: 300, w: 80, h: 15, color: '#5a5aff', type: 'moving', moveX: 200, moveSpeed: 1.5 },
      { x: 1550, y: 280, w: 80, h: 15, color: '#5a5aff', type: 'moving', moveX: 100, moveSpeed: 1.0 },
      { x: 1900, y: 320, w: 80, h: 15, color: '#5a5aff', type: 'moving', moveY: 80, moveSpeed: 0.8 },
    ],
    decorations: [
      ...Array.from({ length: 30 }, () => ({
        x: Math.random() * 3000 - 200,
        y: Math.random() * 300 - 100,
        size: Math.random() * 1.5 + 0.5,
        twinkle: Math.random() * Math.PI * 2,
        speed: 0.3 + Math.random() * 1.5
      }))
    ],
    spawnPoints: [
      { x: 100, y: 420 }, { x: 500, y: 360 }, { x: 900, y: 440 },
      { x: 1350, y: 320 }, { x: 1750, y: 390 }, { x: 2200, y: 340 },
      { x: 150, y: 240 }, { x: 530, y: 180 }, { x: 2250, y: 160 }
    ]
  },

  lava: {
    name: 'Lava Arena',
    bg: ['#1a0a00', '#2a1000'],
    deathY: 700,
    gravity: 850,
    platforms: [
      // Central arena
      { x: 600, y: 480, w: 500, h: 40, color: '#4a3a2a', type: 'solid' },
      { x: 1200, y: 480, w: 400, h: 40, color: '#4a3a2a', type: 'solid' },

      // Left side
      { x: 0, y: 500, w: 350, h: 40, color: '#4a3a2a', type: 'solid' },
      { x: -100, y: 350, w: 250, h: 25, color: '#5a4a3a', type: 'solid' },

      // Right side
      { x: 1800, y: 500, w: 350, h: 40, color: '#4a3a2a', type: 'solid' },
      { x: 2000, y: 350, w: 250, h: 25, color: '#5a4a3a', type: 'solid' },

      // Mid platforms
      { x: 300, y: 350, w: 200, h: 25, color: '#5a4a3a', type: 'solid' },
      { x: 850, y: 320, w: 250, h: 25, color: '#5a4a3a', type: 'solid' },
      { x: 1400, y: 350, w: 200, h: 25, color: '#5a4a3a', type: 'solid' },

      // High platforms
      { x: 500, y: 180, w: 180, h: 20, color: '#6a5a4a', type: 'solid' },
      { x: 950, y: 140, w: 200, h: 20, color: '#6a5a4a', type: 'solid' },
      { x: 1500, y: 180, w: 180, h: 20, color: '#6a5a4a', type: 'solid' },

      // Top
      { x: 750, y: 30, w: 150, h: 20, color: '#7a6a5a', type: 'solid' },

      // Moving lava platforms
      { x: 380, y: 480, w: 100, h: 25, color: '#ff6a00', type: 'moving', moveX: 150, moveSpeed: 1.5 },
      { x: 1100, y: 400, w: 80, h: 20, color: '#ff6a00', type: 'moving', moveY: 120, moveSpeed: 1.2 },
      { x: 1650, y: 480, w: 100, h: 25, color: '#ff6a00', type: 'moving', moveX: 120, moveSpeed: 1.8 },

      // Crumbling (visual type - acts as timed platform)
      { x: 200, y: 480, w: 80, h: 20, color: '#8a5a2a', type: 'crumble', crumbleTime: 1.0 },
      { x: 1700, y: 480, w: 80, h: 20, color: '#8a5a2a', type: 'crumble', crumbleTime: 1.0 },
    ],
    decorations: [],
    spawnPoints: [
      { x: 100, y: 440 }, { x: 700, y: 420 }, { x: 1300, y: 420 },
      { x: 1900, y: 440 }, { x: 850, y: 260 }, { x: 400, y: 290 },
      { x: 1500, y: 120 }, { x: 950, y: 80 }
    ]
  }
};

class GameMap {
  constructor(mapKey) {
    const def = MAPS[mapKey];
    this.name = def.name;
    this.bg = def.bg;
    this.deathY = def.deathY;
    this.gravity = def.gravity;
    this.decorations = def.decorations || [];
    this.spawnPoints = def.spawnPoints;
    this.mapKey = mapKey;

    // Deep clone platforms so moving platforms have state
    this.platforms = def.platforms.map(p => ({
      ...p,
      origX: p.x,
      origY: p.y,
      time: Math.random() * Math.PI * 2,
      crumbleTimer: p.crumbleTime || 0,
      crumbling: false,
      visible: true
    }));

    // Calculate bounds
    this.bounds = { left: -300, right: 2700, top: -200, bottom: this.deathY };

    // Lava animation
    this.lavaTime = 0;
  }

  getSpawnPoint() {
    return this.spawnPoints[Math.floor(Math.random() * this.spawnPoints.length)];
  }

  update(dt) {
    this.lavaTime += dt;

    for (const p of this.platforms) {
      if (p.type === 'moving') {
        p.time += p.moveSpeed * dt;
        if (p.moveX) p.x = p.origX + Math.sin(p.time) * p.moveX;
        if (p.moveY) p.y = p.origY + Math.sin(p.time) * p.moveY;
      }
      if (p.type === 'crumble' && p.crumbling) {
        p.crumbleTimer -= dt;
        if (p.crumbleTimer <= 0) {
          p.visible = false;
          // Respawn after 5 seconds
          setTimeout(() => {
            p.visible = true;
            p.crumbling = false;
            p.crumbleTimer = p.crumbleTime || 1.0;
          }, 5000);
        }
      }
    }
  }

  draw(ctx, camera, time) {
    // Background gradient
    const grad = ctx.createLinearGradient(0, 0, 0, ctx.canvas.height);
    grad.addColorStop(0, this.bg[0]);
    grad.addColorStop(1, this.bg[1]);
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, ctx.canvas.width, ctx.canvas.height);

    // Decorations (stars)
    for (const d of this.decorations) {
      const sx = (d.x - camera.x * 0.3) % (ctx.canvas.width + 400) - 200;
      const sy = (d.y - camera.y * 0.1);
      const alpha = 0.3 + Math.sin(time * d.speed + d.twinkle) * 0.4;
      ctx.globalAlpha = Math.max(0, alpha);
      ctx.fillStyle = '#ffffff';
      ctx.beginPath();
      ctx.arc(sx, sy, d.size, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalAlpha = 1;

    ctx.save();
    ctx.translate(-camera.x, -camera.y);

    // Draw platforms
    for (const p of this.platforms) {
      if (!p.visible) continue;

      ctx.save();
      if (p.type === 'crumble' && p.crumbling) {
        ctx.globalAlpha = p.crumbleTimer / (p.crumbleTime || 1);
        // Shake
        ctx.translate((Math.random() - 0.5) * 4, (Math.random() - 0.5) * 4);
      }

      // Platform shadow
      ctx.fillStyle = 'rgba(0,0,0,0.3)';
      ctx.fillRect(p.x + 4, p.y + 4, p.w, p.h);

      // Platform body
      ctx.fillStyle = p.color;
      ctx.fillRect(p.x, p.y, p.w, p.h);

      // Top highlight
      ctx.fillStyle = 'rgba(255,255,255,0.1)';
      ctx.fillRect(p.x, p.y, p.w, 3);

      // Moving platform glow
      if (p.type === 'moving') {
        ctx.shadowColor = p.color;
        ctx.shadowBlur = 10;
        ctx.fillStyle = 'rgba(100,138,255,0.15)';
        ctx.fillRect(p.x, p.y, p.w, p.h);
        ctx.shadowBlur = 0;
      }

      // Grass/detail on solid platforms
      if (p.type === 'solid' && p.h >= 25 && this.mapKey === 'islands') {
        ctx.fillStyle = '#3a6a4a';
        for (let gx = p.x; gx < p.x + p.w; gx += 12) {
          const gh = 4 + Math.sin(gx * 0.5) * 3;
          ctx.fillRect(gx, p.y - gh, 3, gh);
        }
      }

      ctx.restore();
    }

    // Lava (for lava map)
    if (this.mapKey === 'lava') {
      this.drawLava(ctx, time);
    }

    ctx.restore();
  }

  drawLava(ctx, time) {
    const y = this.deathY - 40;
    ctx.save();

    // Lava glow
    const glow = ctx.createLinearGradient(0, y - 80, 0, y);
    glow.addColorStop(0, 'rgba(255, 60, 0, 0)');
    glow.addColorStop(1, 'rgba(255, 60, 0, 0.3)');
    ctx.fillStyle = glow;
    ctx.fillRect(this.bounds.left, y - 80, this.bounds.right - this.bounds.left, 80);

    // Lava surface
    ctx.beginPath();
    ctx.moveTo(this.bounds.left, y);
    for (let x = this.bounds.left; x <= this.bounds.right; x += 10) {
      const wave = Math.sin(x * 0.02 + time * 2) * 8 + Math.sin(x * 0.05 + time * 3) * 4;
      ctx.lineTo(x, y + wave);
    }
    ctx.lineTo(this.bounds.right, this.deathY + 200);
    ctx.lineTo(this.bounds.left, this.deathY + 200);
    ctx.closePath();

    const lavaGrad = ctx.createLinearGradient(0, y, 0, y + 100);
    lavaGrad.addColorStop(0, '#ff4400');
    lavaGrad.addColorStop(0.3, '#ff2200');
    lavaGrad.addColorStop(1, '#aa0000');
    ctx.fillStyle = lavaGrad;
    ctx.fill();

    // Lava bright spots
    for (let i = 0; i < 15; i++) {
      const bx = this.bounds.left + ((time * 30 + i * 200) % (this.bounds.right - this.bounds.left));
      const by = y + 10 + Math.sin(time * 2 + i) * 15;
      ctx.beginPath();
      ctx.arc(bx, by, 5 + Math.sin(time * 3 + i * 2) * 3, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(255, 200, 0, 0.6)';
      ctx.fill();
    }

    ctx.restore();
  }

  drawMinimap(ctx, w, h, players, camera) {
    const scale = w / (this.bounds.right - this.bounds.left);
    const offsetX = -this.bounds.left * scale;
    const offsetY = -this.bounds.top * scale;

    ctx.fillStyle = 'rgba(0, 0, 0, 0.8)';
    ctx.fillRect(0, 0, w, h);

    // Platforms
    ctx.fillStyle = 'rgba(255, 255, 255, 0.2)';
    for (const p of this.platforms) {
      if (!p.visible) continue;
      ctx.fillRect(
        p.x * scale + offsetX,
        p.y * scale + offsetY,
        Math.max(p.w * scale, 2),
        Math.max(p.h * scale, 1)
      );
    }

    // Camera view
    ctx.strokeStyle = 'rgba(255, 255, 255, 0.15)';
    ctx.lineWidth = 1;
    ctx.strokeRect(
      camera.x * scale + offsetX,
      camera.y * scale + offsetY,
      camera.w * scale,
      camera.h * scale
    );

    // Players
    for (const p of players) {
      if (p.dead) continue;
      ctx.fillStyle = p.isPlayer ? '#00ff88' : (p.powerKey ? getPowerDef(p.powerKey).color : '#ff4444');
      const px = (p.x + p.w / 2) * scale + offsetX;
      const py = (p.y + p.h / 2) * scale + offsetY;
      ctx.fillRect(px - 2, py - 2, 4, 4);
    }
  }
}
