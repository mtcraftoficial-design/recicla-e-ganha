(() => {
  const $ = (selector) => document.querySelector(selector);
  const binOrder = ["yellow", "blue", "green", "brown", "grey"];
  const bins = [
    { id: "yellow", title: "Amarelo", text: "Embalagens", symbol: "↻" },
    { id: "blue", title: "Azul", text: "Papel e cartão", symbol: "▤" },
    { id: "green", title: "Verde", text: "Vidro", symbol: "◉" },
    { id: "brown", title: "Castanho", text: "Orgânicos", symbol: "✿" },
    { id: "grey", title: "Indiferenciado", text: "Outros resíduos", symbol: "＋" }
  ];
  const items = [
    { name: "Garrafa de plástico", emoji: "🧴", bin: "yellow" },
    { name: "Lata", emoji: "🥫", bin: "yellow" },
    { name: "Pacote de sumo", emoji: "🧃", bin: "yellow" },
    { name: "Garrafa de vidro", emoji: "🍾", bin: "green" },
    { name: "Frasco de vidro", emoji: "🫙", bin: "green" },
    { name: "Jornal", emoji: "📰", bin: "blue" },
    { name: "Caixa de cartão", emoji: "📦", bin: "blue" },
    { name: "Folha de papel", emoji: "📄", bin: "blue" },
    { name: "Casca de banana", emoji: "🍌", bin: "brown" },
    { name: "Maçã", emoji: "🍎", bin: "brown" },
    { name: "Restos de comida", emoji: "🍽️", bin: "brown" },
    { name: "Guardanapo sujo", emoji: "🧻", bin: "grey" },
    { name: "Lâmpada", emoji: "💡", bin: "grey" },
    { name: "Copo de cerâmica", emoji: "☕", bin: "grey" }
  ];
  const apiBase = `${window.GAME_CONFIG.supabaseUrl}/rest/v1/game_scores`;
  const publishableKey = window.GAME_CONFIG.supabasePublishableKey;
  let currentItem = null;
  let score = 0;
  let bestScore = 0;
  let lives = 3;
  let timeLeft = 60;
  let combo = 0;
  let timerId = null;
  let answerLocked = false;
  let soundEnabled = localStorage.getItem("rg-sound") !== "false";
  let audioContext = null;
  let activeScreen = "homeScreen";
  let isNameEdit = false;

  function authHeaders(extra = {}) {
    return { apikey: publishableKey, Authorization: `Bearer ${publishableKey}`, "Content-Type": "application/json", ...extra };
  }
  function normaliseName(name) { return name.trim().replace(/\s+/g, " ").toLocaleLowerCase("pt-PT"); }
  function getPlayerName() { return localStorage.getItem("rg-name") || ""; }
  function setPlayerName(name) { localStorage.setItem("rg-name", name); updateNameLabels(); }
  function updateNameLabels() {
    const name = getPlayerName();
    $("#currentName").textContent = name || "Definir nome";
    $("#homeBestCaption").textContent = name ? `Recorde de ${name}` : "A tua melhor ronda no ranking";
  }
  updateNameLabels();
  $("#playerName").value = getPlayerName();

  function showScreen(screenId) {
    clearInterval(timerId); timerId = null;
    document.querySelectorAll(".screen").forEach((screen) => {
      const active = screen.id === screenId;
      screen.hidden = !active;
      screen.classList.toggle("active", active);
    });
    activeScreen = screenId;
    if(screenId === "rankingScreen") loadRanking();
  }
  document.querySelectorAll("[data-screen]").forEach((button) => button.addEventListener("click", () => showScreen(button.dataset.screen)));
  $("#startButton").addEventListener("click", startGame);
  $("#refreshRanking").addEventListener("click", loadRanking);

  function playTone(frequency = 570, duration = .1, type = "sine") {
    if(!soundEnabled) return;
    try {
      audioContext ||= new (window.AudioContext || window.webkitAudioContext)();
      const oscillator = audioContext.createOscillator();
      const gain = audioContext.createGain();
      oscillator.type = type;
      oscillator.frequency.value = frequency;
      gain.gain.value = .07;
      gain.gain.exponentialRampToValueAtTime(.001, audioContext.currentTime + duration);
      oscillator.connect(gain); gain.connect(audioContext.destination);
      oscillator.start(); oscillator.stop(audioContext.currentTime + duration);
    } catch (_) { /* o som é opcional */ }
  }
  function updateSoundButtons() {
    $("#soundToggle").textContent = soundEnabled ? "♫" : "♪̸";
    $("#soundStatus").textContent = soundEnabled ? "Ativado" : "Desativado";
    $("#soundToggle").setAttribute("aria-label", soundEnabled ? "Desativar som" : "Ativar som");
  }
  function toggleSound() {
    soundEnabled = !soundEnabled;
    localStorage.setItem("rg-sound", String(soundEnabled));
    updateSoundButtons();
    if(soundEnabled) playTone();
  }
  $("#soundToggle").addEventListener("click", toggleSound);
  $("#settingsSound").addEventListener("click", toggleSound);
  updateSoundButtons();

  const darkModeToggle = $("#darkModeToggle");
  const darkMode = localStorage.getItem("rg-dark-mode") === "true";
  darkModeToggle.checked = darkMode;
  document.body.classList.toggle("dark-mode", darkMode);
  darkModeToggle.addEventListener("change", () => {
    document.body.classList.toggle("dark-mode", darkModeToggle.checked);
    localStorage.setItem("rg-dark-mode", String(darkModeToggle.checked));
  });

  function renderBins() {
    $("#binList").innerHTML = bins.map((bin) => `<button class="bin-option bin-${bin.id}" data-bin="${bin.id}"><span class="bin-chip">${bin.symbol}</span><span class="bin-copy"><span class="bin-name">${bin.title}</span><span class="bin-description">${bin.text}</span></span></button>`).join("");
    document.querySelectorAll(".bin-option").forEach((button) => button.addEventListener("click", () => checkAnswer(button.dataset.bin, button)));
  }
  function chooseItem() {
    let next = items[Math.floor(Math.random() * items.length)];
    while(currentItem && next.name === currentItem.name) next = items[Math.floor(Math.random() * items.length)];
    currentItem = next;
    $("#itemEmoji").textContent = currentItem.emoji;
    $("#itemName").textContent = currentItem.name;
    $("#itemName").animate([{ opacity: .35, transform: "translateY(5px)" }, { opacity: 1, transform: "translateY(0)" }], { duration: 190 });
    answerLocked = false;
  }
  function startGame() {
    score = 0; lives = 3; timeLeft = 60; combo = 0; answerLocked = false;
    $("#score").textContent = "0";
    $("#lives").textContent = "❤️❤️❤️";
    $("#timer").textContent = "60s";
    $("#timerFill").style.width = "100%";
    $("#timerFill").className = "timer-fill";
    $("#comboBanner").hidden = true;
    $("#answerMessage").textContent = "";
    $("#answerMessage").className = "answer-message";
    renderBins(); chooseItem(); showScreen("gameScreen"); playTone(600,.13);
    timerId = setInterval(() => {
      timeLeft -= 1;
      $("#timer").textContent = `${timeLeft}s`;
      $("#timerFill").style.width = `${(timeLeft / 60) * 100}%`;
      if(timeLeft <= 15) $("#timerFill").classList.add("low");
      if(timeLeft <= 7) $("#timerFill").classList.add("urgent");
      if(timeLeft <= 0) endGame();
    }, 1000);
  }
  function checkAnswer(binId, button) {
    if(!timerId || answerLocked) return;
    answerLocked = true;
    const correct = currentItem.bin === binId;
    button.classList.add(correct ? "correct" : "wrong");
    const message = $("#answerMessage");
    if(correct) {
      combo += 1;
      const points = 100 + ((combo - 1) * 25);
      score += points;
      if(lives < 3 && combo % 5 === 0) lives += 1;
      $("#score").textContent = String(score);
      $("#lives").textContent = "❤️".repeat(lives) + "🖤".repeat(3-lives);
      $("#comboBanner").hidden = combo < 2;
      $("#comboCount").textContent = `x${combo}`;
      message.textContent = `+${points} ✓`;
      message.className = "answer-message good";
      playTone(650 + Math.min(combo * 24, 220), .11);
      setTimeout(() => { if(timerId && lives > 0) { button.classList.remove("correct"); chooseItem(); } }, 430);
    } else {
      lives -= 1; combo = 0;
      $("#lives").textContent = "❤️".repeat(Math.max(0,lives)) + "🖤".repeat(3-Math.max(0,lives));
      $("#comboBanner").hidden = true;
      const correctName = bins.find((bin) => bin.id === currentItem.bin)?.title || "";
      message.textContent = `Quase! Era ${correctName}.`;
      message.className = "answer-message bad";
      playTone(190, .16, "triangle");
      setTimeout(() => {
        button.classList.remove("wrong");
        if(lives <= 0) endGame(); else if(timerId) chooseItem();
      }, 720);
    }
  }
  function endGame() {
    if(!timerId) return;
    clearInterval(timerId); timerId = null; isNameEdit = false;
    $("#finalScore").textContent = String(score);
    $(".result-subtitle").hidden = false;
    $(".dialog-footnote").textContent = "O ranking é público. Não uses o teu nome completo.";
    $("#playerName").value = getPlayerName();
    $("#saveMessage").textContent = ""; $("#saveMessage").classList.remove("saved");
    $("#newRecord").hidden = score <= bestScore || score === 0;
    $("#resultTitle").textContent = score >= 500 ? "Incrível!" : score >= 250 ? "Muito bem!" : "Fim do jogo";
    $("#resultDialog").showModal(); playTone(780,.18);
  }
  $("#editNameButton").addEventListener("click", () => { isNameEdit = true; $("#playerName").value = getPlayerName(); $("#finalScore").textContent = "—"; $("#resultTitle").textContent = "Editar alcunha"; $(".result-subtitle").hidden = true; $("#newRecord").hidden = true; $(".dialog-footnote").textContent = "A alcunha será usada nas próximas pontuações."; $("#saveMessage").textContent = ""; $("#resultDialog").showModal(); });
  $("#playerName").addEventListener("keydown", (event) => { if(event.key === "Enter") { event.preventDefault(); $("#saveScore").click(); } });
  $("#closeDialog").addEventListener("click", () => $("#resultDialog").close());
  $("#resultDialog").addEventListener("click", (event) => { if(event.target === $("#resultDialog")) $("#resultDialog").close(); });
  $("#playAgain").addEventListener("click", () => { $("#resultDialog").close(); startGame(); });
  $("#exitGame").addEventListener("click", () => { $("#resultDialog").close(); showScreen("homeScreen"); });

  function escapeHTML(text) { return String(text).replace(/[&<>"']/g, (char) => ({"&":"&amp;","<":"&lt;",">":"&gt;","\"":"&quot;","'":"&#39;"}[char])); }
  function timeAgo(value) { const mins = Math.max(0, Math.floor((Date.now() - new Date(value).getTime())/60000)); return mins < 1 ? "agora" : mins < 60 ? `há ${mins} min` : `há ${Math.floor(mins/60)} h`; }
  function updatePersonalBest(entries) {
    const myName = normaliseName(getPlayerName());
    const myRecord = myName ? entries.find((entry) => normaliseName(entry.nickname) === myName) : null;
    bestScore = myRecord ? Number(myRecord.score) : 0;
    $("#homeBestScore").textContent = String(bestScore);
    $("#rankingBestScore").textContent = String(bestScore);
    $("#homeBestCaption").textContent = getPlayerName() ? `Recorde de ${getPlayerName()}` : "Define uma alcunha para guardar o teu recorde";
  }
  async function loadRanking() {
    const list = $("#rankingList"), indicator = $("#serverIndicator");
    list.innerHTML = '<li class="ranking-loading">A ligar ao ranking…</li>';
    indicator.classList.remove("offline");
    try {
      const response = await fetch(`${apiBase}?select=nickname,score,updated_at&order=score.desc,updated_at.asc&limit=1000`, { headers: authHeaders(), cache: "no-store" });
      if(!response.ok) throw new Error(`HTTP ${response.status}`);
      const attempts = await response.json();
      if(!Array.isArray(attempts)) throw new Error("Resposta inválida");
      const bestByName = new Map();
      for(const entry of attempts) {
        const key = normaliseName(entry.nickname);
        if(key && (!bestByName.has(key) || Number(entry.score) > Number(bestByName.get(key).score))) bestByName.set(key, entry);
      }
      const entries = [...bestByName.values()].sort((a,b) => Number(b.score)-Number(a.score)).slice(0,10);
      list.innerHTML = entries.length ? entries.map((entry, idx) => `<li class="rank-row ${idx === 0 ? "rank-first" : ""}"><span class="rank-number">${String(idx + 1).padStart(2,"0")}</span><span class="rank-name">${idx === 0 ? '<span class="rank-crown">🏆</span>' : ""}${escapeHTML(entry.nickname)}</span><strong class="rank-score">${Number(entry.score).toLocaleString("pt-PT")}</strong></li>`).join("") : '<li class="ranking-empty">Ainda não há jogadores. Sê o primeiro!</li>';
      updatePersonalBest([...bestByName.values()]);
      $("#rankingUpdated").textContent = `Atualizado ${timeAgo(new Date().toISOString())}`;
      indicator.innerHTML = '<i></i> ligado ao servidor';
    } catch(error) {
      indicator.classList.add("offline"); indicator.innerHTML = '<i></i> sem ligação';
      list.innerHTML = '<li class="ranking-error">Não foi possível ligar ao ranking.<br><small>Verifica a ligação e tenta novamente.</small></li>';
      console.error("Ranking indisponível",error);
    }
  }
  async function saveScore() {
    const name = $("#playerName").value.trim().replace(/\s+/g," ");
    if(name.length < 2) { $("#saveMessage").textContent = "Escreve uma alcunha com pelo menos 2 letras."; $("#playerName").focus(); return; }
    const button = $("#saveScore"); button.disabled = true; button.textContent = "A guardar…"; $("#saveMessage").textContent = "";
    try {
      if(isNameEdit) {
        setPlayerName(name);
        $("#saveMessage").textContent = "Alcunha atualizada. Será usada nas próximas pontuações.";
        $("#saveMessage").classList.add("saved");
        setTimeout(() => { $("#resultDialog").close(); isNameEdit = false; showScreen("rankingScreen"); }, 650);
        return;
      }
      const response = await fetch(apiBase, { method:"POST", headers:authHeaders({ Prefer:"return=minimal" }), body:JSON.stringify({ player_id:crypto.randomUUID(), nickname:name, score }) });
      if(!response.ok) throw new Error(`${response.status} ${await response.text()}`);
      setPlayerName(name); $("#saveMessage").textContent = "Pontuação guardada no ranking global!"; $("#saveMessage").classList.add("saved");
      setTimeout(() => { $("#resultDialog").close(); showScreen("rankingScreen"); }, 650);
    } catch(error) {
      console.error("Falha ao guardar pontuação",error); $("#saveMessage").textContent = "Não foi possível guardar. Tenta novamente.";
    } finally { button.disabled = false; button.textContent = "Guardar no ranking"; }
  }
  $("#saveScore").addEventListener("click",saveScore);
  loadRanking();
})();
