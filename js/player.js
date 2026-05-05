// ── Player Entity ──
const BOT_NAMES = [
  'Blaze', 'Shadow', 'Frost', 'Viper', 'Turbo', 'Glitch', 'Storm', 'Phantom',
  'Cipher', 'Nova', 'Spike', 'Drift', 'Volt', 'Rogue', 'Apex', 'Zero',
  'Flash', 'Chaos', 'Neon', 'Pixel'
];

const PLAYER_COLORS = [
  '#ff4466', '#44aaff', '#44ff88', '#ffaa44', '#ff44ff',
  '#44ffff', '#ffff44', '#ff8844', '#8844ff', '#ff4444',
  '#44ff44', '#4488ff', '#ff88ff', '#88ffff', '#ffff88'
];

class Player {
  constructor(x, y, name, colorIndex, isPlayer = false) {
    this.x = x;
    this.y = y;
    this.w = 28;
    this.h = 40;
    this.vx = 0;
    this.vy = 0;
    this.name = name;
    this.color = PLAYER_COLORS[colorIndex % PLAYER_COLORS.length];
    this.isPlayer = isPlayer;
    this.facing = 1;

    // Stats
    this.hp = 100;
    this.maxHp = 100;
    this.steals = 0;
    this.kills = 0;
    this.deaths = 0;
    this.aliveTime = 0;

    // Power
    this.powerKey = null;
    this.cooldownTimer = 0;
    this.powerActive = false;
    this.powerTimer = 0;
    this.speedMultiplier = 1;
    this.opacity = 1;

    // State
    this.dead = false;
    this.grounded = false;
    this.frozen = false;
    this.frozenTimer = 0;
    this.attackCooldown = 0;
    this.invulnerable = 0;
    this.dashCooldown = 0;

    // Visual
    this.anim = { walkFrame: 0, bobPhase: Math.random() * Math.PI * 2 };
    this.trail = [];

    // Movement
    this.moveSpeed = 320;
    this.jumpForce = -420;
    this.airControl = 0.7;
  }

  assignPower(key) {
    // Deactivate old power
    if (this.powerKey) {
      const oldPower = getPowerDef(this.powerKey);
      if (oldPower.deactivate) oldPower.deactivate(this);
    }
    this.powerKey = key;
    this.cooldownTimer = 0;
    this.powerActive = false;
    this.powerTimer = 0;
    this.speedMultiplier = 1;
    this.opacity = 1;
  }

  usePower(game) {
    if (!this.powerKey || this.cooldownTimer > 0 || this.frozen || this.dead) return;
    const power = getPowerDef(this.powerKey);
    power.activate(this, game);
    this.cooldownTimer = power.cooldown;
  }

  attack(game) {
    if (this.attackCooldown > 0 || this.frozen || this.dead) return;
    this.attackCooldown = 0.5;

    const cx = this.x + this.w / 2 + this.facing * 25;
    const cy = this.y + this.h / 2;
    const attackRange = 50;

    AudioEngine.play('hit');
    game.particles.burst(cx, cy, 8, this.color, { speed: 150, life: 0.3, size: 3 });

    let hit = false;
    for (const other of game.allPlayers) {
      if (other === this || other.dead || other.invulnerable > 0) continue;
      const dx = (other.x + other.w / 2) - cx;
      const dy = (other.y + other.h / 2) - cy;
      const dist = Math.sqrt(dx * dx + dy * dy);
      if (dist < attackRange) {
        // Knockback
        const angle = Math.atan2(dy, dx);
        other.vx += Math.cos(angle) * 350;
        other.vy += Math.sin(angle) * 200 - 150;
        other.takeDamage(25, this, game);
        hit = true;

        // Steal power
        if (other.powerKey && other.powerKey !== this.powerKey) {
          const stolenPower = other.powerKey;
          const oldPower = this.powerKey;
          this.assignPower(stolenPower);
          other.assignPower(oldPower || getRandomPower());
          this.steals++;
          AudioEngine.play('steal');
          game.addKillFeedEntry(this.name, other.name, getPowerDef(stolenPower).name, 'steal');
          game.particles.burst(
            this.x + this.w / 2, this.y + this.h / 2,
            20, getPowerDef(stolenPower).color,
            { speed: 200, glow: true, life: 0.6, shape: 'star' }
          );
          game.screenShake(5, 0.15);
        }
      }
    }
    return hit;
  }

