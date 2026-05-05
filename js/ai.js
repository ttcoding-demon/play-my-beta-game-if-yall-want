// ── AI Controller ──
class AIController {
  constructor(player) {
    this.player = player;
    this.target = null;
    this.state = 'roam';
    this.stateTimer = 0;
    this.thinkTimer = 0;
    this.jumpTimer = 0;
    this.difficulty = 0.3 + Math.random() * 0.7; // 0.3-1.0
    this.aggressiveness = 0.3 + Math.random() * 0.7;
    this.roamDir = Math.random() > 0.5 ? 1 : -1;
    this.stuckTimer = 0;
    this.lastX = 0;
    this.fleeHpThreshold = 20 + Math.random() * 20;
  }

  update(dt, game) {
    const p = this.player;
    if (p.dead || p.frozen) return;

    this.thinkTimer -= dt;
    this.jumpTimer -= dt;
    this.stateTimer -= dt;

    // Check if stuck
    if (Math.abs(p.x - this.lastX) < 2) {
      this.stuckTimer += dt;
    } else {
      this.stuckTimer = 0;
    }
    this.lastX = p.x;

    // State machine
    if (this.thinkTimer <= 0) {
      this.think(game);
      this.thinkTimer = 0.2 + Math.random() * 0.3;
    }

    this.execute(dt, game);
  }

  think(game) {
    const p = this.player;

    // Find nearest player
    let nearestDist = Infinity;
    let nearest = null;
    for (const other of game.allPlayers) {
      if (other === p || other.dead) continue;
      const dist = Math.abs(other.x - p.x) + Math.abs(other.y - p.y);
      if (dist < nearestDist) {
        nearestDist = dist;
        nearest = other;
      }
    }
    this.target = nearest;

    // State transitions
    if (p.hp < this.fleeHpThreshold && nearest && nearestDist < 200) {
      this.state = 'flee';
      this.stateTimer = 1 + Math.random();
    } else if (nearest && nearestDist < 300 * this.aggressiveness) {
      this.state = 'chase';
      this.stateTimer = 1 + Math.random() * 2;
    } else if (this.stuckTimer > 1.5) {
      this.state = 'unstuck';
      this.stateTimer = 0.5;
      this.stuckTimer = 0;
    } else if (this.stateTimer <= 0) {
      this.state = 'roam';
      this.stateTimer = 2 + Math.random() * 3;
      this.roamDir = Math.random() > 0.5 ? 1 : -1;
    }
  }

  execute(dt, game) {
    const p = this.player;
    const input = { left: false, right: false, jump: false, power: false, attack: false, dash: false };

    switch (this.state) {
      case 'roam':
        this.doRoam(input, game);
        break;
      case 'chase':
        this.doChase(input, game);
        break;
      case 'flee':
        this.doFlee(input, game);
        break;
      case 'unstuck':
        this.doUnstuck(input, game);
        break;
    }

    // Apply input
    const speed = p.moveSpeed * p.speedMultiplier;
    const control = p.grounded ? 1 : p.airControl;

    if (input.left) {
      p.vx -= speed * control * dt * 10;
      p.facing = -1;
    }
    if (input.right) {
      p.vx += speed * control * dt * 10;
      p.facing = 1;
    }
    if (input.jump && p.grounded && this.jumpTimer <= 0) {
      p.vy = p.jumpForce;
      p.grounded = false;
      this.jumpTimer = 0.3;
      game.particles.burst(p.x + p.w / 2, p.y + p.h, 4, '#ffffff', { speed: 60, life: 0.2, size: 2 });
    }
    if (input.power) p.usePower(game);
    if (input.attack) p.attack(game);
    if (input.dash) p.dash();
  }

