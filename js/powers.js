// ── Power Definitions ──
const POWERS = {
  speed: {
    name: 'Super Speed',
    icon: '\u26A1',
    color: '#ffdd00',
    cooldown: 4,
    duration: 3,
    description: 'Move at 2x speed',
    activate(player, game) {
      player.speedMultiplier = 2.2;
      player.powerActive = true;
      player.powerTimer = this.duration;
      AudioEngine.play('powerUse');
      game.particles.trail(player.x, player.y + player.h / 2, this.color, { life: 0.5 });
    },
    update(player, game, dt) {
      if (player.powerActive) {
        game.particles.trail(player.x + player.w / 2, player.y + player.h, this.color, { size: 4 });
        player.powerTimer -= dt;
        if (player.powerTimer <= 0) {
          player.speedMultiplier = 1;
          player.powerActive = false;
        }
      }
    },
    deactivate(player) {
      player.speedMultiplier = 1;
      player.powerActive = false;
    }
  },

  invisibility: {
    name: 'Invisibility',
    icon: '\uD83D\uDC7B',
    color: '#aaccff',
    cooldown: 6,
    duration: 4,
    description: 'Become nearly invisible',
    activate(player, game) {
      player.opacity = 0.15;
      player.powerActive = true;
      player.powerTimer = this.duration;
      AudioEngine.play('powerUse');
      game.particles.ring(player.x + player.w / 2, player.y + player.h / 2, 30, 12, this.color);
    },
    update(player, game, dt) {
      if (player.powerActive) {
        player.powerTimer -= dt;
        if (player.powerTimer <= 0) {
          player.opacity = 1;
          player.powerActive = false;
        }
      }
    },
    deactivate(player) {
      player.opacity = 1;
      player.powerActive = false;
    }
  },

  explosion: {
    name: 'Explosion Punch',
    icon: '\uD83D\uDCA5',
    color: '#ff4400',
    cooldown: 5,
    duration: 0,
    radius: 120,
    knockback: 600,
    damage: 35,
    description: 'AOE knockback explosion',
    activate(player, game) {
      const cx = player.x + player.w / 2;
      const cy = player.y + player.h / 2;
      AudioEngine.play('explosion');
      game.particles.burst(cx, cy, 40, this.color, { speed: 350, glow: true, life: 0.6 });
      game.particles.burst(cx, cy, 20, '#ffaa00', { speed: 200, glow: true, life: 0.8, shape: 'star' });
      game.particles.ring(cx, cy, this.radius, 24, '#ff6600', { speed: 200, life: 0.5, size: 5 });
      game.screenShake(12, 0.3);

      for (const other of game.allPlayers) {
        if (other === player || other.dead) continue;
        const dx = (other.x + other.w / 2) - cx;
        const dy = (other.y + other.h / 2) - cy;
        const dist = Math.sqrt(dx * dx + dy * dy);
        if (dist < this.radius) {
          const force = this.knockback * (1 - dist / this.radius);
          const angle = Math.atan2(dy, dx);
          other.vx += Math.cos(angle) * force;
          other.vy += Math.sin(angle) * force - 200;
          other.takeDamage(this.damage, player, game);
        }
      }
    },
    update() {},
    deactivate() {}
  },

  pull: {
    name: 'Gravity Pull',
    icon: '\uD83E\uDDF2',
    color: '#aa00ff',
    cooldown: 5,
    duration: 2,
    radius: 200,
    pullForce: 400,
    description: 'Pull nearby players toward you',
    activate(player, game) {
      player.powerActive = true;
      player.powerTimer = this.duration;
      AudioEngine.play('pull');
      const cx = player.x + player.w / 2;
      const cy = player.y + player.h / 2;
      game.particles.ring(cx, cy, this.radius, 20, this.color, { speed: -80, life: 0.8, size: 4 });
    },
    update(player, game, dt) {
      if (!player.powerActive) return;
      const cx = player.x + player.w / 2;
      const cy = player.y + player.h / 2;
      player.powerTimer -= dt;

      for (const other of game.allPlayers) {
        if (other === player || other.dead) continue;
        const dx = cx - (other.x + other.w / 2);
        const dy = cy - (other.y + other.h / 2);
        const dist = Math.sqrt(dx * dx + dy * dy);
        if (dist < this.radius && dist > 10) {
          const force = this.pullForce * (1 - dist / this.radius) * dt;
          other.vx += (dx / dist) * force;
          other.vy += (dy / dist) * force;
          game.particles.trail(other.x + other.w / 2, other.y + other.h / 2, this.color);
        }
      }

      if (player.powerTimer <= 0) player.powerActive = false;
    },
    deactivate(player) { player.powerActive = false; }
  },

  freeze: {
    name: 'Freeze Blast',
    icon: '\u2744\uFE0F',
    color: '#00ddff',
    cooldown: 7,
    duration: 2.5,
    radius: 140,
    description: 'Freeze nearby players',
    activate(player, game) {
      const cx = player.x + player.w / 2;
      const cy = player.y + player.h / 2;
      AudioEngine.play('freeze');
      game.particles.burst(cx, cy, 30, this.color, { speed: 250, glow: true, life: 0.8 });
      game.particles.burst(cx, cy, 15, '#ffffff', { speed: 150, life: 0.6, shape: 'star' });
      game.particles.ring(cx, cy, this.radius, 20, this.color, { speed: 150, life: 0.6, size: 4 });
      game.screenShake(6, 0.2);

      for (const other of game.allPlayers) {
        if (other === player || other.dead) continue;
        const dx = (other.x + other.w / 2) - cx;
        const dy = (other.y + other.h / 2) - cy;
        const dist = Math.sqrt(dx * dx + dy * dy);
        if (dist < this.radius) {
          other.freeze(this.duration);
          game.particles.burst(other.x + other.w / 2, other.y + other.h / 2, 10, this.color, { speed: 100, life: 0.5 });
        }
      }
    },
    update() {},
    deactivate() {}
  },

  teleport: {
    name: 'Teleport Dash',
    icon: '\uD83D\uDEF8',
    color: '#00ffaa',
    cooldown: 3,
    distance: 250,
    description: 'Teleport forward instantly',
    activate(player, game) {
      const ox = player.x;
      const oy = player.y;
      const dir = player.facing;
      player.x += dir * this.distance;
      AudioEngine.play('teleport');

      // Trail between old and new position
      const steps = 15;
      for (let i = 0; i < steps; i++) {
        const t = i / steps;
        game.particles.add(new Particle(
          ox + (player.x - ox) * t + player.w / 2,
          oy + (player.y - oy) * t + player.h / 2,
          (Math.random() - 0.5) * 60,
          (Math.random() - 0.5) * 60,
          this.color,
          0.4 + Math.random() * 0.3,
          3 + Math.random() * 3,
          { gravity: 0, glow: true, friction: 0.95 }
        ));
      }
      game.particles.ring(player.x + player.w / 2, player.y + player.h / 2, 20, 12, this.color, { speed: 150, life: 0.3 });
    },
    update() {},
    deactivate() {}
  }
};

const POWER_KEYS = Object.keys(POWERS);

function getRandomPower() {
  return POWER_KEYS[Math.floor(Math.random() * POWER_KEYS.length)];
}

function getPowerDef(key) {
  return POWERS[key];
}
