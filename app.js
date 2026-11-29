(() => {
  const $ = (selector) => document.querySelector(selector);
  const items = [
    { name: "Garrafa de plástico", emoji: "🧴", bin: "yellow", note: "Esvazia e espalma." },
    { name: "Lata de conserva", emoji: "🥫", bin: "yellow", note: "Vai no amarelo." },
    { name: "Pacote de sumo", emoji: "🧃", bin: "yellow", note: "Embalagem de bebida: amarelo." },
    { name: "Garrafa de vidro", emoji: "🍾", bin: "green", note: "Sem tampa, no vidrão." },
    { name: "Frasco de vidro", emoji: "🫙", bin: "green", note: "Vidro de embalagem: verde." },
    { name: "Jornal", emoji: "📰", bin: "blue", note: "Papel limpo, no azul." },
    { name: "Caixa de cartão", emoji: "📦", bin: "blue", note: "Espalma para caber melhor." },
    { name: "Folha de papel", emoji: "📄", bin: "blue", note: "Papel e cartão vão no azul." },
    { name: "Casca de banana", emoji: "🍌", bin: "brown", note: "Resíduo orgânico." },
    { name: "Maçã estragada", emoji: "🍎", bin: "brown", note: "Restos de fruta: castanho." },
    { name: "Restos de comida", emoji: "🍽️", bin: "brown", note: "Orgânicos no castanho." },
    { name: "Guardanapo sujo", emoji: "🧻", bin: "grey", note: "Papel sujo: indiferenciado." },
    { name: "Lâmpada", emoji: "💡", bin: "grey", note: "Entrega num ponto eletrão." },
    { name: "Fralda usada", emoji: "🧷", bin: "grey", note: "Indiferenciado." },
    { name: "Copo de cerâmica", emoji: "☕", bin: "grey", note: "Cerâmica não vai no vidrão." },
    { name: "Caixa de pizza limpa", emoji: "🍕", bin: "blue", note: "Se estiver limpa, vai no azul." }
  ];
  const bins = ["yellow", "blue", "green", "brown", "grey"];
  const binLabel = { yellow: "amarelo", blue: "azul", green: "verde", brown: "castanho", grey: "outros" };
  let queue = [], index = 0, score = 0, streak = 0, seconds = 30, timerId = null, locked = false;
  let soundOn = true, audioContext = null, lastToast = 0;

  function todayText() {
    const now = new Date();
    return new Intl.DateTimeFormat("pt-PT", { weekday: "long", day: "numeric", month: "long" }).format(now).toUpperCase();
  }
  $("#todayLabel").textContent = todayText();

  $("#heroTopScore").textContent = "000";

  function playTone(freq = 560, duration = .09, type = "sine") {
    if (!soundOn) return;
    try {
      audioContext ||= new (window.AudioContext || window.webkitAudioContext)();
      const osc = audioContext.createOscillator(), gain = audioContext.createGain();
      osc.type = type; osc.frequency.value = freq; gain.gain.value = .08;
      gain.gain.exponentialRampToValueAtTime(.001, audioContext.currentTime + duration);
      osc.connect(gain); gain.connect(audioContext.destination); osc.start(); osc.stop(audioContext.currentTime + duration);
    } catch (_) { /* áudio opcional */ }
  }
  $("#soundToggle").addEventListener("click", () => { soundOn = !soundOn; $("#soundToggle").innerHTML = `${soundOn ? "♫" : "♪̸"} <span>${soundOn ? "som" : "sem som"}</span>`; if(soundOn) playTone(); });

  function shuffledQueue() { return [...items].sort(() => Math.random() - .5).slice(0, 12); }
  function startGame() {
    clearInterval(timerId); queue = shuffledQueue(); index = 0; score = 0; streak = 0; seconds = 30; locked = false;
    $("#scoreReadout").textContent = "000"; $("#streakReadout").textContent = "× 0";
    $("#roundCount").textContent = "0 / 12"; $("#timer").textContent = "00:30"; $("#timer").classList.remove("urgent");
    $("#gameStatus").innerHTML = '<span class="status-dot"></span> Separa o máximo que conseguires';
    $("#startButton").innerHTML = 'A jogar… <span>●</span>'; $("#startButton").disabled = true;
    $("#gameBoard").classList.add("is-playing"); $("#gamePlayArea").scrollIntoView({ behavior: "smooth", block: "center" });
    showItem(); playTone(520, .12);
    timerId = setInterval(() => { seconds--; $("#timer").textContent = `00:${String(seconds).padStart(2,"0")}`; if(seconds <= 7) $("#timer").classList.add("urgent"); if(seconds <= 0) finishGame(); }, 1000);
  }
  function showItem() {
    if(index >= queue.length) { finishGame(); return; }
    const item = queue[index];
    $("#itemEmoji").textContent = item.emoji; $("#itemName").textContent = item.name; $("#itemHint").textContent = "Escolhe um ecoponto";
    $("#roundCount").textContent = `${index + 1} / 12`; $("#progressFill").style.width = `${(index / 12) * 100}%`;
    $("#itemCard").classList.remove("pop"); void $("#itemCard").offsetWidth; $("#itemCard").classList.add("pop");
    $(".feedback").textContent = ""; locked = false;
  }
  function chooseBin(bin, button) {
    if(!timerId || locked || seconds <= 0) return;
    locked = true;
    const item = queue[index], correct = item.bin === bin;
    button.classList.remove("correct", "wrong"); button.classList.add(correct ? "correct" : "wrong");
    if(correct) { streak++; score += streak >= 3 ? 15 : 10; $("#feedback").innerHTML = `<span class="feedback-good">CERTO! +${streak >= 3 ? 15 : 10}</span><small>${item.note}</small>`; playTone(720 + Math.min(streak * 25, 250), .1); }
    else { streak = 0; $("#feedback").innerHTML = `<span class="feedback-bad">QUASE!</span><small>Este resíduo vai para ${binLabel[item.bin]}. ${item.note}</small>`; playTone(180, .18, "triangle"); }
    $("#scoreReadout").textContent = String(score).padStart(3,"0"); $("#streakReadout").textContent = `× ${streak}`;
    index++; $("#roundCount").textContent = `${Math.min(index,12)} / 12`; $("#progressFill").style.width = `${(index / 12) * 100}%`;
    setTimeout(() => { button.classList.remove("correct", "wrong"); if(seconds > 0) showItem(); }, correct ? 520 : 900);
  }
  function finishGame() {
    if(!timerId) return;
    clearInterval(timerId); timerId = null;
    $("#gameBoard").classList.remove("is-playing"); $("#startButton").disabled = false; $("#startButton").innerHTML = 'Jogar outra vez <span>↗</span>';
    $("#gameStatus").innerHTML = '<span class="status-dot"></span> Ronda terminada'; $("#progressFill").style.width = "100%";
    $("#resultTitle").textContent = score >= 100 ? "És uma máquina verde!" : score >= 60 ? "Boa jogada!" : "Cada vez melhor.";
    $("#finalScore").textContent = String(score); $("#saveMessage").textContent = "";
    $("#playerName").value = localStorage.getItem("rg-name") || ""; $("#resultDialog").showModal(); playTone(820, .2);
  }
  $("#startButton").addEventListener("click", startGame);
  document.querySelectorAll(".bin").forEach((button) => button.addEventListener("click", () => chooseBin(button.dataset.bin, button)));
  document.addEventListener("keydown", (event) => { if($("#resultDialog").open) return; const num = Number(event.key); if(num >= 1 && num <= 5) chooseBin(bins[num - 1], document.querySelector(`.bin[data-bin="${bins[num - 1]}"]`)); if(event.key === "Enter" && !timerId) startGame(); });
  $("#closeDialog").addEventListener("click", () => $("#resultDialog").close());
  $("#resultDialog").addEventListener("click", (event) => { if(event.target === $("#resultDialog")) $("#resultDialog").close(); });

  function escapeHTML(text) { return String(text).replace(/[&<>"']/g, (char) => ({"&":"&amp;","<":"&lt;",">":"&gt;","\"":"&quot;","'":"&#39;"}[char])); }
  function timeAgo(value) { const mins = Math.max(0, Math.floor((Date.now() - new Date(value).getTime())/60000)); return mins < 1 ? "agora" : mins < 60 ? `há ${mins} min` : `há ${Math.floor(mins/60)} h`; }
  const apiBase = `${window.GAME_CONFIG.supabaseUrl}/rest/v1/game_scores`;
  function headers(extra = {}) { return { apikey: window.GAME_CONFIG.supabasePublishableKey, Authorization: `Bearer ${window.GAME_CONFIG.supabasePublishableKey}`, "Content-Type": "application/json", ...extra }; }
  async function loadRanking() {
    const list = $("#rankingList"), indicator = $("#serverIndicator"); indicator.classList.remove("offline"); list.innerHTML = '<li class="ranking-loading">A ligar ao ranking…</li>';
    try {
      const response = await fetch(`${apiBase}?select=nickname,score,updated_at&order=score.desc,updated_at.asc&limit=1000`, { headers: headers(), cache: "no-store" });
      if(!response.ok) throw new Error(`HTTP ${response.status}`);
      const attempts = await response.json();
      if(!Array.isArray(attempts)) throw new Error("Resposta inválida");
      const bestByName = new Map();
      for(const entry of attempts) {
        const key = entry.nickname.trim().toLocaleLowerCase("pt-PT");
        const previous = bestByName.get(key);
        if(!previous || Number(entry.score) > Number(previous.score)) bestByName.set(key, entry);
      }
      const entries = [...bestByName.values()].sort((a,b) => Number(b.score)-Number(a.score)).slice(0,10);
      list.innerHTML = entries.length ? entries.map((entry, idx) => `<li class="rank-row ${idx === 0 ? "rank-first" : ""}"><span class="rank-number">${String(idx + 1).padStart(2,"0")}</span><span class="rank-name">${idx === 0 ? '<span class="crown">✳</span>' : ""}${escapeHTML(entry.nickname)}</span><strong class="rank-score">${Number(entry.score).toLocaleString("pt-PT")}</strong></li>`).join("") : '<li class="ranking-empty">Ainda não há jogadores. Sê o primeiro!</li>';
      const myName = (localStorage.getItem("rg-name") || "").trim().toLocaleLowerCase("pt-PT");
      const me = entries.findIndex((entry) => entry.nickname.trim().toLocaleLowerCase("pt-PT") === myName);
      $("#heroRank").textContent = me >= 0 ? `#${me + 1}` : "—";
      if(me >= 0) $("#heroTopScore").textContent = String(entries[me].score).padStart(3,"0");
      $("#rankingUpdated").textContent = `atualizado ${timeAgo(new Date().toISOString())}`; indicator.innerHTML = '<i></i> ligado ao servidor';
    } catch (error) {
      indicator.classList.add("offline"); indicator.innerHTML = '<i></i> sem ligação'; list.innerHTML = '<li class="ranking-error">O ranking online está temporariamente indisponível.<br><small>Tenta atualizar daqui a pouco.</small></li>'; $("#heroRank").textContent = "—"; console.error("Ranking não disponível", error);
    }
  }
  async function saveScore() {
    const name = $("#playerName").value.trim().replace(/\s+/g, " ");
    if(name.length < 2) { $("#saveMessage").textContent = "Escreve uma alcunha com pelo menos 2 letras."; $("#playerName").focus(); return; }
    const button = $("#saveScore"); button.disabled = true; button.innerHTML = "A guardar…"; $("#saveMessage").textContent = "";
    try {
      const response = await fetch(apiBase, { method: "POST", headers: headers({ Prefer: "return=minimal" }), body: JSON.stringify({ player_id: crypto.randomUUID(), nickname: name, score }) });
      if(!response.ok) { const detail = await response.text(); throw new Error(`${response.status} ${detail}`); }
      localStorage.setItem("rg-name", name); $("#saveMessage").textContent = "Pontuação guardada no ranking global!"; $("#saveMessage").classList.add("saved");
      setTimeout(() => { $("#resultDialog").close(); $("#saveMessage").classList.remove("saved"); loadRanking(); }, 900);
    } catch (error) {
      console.error("Não foi possível guardar a pontuação", error); $("#saveMessage").textContent = "Não foi possível guardar. Verifica a ligação e tenta novamente.";
    } finally { button.disabled = false; button.innerHTML = 'Guardar pontuação <span>↗</span>'; }
  }
  $("#saveScore").addEventListener("click", saveScore); $("#refreshRanking").addEventListener("click", loadRanking); loadRanking();
})();
