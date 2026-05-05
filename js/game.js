// ── Main Game Engine ──
class Game {
  constructor() {
    this.canvas = document.getElementById('gameCanvas');
    this.ctx = this.canvas.getContext('2d');
    this.ui = new UIManager();
    this.particles = new ParticleSystem();
    this.minimapCtx = document.getElementById('minimap').getContext('2d');

    // State
    this.running = false;
    this.time = 0;
    this.gameMode = 'ffa';
    this.selectedMap = 'islands';
    this.map = null;
    this.player = null;
    this.bots = [];
    this.allPlayers = [];
    this.aiControllers = [];

    // Camera
    this.camera = { x: 0, y: 0, w: 0, h: 0 };
    this.cameraSmooth = 0.08;

    // Screen shake
    this.shakeAmount = 0;
    this.shakeDecay = 0;

    // Random events
    this.eventTimer = 30 + Math.random() * 30;
    this.currentEvent = null;
    this.eventDuration = 0;
    this.originalGravity = 0;

    // Game mode timers
    this.gameTimer = 0;
    this.maxGameTime = 180; // 3 minutes for FFA
    this.lastStandEliminated = 0;

    // Input
    this.input = {
      left: false, right: false, jump: false,
      power: false, attack: false, dash: false
    };

    this.resize();
    this.setupEvents();
    this.setupMenu();
  }

  resize() {
    this.canvas.width = window.innerWidth;
    this.canvas.height = window.innerHeight;
    this.camera.w = this.canvas.width;
    this.camera.h = this.canvas.height;
  }

  setupEvents() {
    window.addEventListener('resize', () => this.resize());

    window.addEventListener('keydown', (e) => {
      AudioEngine.ensure();
      switch (e.code) {
        case 'KeyA': case 'ArrowLeft': this.input.left = true; break;
        case 'KeyD': case 'ArrowRight': this.input.right = true; break;
        case 'KeyW': case 'ArrowUp': this.input.jump = true; break;
        case 'Space': e.preventDefault(); this.input.power = true; break;
        case 'ShiftLeft': case 'ShiftRight': this.input.attack = true; break;
        case 'KeyE': this.input.dash = true; break;
      }
    });

    window.addEventListener('keyup', (e) => {
      switch (e.code) {
        case 'KeyA': case 'ArrowLeft': this.input.left = false; break;
        case 'KeyD': case 'ArrowRight': this.input.right = false; break;
        case 'KeyW': case 'ArrowUp': this.input.jump = false; break;
      }
    });
  }