  dash() {
    if (this.dashCooldown > 0 || this.frozen || this.dead) return;
    this.dashCooldown = 1.5;
    this.vx += this.facing * 500;
    this.vy = Math.min(this.vy, -100);
  }

  takeDamage(amount, attacker, game) {
    if (this.invulnerable > 0 || this.dead) return;
    this.hp -= amount;
    game.particles.burst(this.x + this.w / 2, this.y + this.h / 2, 8, '#ff0000', { speed: 150, life: 0.3 });

    if (this.hp <= 0) {
      this.die(attacker, game);
    }
  }

  die(killer, game) {
    this.dead = true;
    AudioEngine.play('death');
    game.particles.burst(this.x + this.w / 2, this.y + this.h / 2, 30, this.color, {
      speed: 300, glow: true, life: 0.8, shape: 'square', gravity: 400
    });
    game.particles.burst(this.x + this.w / 2, this.y + this.h / 2, 15, '#ffffff', {
      speed: 200, life: 0.5
    });
    game.screenShake(10, 0.25);

    if (killer && killer !== this) {
      killer.kills++;
      game.addKillFeedEntry(killer.name, this.name, null, 'kill');
    }

    // Respawn after delay
    setTimeout(() => this.respawn(game), 3000);

    if (this.isPlayer) {
      game.showDeathScreen(killer ? killer.name : 'the void');
    }
  }

  respawn(game) {
    const sp = game.map.getSpawnPoint();
    this.x = sp.x;
    this.y = sp.y;
    this.vx = 0;
    this.vy = 0;
    this.hp = this.maxHp;
    this.dead = false;
    this.frozen = false;
    this.frozenTimer = 0;
    this.invulnerable = 2;
    this.assignPower(getRandomPower());
    this.speedMultiplier = 1;
    this.opacity = 1;
    AudioEngine.play('spawn');
    game.particles.ring(this.x + this.w / 2, this.y + this.h / 2, 40, 16, '#ffffff', { speed: 200, life: 0.5 });

    if (this.isPlayer) {
      game.hideDeathScreen();
    }
  }

  freeze(duration) {
    this.frozen = true;
    this.frozenTimer = duration;
    this.vx = 0;
  }

