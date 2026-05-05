// ── UI Manager ──
class UIManager {
  constructor() {
    this.hud = document.getElementById('hud');
    this.powerIcon = document.getElementById('power-icon');
    this.powerName = document.getElementById('power-name');
    this.cooldownFill = document.getElementById('cooldown-fill');
    this.stealCount = document.getElementById('steal-count');
    this.killCount = document.getElementById('kill-count');
    this.aliveTime = document.getElementById('alive-time');
    this.leaderboard = document.getElementById('leaderboard');
    this.lbEntries = document.getElementById('leaderboard-entries');
    this.killFeed = document.getElementById('kill-feed');
    this.eventBanner = document.getElementById('event-banner');
    this.deathScreen = document.getElementById('death-screen');
    this.deathMessage = document.getElementById('death-message');
    this.respawnTimer = document.getElementById('respawn-timer');
    this.gameOver = document.getElementById('game-over');
    this.finalStats = document.getElementById('final-stats');
    this.menuScreen = document.getElementById('menu-screen');
  }

  showHUD() {
    this.hud.classList.remove('hidden');
    this.leaderboard.classList.remove('hidden');
    this.killFeed.classList.remove('hidden');
  }

  hideHUD() {
    this.hud.classList.add('hidden');
    this.leaderboard.classList.add('hidden');
    this.killFeed.classList.add('hidden');
  }

  hideMenu() {
    this.menuScreen.classList.add('hidden');
  }

  showMenu() {
    this.menuScreen.classList.remove('hidden');
  }

  updatePower(player) {
    if (player.powerKey) {
      const power = getPowerDef(player.powerKey);
      this.powerIcon.textContent = power.icon;
      this.powerIcon.style.borderColor = power.color;
      this.powerIcon.style.boxShadow = `0 0 15px ${power.color}40`;
      this.powerName.textContent = power.name;
      this.powerName.style.color = power.color;

      const cd = player.cooldownTimer;
      const maxCd = power.cooldown;
      const pct = cd > 0 ? ((maxCd - cd) / maxCd) * 100 : 100;
      this.cooldownFill.style.width = pct + '%';
      this.cooldownFill.style.background = pct >= 100
        ? `linear-gradient(90deg, ${power.color}, #ffffff)`
        : `linear-gradient(90deg, ${power.color}88, ${power.color})`;
    } else {
      this.powerIcon.textContent = '?';
      this.powerIcon.style.borderColor = 'rgba(255,255,255,0.2)';
      this.powerName.textContent = 'No Power';
      this.powerName.style.color = '#888';
      this.cooldownFill.style.width = '0%';
    }
  }

  updateStats(player) {
    this.stealCount.textContent = player.steals;
    this.killCount.textContent = player.kills;
    const mins = Math.floor(player.aliveTime / 60);
    const secs = Math.floor(player.aliveTime % 60);
    this.aliveTime.textContent = `${mins}:${secs.toString().padStart(2, '0')}`;
  }

  updateLeaderboard(players) {
    const sorted = [...players]
      .filter(p => !p.dead)
      .sort((a, b) => (b.steals * 3 + b.kills) - (a.steals * 3 + a.kills))
      .slice(0, 6);

    this.lbEntries.innerHTML = sorted.map((p, i) => `
      <div class="lb-entry ${p.isPlayer ? 'player-entry' : ''}">
        <span class="lb-rank">${i + 1}</span>
        <span class="lb-name">${p.isPlayer ? 'YOU' : p.name}</span>
        <span class="lb-steals" style="color:${p.powerKey ? getPowerDef(p.powerKey).color : '#888'}">${p.steals * 3 + p.kills}</span>
      </div>
    `).join('');
  }

  addKillFeed(attacker, victim, powerName, type) {
    const entry = document.createElement('div');
    entry.className = 'kill-entry';

    if (type === 'steal') {
      entry.innerHTML = `<span class="attacker">${attacker}</span> stole <span class="power-stolen">${powerName}</span> from <span class="victim">${victim}</span>`;
    } else {
      entry.innerHTML = `<span class="attacker">${attacker}</span> eliminated <span class="victim">${victim}</span>`;
    }

    this.killFeed.appendChild(entry);
    setTimeout(() => entry.remove(), 4000);

    // Keep max 5 entries
    while (this.killFeed.children.length > 5) {
      this.killFeed.removeChild(this.killFeed.firstChild);
    }
  }

  showEventBanner(text, color = '#fff') {
    this.eventBanner.textContent = text;
    this.eventBanner.style.color = color;
    this.eventBanner.classList.remove('hidden');

    // Reset animation
    this.eventBanner.style.animation = 'none';
    void this.eventBanner.offsetHeight;
    this.eventBanner.style.animation = '';

    setTimeout(() => this.eventBanner.classList.add('hidden'), 2500);
  }

  showDeathScreen(killerName) {
    this.deathScreen.classList.remove('hidden');
    this.deathMessage.textContent = killerName
      ? `Eliminated by ${killerName}`
      : 'You fell into the void!';

    let countdown = 3;
    this.respawnTimer.textContent = countdown;
    const interval = setInterval(() => {
      countdown--;
      this.respawnTimer.textContent = countdown;
      AudioEngine.play('countdown', 0.2);
      if (countdown <= 0) clearInterval(interval);
    }, 1000);
  }

  hideDeathScreen() {
    this.deathScreen.classList.add('hidden');
  }

  showGameOver(player) {
    this.gameOver.classList.remove('hidden');
    this.finalStats.innerHTML = `
      <div class="final-stat">
        <div class="final-stat-value">${player.steals}</div>
        <div class="final-stat-label">STEALS</div>
      </div>
      <div class="final-stat">
        <div class="final-stat-value">${player.kills}</div>
        <div class="final-stat-label">KILLS</div>
      </div>
      <div class="final-stat">
        <div class="final-stat-value">${Math.floor(player.aliveTime)}s</div>
        <div class="final-stat-label">SURVIVED</div>
      </div>
    `;
  }

  hideGameOver() {
    this.gameOver.classList.add('hidden');
  }
}