  doRoam(input, game) {
    const p = this.player;
    if (this.roamDir > 0) input.right = true;
    else input.left = true;

    // Edge detection - jump or turn
    if (p.grounded) {
      const aheadX = p.x + this.roamDir * 60;
      let hasGround = false;
      for (const plat of game.map.platforms) {
        if (!plat.visible) continue;
        if (aheadX > plat.x && aheadX < plat.x + plat.w &&
            Math.abs(p.y + p.h - plat.y) < 20) {
          hasGround = true;
          break;
        }
      }
      if (!hasGround) {
        this.roamDir *= -1;
        if (Math.random() < 0.3) input.jump = true;
      }
    }

    // Random jumps to reach higher platforms
    if (Math.random() < 0.02 * this.difficulty) input.jump = true;

    // Map boundary turn
    if (p.x < game.map.bounds.left + 50) { this.roamDir = 1; input.right = true; input.left = false; }
    if (p.x > game.map.bounds.right - 50) { this.roamDir = -1; input.left = true; input.right = false; }
  }

  doChase(input, game) {
    if (!this.target || this.target.dead) {
      this.state = 'roam';
      return;
    }

    const p = this.player;
    const t = this.target;
    const dx = t.x - p.x;
    const dy = t.y - p.y;
    const dist = Math.sqrt(dx * dx + dy * dy);

    // Move toward target
    if (dx > 20) { input.right = true; p.facing = 1; }
    else if (dx < -20) { input.left = true; p.facing = -1; }

    // Jump if target is above
    if (dy < -40 && p.grounded) input.jump = true;

    // Jump gaps
    if (p.grounded) {
      const aheadX = p.x + (dx > 0 ? 1 : -1) * 60;
      let hasGround = false;
      for (const plat of game.map.platforms) {
        if (!plat.visible) continue;
        if (aheadX > plat.x && aheadX < plat.x + plat.w &&
            Math.abs(p.y + p.h - plat.y) < 30) {
          hasGround = true;
          break;
        }
      }
      if (!hasGround && dist < 200) input.jump = true;
    }

    // Attack when close
    if (dist < 55) {
      input.attack = true;
    }

    // Use power strategically
    if (p.cooldownTimer <= 0 && p.powerKey) {
      const power = getPowerDef(p.powerKey);
      if (p.powerKey === 'explosion' && dist < 130) input.power = true;
      else if (p.powerKey === 'freeze' && dist < 150) input.power = true;
      else if (p.powerKey === 'pull' && dist < 220 && dist > 80) input.power = true;
      else if (p.powerKey === 'speed' && dist > 100 && dist < 400) input.power = true;
      else if (p.powerKey === 'invisibility' && dist < 250) input.power = true;
      else if (p.powerKey === 'teleport' && dist > 150 && dist < 350) {
        p.facing = dx > 0 ? 1 : -1;
        input.power = true;
      }
    }

    // Dash to close distance
    if (dist > 100 && dist < 250 && p.dashCooldown <= 0 && Math.random() < 0.3 * this.difficulty) {
      p.facing = dx > 0 ? 1 : -1;
      input.dash = true;
    }
  }

  doFlee(input, game) {
    if (!this.target) { this.state = 'roam'; return; }

    const p = this.player;
    const dx = this.target.x - p.x;

    // Run away
    if (dx > 0) input.left = true;
    else input.right = true;

    // Jump to escape
    if (p.grounded && Math.random() < 0.1) input.jump = true;

    // Use defensive powers
    if (p.cooldownTimer <= 0 && p.powerKey) {
      if (p.powerKey === 'invisibility') input.power = true;
      if (p.powerKey === 'teleport') {
        p.facing = dx > 0 ? -1 : 1;
        input.power = true;
      }
      if (p.powerKey === 'speed') input.power = true;
    }

    // Dash away
    if (p.dashCooldown <= 0 && Math.abs(dx) < 150) {
      p.facing = dx > 0 ? -1 : 1;
      input.dash = true;
    }
  }

  doUnstuck(input, game) {
    input.jump = true;
    if (Math.random() > 0.5) input.right = true;
    else input.left = true;
    this.roamDir *= -1;
  }
}