  update(dt, game, input = null) {
    if (this.dead) return;

    // Timers
    this.aliveTime += dt;
    if (this.invulnerable > 0) this.invulnerable -= dt;
    if (this.attackCooldown > 0) this.attackCooldown -= dt;
    if (this.dashCooldown > 0) this.dashCooldown -= dt;
    if (this.cooldownTimer > 0) this.cooldownTimer -= dt;

    // Frozen
    if (this.frozen) {
      this.frozenTimer -= dt;
      if (this.frozenTimer <= 0) {
        this.frozen = false;
      }
      return; // Can't move while frozen
    }

    // Power update
    if (this.powerKey) {
      getPowerDef(this.powerKey).update(this, game, dt);
    }

    // Player input
    if (this.isPlayer && input) {
      const speed = this.moveSpeed * this.speedMultiplier;
      const control = this.grounded ? 1 : this.airControl;

      if (input.left) {
        this.vx -= speed * control * dt * 10;
        this.facing = -1;
      }
      if (input.right) {
        this.vx += speed * control * dt * 10;
        this.facing = 1;
      }
      if (input.jump && this.grounded) {
        this.vy = this.jumpForce;
        this.grounded = false;
        game.particles.burst(this.x + this.w / 2, this.y + this.h, 6, '#ffffff', { speed: 80, life: 0.2, size: 2, gravity: 100 });
      }
      if (input.power) {
        this.usePower(game);
        input.power = false;
      }
      if (input.attack) {
        this.attack(game);
        input.attack = false;
      }
      if (input.dash) {
        this.dash();
        input.dash = false;
      }
    }

    // Physics
    this.vy += game.map.gravity * dt;
    this.vx *= 0.88; // Friction

    // Speed cap
    this.vx = Math.max(-800, Math.min(800, this.vx));
    this.vy = Math.max(-800, Math.min(800, this.vy));

    this.x += this.vx * dt;
    this.y += this.vy * dt;

    // Platform collisions
    this.grounded = false;
    for (const p of game.map.platforms) {
      if (!p.visible) continue;
      if (this.x + this.w > p.x && this.x < p.x + p.w &&
          this.y + this.h > p.y && this.y + this.h < p.y + p.h + 20 &&
          this.vy >= 0) {
        this.y = p.y - this.h;
        this.vy = 0;
        this.grounded = true;

        // Moving platform carry
        if (p.type === 'moving') {
          if (p.moveX) this.x += Math.cos(p.time) * p.moveX * p.moveSpeed * dt;
        }

        // Crumble trigger
        if (p.type === 'crumble' && !p.crumbling) {
          p.crumbling = true;
        }
      }
    }

    // Side collisions with platforms
    for (const p of game.map.platforms) {
      if (!p.visible || p.h < 30) continue; // Skip thin platforms for side collision
      if (this.y + this.h > p.y + 10 && this.y < p.y + p.h - 5) {
        // Left side
        if (this.x + this.w > p.x && this.x + this.w < p.x + 15 && this.vx > 0) {
          this.x = p.x - this.w;
          this.vx = 0;
        }
        // Right side
        if (this.x < p.x + p.w && this.x > p.x + p.w - 15 && this.vx < 0) {
          this.x = p.x + p.w;
          this.vx = 0;
        }
      }
      // Bottom collision
      if (this.x + this.w > p.x + 5 && this.x < p.x + p.w - 5 &&
          this.y < p.y + p.h && this.y > p.y + p.h - 15 && this.vy < 0) {
        if (p.h >= 30) {
          this.y = p.y + p.h;
          this.vy = 0;
        }
      }
    }

    // Fall death
    if (this.y > game.map.deathY) {
      this.die(null, game);
    }

    // Map boundaries
    if (this.x < game.map.bounds.left) {
      this.x = game.map.bounds.left;
      this.vx = 0;
    }
    if (this.x + this.w > game.map.bounds.right) {
      this.x = game.map.bounds.right - this.w;
      this.vx = 0;
    }

    // Animation
    if (Math.abs(this.vx) > 20) {
      this.anim.walkFrame += Math.abs(this.vx) * dt * 0.05;
    }
    this.anim.bobPhase += dt * 3;

    // Trail
    if (this.speedMultiplier > 1.5 || this.powerActive) {
      this.trail.push({ x: this.x + this.w / 2, y: this.y + this.h / 2, life: 0.3 });
    }
    for (let i = this.trail.length - 1; i >= 0; i--) {
      this.trail[i].life -= dt;
      if (this.trail[i].life <= 0) this.trail.splice(i, 1);
    }
  }

