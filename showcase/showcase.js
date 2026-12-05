// Showcase page: runs the real VoiceInvoice web app in a phone frame, with
// an episode title and steps beside it, for screen-recorded walkthroughs.
(function () {
  const LIVE_APP = 'https://voiceinvoice-uche14.vercel.app';
  const LAYOUTS = ['landscape', 'phone', 'vertical'];
  const SIZES = { landscape: [1920, 1080], phone: [1920, 1080], vertical: [1080, 1920] };

  const $ = (id) => document.getElementById(id);
  const stage = $('stage');
  const panel = $('panel');
  const caption = $('caption');
  const controls = $('controls');
  const help = $('help');
  const episodes = window.EPISODES || [];

  const saved = JSON.parse(localStorage.getItem('showcase') || '{}');
  const state = {
    ep: 0,
    step: 0,
    layout: LAYOUTS.includes(saved.layout) ? saved.layout : 'landscape',
    dark: !!saved.dark,
    caption: saved.caption !== false,
  };

  // #ep3 or #ep3/2 (1-based) picks the episode and step.
  const fromHash = location.hash.match(/^#ep(\d+)(?:\/(\d+))?/);
  if (fromHash) {
    state.ep = Number(fromHash[1]) - 1;
    state.step = Number(fromHash[2] || 1) - 1;
  } else {
    state.ep = saved.ep || 0;
    state.step = saved.step || 0;
  }

  // The app shown in the phone: ?app=http://localhost:8080 for the local build.
  const params = new URLSearchParams(location.search);
  const appUrl = params.get('app') || LIVE_APP;

  // The local app server can take a while to start on a slow machine. Wait
  // until it answers before loading it, or the phone shows the browser's
  // "can't connect" page. Meanwhile the phone says "Starting the app…".
  let loading = 0;
  async function loadApp() {
    const attempt = ++loading;
    const wait = $('appWait');
    wait.hidden = false;
    for (;;) {
      try {
        await fetch(appUrl, { mode: 'no-cors', cache: 'no-store' });
        break;
      } catch {
        await new Promise((r) => setTimeout(r, 1500));
      }
      if (attempt !== loading) return;
    }
    if (attempt !== loading) return;
    const frame = $('app');
    frame.onload = () => { wait.hidden = true; };
    frame.src = 'about:blank';
    frame.src = appUrl;
  }
  loadApp();
  if (params.get('series')) $('seriesName').textContent = params.get('series');
  // ?layout=vertical and ?theme=dark start the page in that look.
  if (LAYOUTS.includes(params.get('layout'))) state.layout = params.get('layout');
  if (params.get('theme')) state.dark = params.get('theme') === 'dark';

  function clampState() {
    state.ep = Math.min(Math.max(state.ep, 0), episodes.length - 1);
    const steps = episodes[state.ep].steps;
    state.step = Math.min(Math.max(state.step, 0), steps.length - 1);
  }

  function save() {
    localStorage.setItem('showcase', JSON.stringify(state));
    history.replaceState(null, '', `${location.pathname}${location.search}#ep${state.ep + 1}/${state.step + 1}`);
  }

  function replay(el) {
    el.classList.remove('swap');
    void el.offsetWidth; // restart the CSS animation
    el.classList.add('swap');
  }

  let shownEp = -1;
  function render() {
    clampState();
    const ep = episodes[state.ep];
    const num = String(state.ep + 1).padStart(2, '0');

    if (shownEp !== state.ep) {
      $('epNumber').textContent = `EP ${num}`;
      $('epCount').textContent = `${state.ep + 1} / ${episodes.length}`;
      $('epTitle').textContent = ep.title;
      $('epSub').textContent = ep.subtitle || '';
      $('chips').innerHTML = '';
      for (const chip of ep.chips || []) {
        const span = document.createElement('span');
        span.textContent = chip;
        $('chips').appendChild(span);
      }
      $('behind').style.display = (ep.chips || []).length ? '' : 'none';
      $('steps').innerHTML = '';
      for (const text of ep.steps) {
        const li = document.createElement('li');
        li.textContent = text;
        $('steps').appendChild(li);
      }
      replay(panel);
      shownEp = state.ep;
    }

    [...$('steps').children].forEach((li, i) => {
      li.className = i < state.step ? 'done' : i === state.step ? 'now' : '';
    });
    $('captionText').textContent = ep.steps[state.step];
    replay(caption);
    document.title = `EP ${num} · ${ep.title} · VoiceInvoice`;
    save();
  }

  function applyLook() {
    for (const l of LAYOUTS) stage.classList.toggle(`layout-${l}`, state.layout === l);
    stage.classList.toggle('dark', state.dark);
    stage.classList.toggle('no-caption', !state.caption);
    fit();
    save();
  }

  // Scale the fixed-size stage to fill the window, keeping its shape.
  function fit() {
    const [w, h] = SIZES[state.layout];
    const scale = Math.min(innerWidth / w, innerHeight / h);
    stage.style.width = `${w}px`;
    stage.style.height = `${h}px`;
    stage.style.transform = `translate(-50%, -50%) scale(${scale})`;
  }

  const actions = {
    next() {
      if (state.step < episodes[state.ep].steps.length - 1) state.step++;
      else if (state.ep < episodes.length - 1) { state.ep++; state.step = 0; }
      render();
    },
    prev() {
      if (state.step > 0) state.step--;
      else if (state.ep > 0) { state.ep--; state.step = episodes[state.ep].steps.length - 1; }
      render();
    },
    nextEp() { state.ep++; state.step = 0; render(); },
    prevEp() { state.ep--; state.step = 0; render(); },
    layout() { state.layout = LAYOUTS[(LAYOUTS.indexOf(state.layout) + 1) % LAYOUTS.length]; applyLook(); },
    theme() { state.dark = !state.dark; applyLook(); },
    caption() { state.caption = !state.caption; applyLook(); },
    reload() { loadApp(); },
    record() { document.body.classList.toggle('recording'); },
    help() { help.hidden = !help.hidden; },
  };

  document.addEventListener('click', (e) => {
    const button = e.target.closest('[data-act]');
    if (button) actions[button.dataset.act]();
  });
  panel.addEventListener('click', () => actions.next());
  panel.addEventListener('contextmenu', (e) => { e.preventDefault(); actions.prev(); });

  document.addEventListener('keydown', (e) => {
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    const k = e.key;
    if (k === 'ArrowRight' || k === ' ' || k === 'PageDown') actions.next();
    else if (k === 'ArrowLeft' || k === 'PageUp') actions.prev();
    else if (k === ']') actions.nextEp();
    else if (k === '[') actions.prevEp();
    else if (/^[0-9]$/.test(k)) { state.ep = k === '0' ? 9 : Number(k) - 1; state.step = 0; render(); }
    else if (k === 'l' || k === 'L') actions.layout();
    else if (k === 't' || k === 'T') actions.theme();
    else if (k === 'k' || k === 'K') actions.caption();
    else if (k === 'r' || k === 'R') actions.reload();
    else if (k === 'c' || k === 'C') actions.record();
    else if (k === '?' || k === '/') actions.help();
    else if (k === 'Escape') help.hidden = true;
    else return;
    e.preventDefault();
  });

  // Show the control bar while the mouse moves; hide it after 2 s.
  let hideTimer;
  document.addEventListener('mousemove', () => {
    controls.classList.add('show');
    clearTimeout(hideTimer);
    hideTimer = setTimeout(() => controls.classList.remove('show'), 2000);
  });

  // Phone clock.
  function tick() {
    const d = new Date();
    $('clock').textContent = `${d.getHours() % 12 || 12}:${String(d.getMinutes()).padStart(2, '0')}`;
  }
  tick();
  setInterval(tick, 15000);

  addEventListener('resize', fit);
  applyLook();
  render();
})();