  setupMenu() {
    document.getElementById('btn-ffa').addEventListener('click', () => this.startGame('ffa'));
    document.getElementById('btn-last-stand').addEventListener('click', () => this.startGame('lastStand'));
    document.getElementById('btn-boss').addEventListener('click', () => this.startGame('boss'));
    document.getElementById('btn-play-again').addEventListener('click', () => {
      this.ui.hideGameOver();
      this.startGame(this.gameMode);
    });
    document.getElementById('btn-main-menu').addEventListener('click', () => {
      this.ui.hideGameOver();
      this.running = false;
      this.ui.hideHUD();
      this.ui.showMenu();
    });

    document.querySelectorAll('.map-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        document.querySelectorAll('.map-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        this.selectedMap = btn.dataset.map;
      });
    });
  }

  startGame(mode) {
    AudioEngine.ensure();
    this.gameMode = mode;
    this.map = new GameMap(this.selectedMap);
    this.originalGravity = this.map.gravity;
    this.time = 0;
    this.gameTimer = 0;
    this.currentEvent = null;
    this.eventTimer = 20 + Math.random() * 20;
    this.particles = new ParticleSystem();

    // Create player
    const sp = this.map.getSpawnPoint();
    this.player = new Player(sp.x, sp.y, 'YOU', 0, true);
    this.player.assignPower(getRandomPower());

    // Create bots
    const botCount = mode === 'boss' ? 10 : 8;
    this.bots = [];
    this.aiControllers = [];

    for (let i = 0; i < botCount; i++) {
      const bsp = this.map.getSpawnPoint();
      const bot = new Player(bsp.x, bsp.y, BOT_NAMES[i], i + 1);
      bot.assignPower(getRandomPower());

      if (mode === 'boss' && i === 0) {
        // First bot is the boss
        bot.name = 'BOSS';
        bot.maxHp = 300;
        bot.hp = 300;
        bot.w = 40;
        bot.h = 56;
        bot.color = '#ff0044';
      }

      this.bots.push(bot);
      this.aiControllers.push(new AIController(bot));
    }

    this.allPlayers = [this.player, ...this.bots];

    // Set game time based on mode
    if (mode === 'ffa') this.maxGameTime = 180;
    else if (mode === 'lastStand') this.maxGameTime = 300;
    else if (mode === 'boss') this.maxGameTime = 120;

    this.ui.hideMenu();
    this.ui.hideGameOver();
    this.ui.showHUD();
    this.running = true;

    // Show mode banner
    const modeNames = { ffa: 'FREE FOR ALL', lastStand: 'LAST PLAYER STANDING', boss: 'BOSS MODE' };
    this.ui.showEventBanner(modeNames[mode], '#ff0080');
    AudioEngine.play('event');

    if (!this._loopStarted) {
      this._loopStarted = true;
      this.loop(performance.now());
    }
  }

  loop(timestamp) {
    requestAnimationFrame((t) => this.loop(t));
    if (!this.running) return;

    const dt = Math.min((timestamp - (this._lastTime || timestamp)) / 1000, 0.05);
    this._lastTime = timestamp;
    this.time += dt;
    this.gameTimer += dt;

    this.update(dt);
    this.draw();
  }

  update(dt) {
    // Update map
    this.map.update(dt);

    // Update player
    this.player.update(dt, this, this.input);

    // Update bots
    for (let i = 0; i < this.bots.length; i++) {
      this.aiControllers[i].update(dt, this);
      this.bots[i].update(dt, this);
    }

    // Update particles
    this.particles.update(dt);

    // Camera follow player
    if (!this.player.dead) {
      const targetX = this.player.x + this.player.w / 2 - this.camera.w / 2;
      const targetY = this.player.y + this.player.h / 2 - this.camera.h / 2 - 50;
      this.camera.x += (targetX - this.camera.x) * this.cameraSmooth * (dt * 60);
      this.camera.y += (targetY - this.camera.y) * this.cameraSmooth * (dt * 60);
    }

    // Clamp camera
    this.camera.x = Math.max(this.map.bounds.left - 100, Math.min(this.map.bounds.right - this.camera.w + 100, this.camera.x));
    this.camera.y = Math.max(this.map.bounds.top - 200, Math.min(this.map.bounds.bottom - this.camera.h + 200, this.camera.y));

    // Screen shake
    if (this.shakeAmount > 0) {
      this.shakeAmount *= (1 - this.shakeDecay * dt * 60);
      if (this.shakeAmount < 0.1) this.shakeAmount = 0;
    }

    // Random events
    this.updateEvents(dt);

    // UI
    this.ui.updatePower(this.player);
    this.ui.updateStats(this.player);

    // Leaderboard update every 0.5s
    if (Math.floor(this.time * 2) !== Math.floor((this.time - dt) * 2)) {
      this.ui.updateLeaderboard(this.allPlayers);
    }

    // Game mode logic
    this.updateGameMode(dt);
  }

  updateGameMode(dt) {
    // Time's up
    if (this.gameTimer >= this.maxGameTime) {
      this.endGame();
      return;
    }

    // Last stand - check winner
    if (this.gameMode === 'lastStand') {
      const alive = this.allPlayers.filter(p => !p.dead);
      if (alive.length <= 1) {
        setTimeout(() => this.endGame(), 2000);
      }

      // Show countdown when few players remain
      if (alive.length <= 3 && alive.length > 1) {
        const remaining = alive.length;
        if (remaining !== this.lastStandEliminated) {
          this.lastStandEliminated = remaining;
          this.ui.showEventBanner(`${remaining} PLAYERS REMAIN`, '#ffaa00');
          AudioEngine.play('event');
        }
      }
    }

    // Boss mode - check if boss is dead
    if (this.gameMode === 'boss') {
      const boss = this.bots[0];
      if (boss && boss.dead) {
        this.ui.showEventBanner('BOSS DEFEATED!', '#00ff88');
        AudioEngine.play('event');
        setTimeout(() => this.endGame(), 2000);
      }
    }

    // Timer warnings
    const remaining = this.maxGameTime - this.gameTimer;
    if (remaining <= 30 && remaining > 29.5) {
      this.ui.showEventBanner('30 SECONDS LEFT', '#ffaa00');
      AudioEngine.play('event');
    }
    if (remaining <= 10 && remaining > 9.5) {
      this.ui.showEventBanner('10 SECONDS!', '#ff4444');
      AudioEngine.play('event');
    }
  }

  updateEvents(dt) {
    // Event cooldown
    this.eventTimer -= dt;
    if (this.eventTimer <= 0 && !this.currentEvent) {
      this.triggerRandomEvent();
      this.eventTimer = 25 + Math.random() * 25;
    }

    // Active event duration
    if (this.currentEvent) {
      this.eventDuration -= dt;
      if (this.eventDuration <= 0) {
        this.endEvent();
      }
    }
  }

  triggerRandomEvent() {
    const events = [
      {
        name: 'LOW GRAVITY',
        color: '#aa88ff',
        duration: 10,
        start: () => { this.map.gravity = this.originalGravity * 0.3; },
        end: () => { this.map.gravity = this.originalGravity; }
      },
      {
        name: 'POWER FRENZY',
        color: '#ff8800',
        duration: 8,
        start: () => {
          for (const p of this.allPlayers) {
            if (!p.dead) {
              p.cooldownTimer = 0;
              p.assignPower(getRandomPower());
            }
          }
        },
        end: () => {}
      },
      {
        name: 'SPEED BOOST ALL',
        color: '#ffdd00',
        duration: 8,
        start: () => {
          for (const p of this.allPlayers) p.speedMultiplier = 1.8;
        },
        end: () => {
          for (const p of this.allPlayers) {
            if (!p.powerActive || p.powerKey !== 'speed') p.speedMultiplier = 1;
          }
        }
      },
      {
        name: 'DOUBLE DAMAGE',
        color: '#ff2222',
        duration: 10,
        start: () => { this._doubleDamage = true; },
        end: () => { this._doubleDamage = false; }
      }
    ];

    const event = events[Math.floor(Math.random() * events.length)];
    this.currentEvent = event;
    this.eventDuration = event.duration;
    event.start();
    this.ui.showEventBanner(event.name, event.color);
    AudioEngine.play('event');

    // Particle burst at center of screen
    this.particles.burst(
      this.camera.x + this.camera.w / 2,
      this.camera.y + this.camera.h / 2,
      30, event.color, { speed: 400, life: 1, glow: true, shape: 'star' }
    );
  }

  endEvent() {
    if (this.currentEvent) {
      this.currentEvent.end();
      this.currentEvent = null;
    }
  }

  endGame() {
    this.running = false;
    this.ui.hideHUD();
    this.ui.showGameOver(this.player);
  }

  screenShake(amount, decay) {
    this.shakeAmount = Math.max(this.shakeAmount, amount);
    this.shakeDecay = decay;
  }

  addKillFeedEntry(attacker, victim, powerName, type) {
    this.ui.addKillFeed(
      attacker === 'YOU' || this.player.name === attacker ? 'YOU' : attacker,
      victim === 'YOU' || this.player.name === victim ? 'YOU' : victim,
      powerName, type
    );
  }

  showDeathScreen(killerName) {
    this.ui.showDeathScreen(killerName);
  }

  hideDeathScreen() {
    this.ui.hideDeathScreen();
  }

  draw() {
    const ctx = this.ctx;
    ctx.save();

    // Screen shake
    if (this.shakeAmount > 0) {
      ctx.translate(
        (Math.random() - 0.5) * this.shakeAmount * 2,
        (Math.random() - 0.5) * this.shakeAmount * 2
      );
    }

    // Draw map (handles background and platforms)
    this.map.draw(ctx, this.camera, this.time);

    // Draw in world space
    ctx.save();
    ctx.translate(-this.camera.x, -this.camera.y);

    // Draw all players
    const sortedPlayers = [...this.allPlayers].sort((a, b) => {
      if (a.dead !== b.dead) return a.dead ? -1 : 1;
      return a.y - b.y;
    });

    for (const p of sortedPlayers) {
      p.draw(ctx, this.time);
    }

    // Draw particles
    this.particles.draw(ctx);

    ctx.restore();

    // Active event indicator
    if (this.currentEvent) {
      ctx.fillStyle = this.currentEvent.color + '40';
      ctx.fillRect(0, 0, this.canvas.width, 3);
      ctx.fillStyle = this.currentEvent.color;
      const pct = this.eventDuration / this.currentEvent.duration;
      ctx.fillRect(0, 0, this.canvas.width * pct, 3);
    }

    // Game timer
    const remaining = Math.max(0, this.maxGameTime - this.gameTimer);
    const mins = Math.floor(remaining / 60);
    const secs = Math.floor(remaining % 60);
    ctx.font = 'bold 16px Orbitron, sans-serif';
    ctx.textAlign = 'center';
    ctx.fillStyle = remaining <= 30 ? '#ff4444' : 'rgba(255,255,255,0.5)';
    ctx.fillText(`${mins}:${secs.toString().padStart(2, '0')}`, this.canvas.width / 2, 30);

    // Mode indicator
    ctx.font = '10px Orbitron, sans-serif';
    ctx.fillStyle = 'rgba(255,255,255,0.3)';
    const modeNames = { ffa: 'FREE FOR ALL', lastStand: 'LAST PLAYER STANDING', boss: 'BOSS MODE' };
    ctx.fillText(modeNames[this.gameMode], this.canvas.width / 2, 48);

    ctx.restore();

    // Minimap
    this.minimapCtx.clearRect(0, 0, 160, 120);
    this.map.drawMinimap(this.minimapCtx, 160, 120, this.allPlayers, this.camera);
  }
}

// ── Initialize ──
window.addEventListener('DOMContentLoaded', () => {
  const game = new Game();
});