  draw(ctx, time) {
    if (this.dead) return;

    ctx.save();
    ctx.globalAlpha = this.opacity;

    // Invulnerability flash
    if (this.invulnerable > 0 && Math.sin(time * 20) > 0) {
      ctx.globalAlpha *= 0.4;
    }

    // Trail
    for (const t of this.trail) {
      const alpha = t.life / 0.3;
      ctx.globalAlpha = alpha * 0.3 * this.opacity;
      ctx.fillStyle = this.powerKey ? getPowerDef(this.powerKey).color : this.color;
      ctx.fillRect(t.x - this.w / 4, t.y - this.h / 4, this.w / 2, this.h / 2);
    }
    ctx.globalAlpha = this.opacity;
    if (this.invulnerable > 0 && Math.sin(time * 20) > 0) ctx.globalAlpha *= 0.4;

    const cx = this.x + this.w / 2;
    const cy = this.y + this.h / 2;
    const bob = this.grounded ? Math.sin(this.anim.bobPhase) * 2 : 0;

    // Frozen effect
    if (this.frozen) {
      ctx.fillStyle = 'rgba(0, 200, 255, 0.3)';
      ctx.fillRect(this.x - 4, this.y - 4, this.w + 8, this.h + 8);
      ctx.strokeStyle = '#00ddff';
      ctx.lineWidth = 2;
      ctx.strokeRect(this.x - 4, this.y - 4, this.w + 8, this.h + 8);
    }

    // Power aura
    if (this.powerKey && !this.frozen) {
      const pc = getPowerDef(this.powerKey).color;
      ctx.shadowColor = pc;
      ctx.shadowBlur = 15 + Math.sin(time * 4) * 5;
    }

    // Body
    ctx.fillStyle = this.color;
    const bodyW = this.w;
    const bodyH = this.h * 0.6;
    const bodyY = this.y + this.h * 0.35 + bob;
    roundRect(ctx, this.x, bodyY, bodyW, bodyH, 6);
    ctx.fill();

    // Head
    ctx.shadowBlur = 0;
    const headR = this.w * 0.45;
    const headY = this.y + headR + bob;
    ctx.beginPath();
    ctx.arc(cx, headY, headR, 0, Math.PI * 2);
    ctx.fillStyle = this.color;
    ctx.fill();

    // Eyes
    const eyeOffX = this.facing * 4;
    ctx.fillStyle = '#ffffff';
    ctx.beginPath();
    ctx.arc(cx + eyeOffX - 4, headY - 2, 4, 0, Math.PI * 2);
    ctx.arc(cx + eyeOffX + 4, headY - 2, 4, 0, Math.PI * 2);
    ctx.fill();

    // Pupils
    ctx.fillStyle = '#111';
    ctx.beginPath();
    ctx.arc(cx + eyeOffX - 4 + this.facing * 1.5, headY - 2, 2, 0, Math.PI * 2);
    ctx.arc(cx + eyeOffX + 4 + this.facing * 1.5, headY - 2, 2, 0, Math.PI * 2);
    ctx.fill();

    // Legs (walk animation)
    ctx.fillStyle = this.color;
    const legPhase = this.anim.walkFrame;
    if (Math.abs(this.vx) > 20 && this.grounded) {
      const legSwing = Math.sin(legPhase) * 6;
      ctx.fillRect(cx - 8 + legSwing, bodyY + bodyH - 2, 6, 10);
      ctx.fillRect(cx + 2 - legSwing, bodyY + bodyH - 2, 6, 10);
    } else {
      ctx.fillRect(cx - 8, bodyY + bodyH - 2, 6, 8);
      ctx.fillRect(cx + 2, bodyY + bodyH - 2, 6, 8);
    }

    // Power icon above head
    if (this.powerKey) {
      ctx.font = '16px serif';
      ctx.textAlign = 'center';
      ctx.fillText(getPowerDef(this.powerKey).icon, cx, this.y - 8 + bob);
    }

    // Name
    ctx.font = 'bold 11px Rajdhani, sans-serif';
    ctx.textAlign = 'center';
    ctx.fillStyle = 'rgba(255,255,255,0.8)';
    ctx.fillText(this.name, cx, this.y - 18 + bob);

    // HP bar
    if (this.hp < this.maxHp) {
      const barW = 36;
      const barH = 4;
      const barX = cx - barW / 2;
      const barY = this.y - 26 + bob;
      ctx.fillStyle = 'rgba(0,0,0,0.5)';
      ctx.fillRect(barX, barY, barW, barH);
      const hpRatio = this.hp / this.maxHp;
      ctx.fillStyle = hpRatio > 0.5 ? '#44ff44' : hpRatio > 0.25 ? '#ffaa00' : '#ff4444';
      ctx.fillRect(barX, barY, barW * hpRatio, barH);
    }

    ctx.restore();
  }
}

function roundRect(ctx, x, y, w, h, r) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.lineTo(x + w - r, y);
  ctx.quadraticCurveTo(x + w, y, x + w, y + r);
  ctx.lineTo(x + w, y + h - r);
  ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  ctx.lineTo(x + r, y + h);
  ctx.quadraticCurveTo(x, y + h, x, y + h - r);
  ctx.lineTo(x, y + r);
  ctx.quadraticCurveTo(x, y, x + r, y);
  ctx.closePath();
}
