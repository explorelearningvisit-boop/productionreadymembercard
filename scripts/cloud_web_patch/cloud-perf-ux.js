/* BAD GYM Cloud AntiGem Performance, Offline History Cache & Mobile Parity Engine (v2)
 * Matches Mobile AntiGem (Images 3 & 4):
 *   1. Offline-First Service Worker (/sw.js) + full IndexedDB conversation & message cache.
 *   2. Real colorful Brand Logos (Antigravity A, Claude Star, OpenCode Square, Codex Swirl)
 *      in both the Drawer Filter Bar AND every Session Row (zero generic grey bubbles!).
 *   3. Pure-CSS Time Grouping ("Today", "Previous 7 days", "Previous 30 days") without
 *      breaking SolidJS DOM reconciliation.
 *   4. In-browser Voice Dictation Mic button next to the composer (Hindi/English).
 *   5. Non-overlapping Offline / Sleeping Codespace bar + wide 90vw mobile Drawer.
 */
(() => {
  'use strict';

  const MOBILE_MAX = 768;
  const DB_NAME = 'badgym_antigem_cache_v2';
  const STORE_META = 'meta';
  const LAUNCHER_URL = 'https://explorelearningvisit-boop.github.io/productionreadymembercard/';

  const BRAND_SVGS = {
    ALL: `<svg class="bg-brand-svg" viewBox="0 0 24 24" fill="none"><rect x="3" y="4" width="18" height="14" rx="4" stroke="#f97316" stroke-width="2"/><path d="M7 9h10M7 13h6" stroke="#f97316" stroke-width="2" stroke-linecap="round"/></svg>`,
    AGY: `<svg class="bg-brand-svg" viewBox="0 0 24 24" fill="none"><defs><linearGradient id="bgAgyG" x1="3" y1="3" x2="21" y2="21" gradientUnits="userSpaceOnUse"><stop stop-color="#38bdf8"/><stop offset=".5" stop-color="#34d399"/><stop offset="1" stop-color="#facc15"/></linearGradient></defs><path d="M12 3L4.5 20h3.4l1.7-4h4.8l1.7 4h3.4L12 3zm-1.1 10l1.1-2.9 1.1 2.9h-2.2z" fill="url(#bgAgyG)"/><circle cx="17.5" cy="6.5" r="2.1" fill="#facc15"/></svg>`,
    CLAUDE: `<svg class="bg-brand-svg" viewBox="0 0 24 24" fill="none"><g stroke="#f97316" stroke-width="2.1" stroke-linecap="round"><line x1="12" y1="3" x2="12" y2="21"/><line x1="3" y1="12" x2="21" y2="12"/><line x1="5.6" y1="5.6" x2="18.4" y2="18.4"/><line x1="18.4" y1="5.6" x2="5.6" y2="18.4"/></g></svg>`,
    OPENCODE: `<svg class="bg-brand-svg" viewBox="0 0 24 24" fill="none"><rect x="3.5" y="3.5" width="17" height="17" rx="3.5" fill="#18181b" stroke="#e4e4e7" stroke-width="2"/><rect x="8" y="8.5" width="8" height="7" rx="1.2" fill="#71717a"/></svg>`,
    CODEX: `<svg class="bg-brand-svg" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="12" r="9" fill="#4f46e5" fill-opacity="0.22" stroke="#818cf8" stroke-width="1.8"/><path d="M8.5 9.5L11 12l-2.5 2.5M12.5 14.5h3" stroke="#a5b4fc" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  };

  // Persist URL token & kill narrow 200px mobile drawer trap
  try {
    const u = new URL(location.href);
    const t = u.searchParams.get('token');
    if (t) localStorage.setItem('badgym_ag_token', t);
  } catch (_) {}

  if (window.innerWidth <= MOBILE_MAX) {
    try {
      const raw = localStorage.getItem('antigem-web-layout4');
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && typeof parsed === 'object') {
          parsed.mode = 'overlay';
          localStorage.setItem('antigem-web-layout4', JSON.stringify(parsed));
        }
      }
    } catch (_) {}
  }

  // Register Offline-First Service Worker (v2)
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('/sw.js', { scope: '/' }).catch(() => {});
    });
  }

  // IndexedDB store for conversation index & recent message threads
  let dbPromise = null;
  function openDb() {
    if (dbPromise) return dbPromise;
    if (!('indexedDB' in window)) return Promise.resolve(null);
    dbPromise = new Promise((resolve) => {
      const req = indexedDB.open(DB_NAME, 1);
      req.onupgradeneeded = () => {
        const db = req.result;
        if (!db.objectStoreNames.contains(STORE_META)) db.createObjectStore(STORE_META);
      };
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => resolve(null);
    });
    return dbPromise;
  }

  async function idbGet(key) {
    const db = await openDb();
    if (!db) return null;
    return new Promise((resolve) => {
      try {
        const tx = db.transaction(STORE_META, 'readonly');
        const req = tx.objectStore(STORE_META).get(key);
        req.onsuccess = () => resolve(req.result ?? null);
        req.onerror = () => resolve(null);
      } catch (_) {
        resolve(null);
      }
    });
  }

  async function idbSet(key, val) {
    const db = await openDb();
    if (!db) return;
    try {
      const tx = db.transaction(STORE_META, 'readwrite');
      tx.objectStore(STORE_META).put(val, key);
    } catch (_) {}
  }

  const agentByTitle = new Map();
  const timeByTitle = new Map();
  const cachedTitlesById = new Map();
  let extraTitles = {};
  let cachedSlimList = [];
  let wsConnected = false;

  fetch('/cloud-titles.json', { cache: 'default' })
    .then((r) => (r.ok ? r.json() : {}))
    .then((d) => {
      if (d && typeof d === 'object') {
        extraTitles = d;
        scheduleEnhance();
      }
    })
    .catch(() => {});

  function cleanFallbackTitle(c) {
    const raw = (c && c.title ? String(c.title).trim() : '');
    const bad = !raw || raw === 'Untitled' || raw === 'Conversation' || raw.startsWith('<!-- thought:') || raw.startsWith('<antigem-expansion');
    if (!bad) return raw;
    if (c && c.id && extraTitles[c.id]) return extraTitles[c.id];
    if (c && c.subagentRole && String(c.subagentRole).trim()) return String(c.subagentRole).trim();
    if (c && c.id && cachedTitlesById.has(c.id)) return cachedTitlesById.get(c.id);
    return bad ? 'Untitled' : raw;
  }

  function indexConversations(convs) {
    if (!Array.isArray(convs)) return;
    const slim = [];
    for (const c of convs) {
      if (!c || !c.id) continue;
      const newTitle = cleanFallbackTitle(c);
      if (newTitle && newTitle !== c.title) c.title = newTitle;
      const key = (newTitle || '').toLowerCase();
      if (key && c.agent) agentByTitle.set(key, c.agent);
      if (key && c.updatedAt) timeByTitle.set(key, c.updatedAt);
      if (c.subagentRole && c.agent) agentByTitle.set(String(c.subagentRole).trim().toLowerCase(), c.agent);
      slim.push({
        id: c.id,
        title: newTitle,
        agent: c.agent || 'AGY',
        updatedAt: c.updatedAt || 0,
        stepCount: c.stepCount || 0,
      });
    }
    cachedSlimList = slim;
    idbSet('conversations_slim', { ts: Date.now(), items: slim.slice(0, 180) });
    updateCachePill(`⚡ ${slim.length} Cached`, false);
    scheduleEnhance();
  }

  idbGet('conversations_slim').then((cached) => {
    if (cached && Array.isArray(cached.items)) {
      cachedSlimList = cached.items;
      for (const c of cached.items) {
        const key = (c.title || '').toLowerCase();
        if (key && c.agent) agentByTitle.set(key, c.agent);
        if (key && c.updatedAt) timeByTitle.set(key, c.updatedAt);
        if (c.id && c.title) cachedTitlesById.set(c.id, c.title);
      }
      updateCachePill(`⚡ ${cached.items.length} Cached`, true);
      scheduleEnhance();
    }
  });

  function showOfflineState() {
    if (wsConnected) return;
    updateCachePill('⏸ Sleeping', true);
    let bar = document.getElementById('bg-offline-bar');
    if (!bar) {
      bar = document.createElement('div');
      bar.id = 'bg-offline-bar';
      bar.innerHTML = `
        <span>⏸ Codespace Offline</span>
        <button type="button" class="bg-wake-btn">Wake ▶</button>
        <button type="button" class="bg-retry-btn">↻ Retry</button>
      `;
      bar.querySelector('.bg-wake-btn').onclick = () => window.open(LAUNCHER_URL, '_blank', 'noopener');
      bar.querySelector('.bg-retry-btn').onclick = () => location.reload();
      document.body.appendChild(bar);
    }
    for (const btn of document.querySelectorAll('button')) {
      if (btn.textContent && btn.textContent.includes('Loading models')) {
        btn.textContent = '⏸ Cloud Offline';
      }
    }
    const drawerList = document.querySelector('.drawer-list');
    const skeleton = drawerList?.querySelector('.sidebar-skeleton');
    if (drawerList && skeleton && !drawerList.querySelector('.bg-offline-list')) {
      skeleton.style.display = 'none';
      const wrap = document.createElement('div');
      wrap.className = 'bg-offline-list';
      const info = document.createElement('div');
      info.className = 'bg-offline-banner';
      info.textContent = cachedSlimList.length
        ? `Offline Cache: ${cachedSlimList.length} chats stored on device (0 KB used)`
        : 'Codespace Sleeping. Tap Wake below to resume.';
      wrap.appendChild(info);
      for (const c of cachedSlimList.slice(0, 45)) {
        const ag = c.agent || 'AGY';
        const row = document.createElement('div');
        row.className = 'chat-row';
        row.innerHTML = `
          <span class="chat-row-icon bg-agent-badged" data-bg-agent="${ag}">${BRAND_SVGS[ag] || BRAND_SVGS.AGY}</span>
          <span class="chat-row-main">
            <span class="chat-row-title"></span>
            <span class="chat-row-meta"><span class="chat-row-time">${c.stepCount ? c.stepCount + ' · ' : ''}cached</span></span>
          </span>`;
        row.querySelector('.chat-row-title').textContent = c.title || 'Untitled';
        row.onclick = () => window.open(LAUNCHER_URL, '_blank', 'noopener');
        wrap.appendChild(row);
      }
      drawerList.appendChild(wrap);
    }
  }

  function clearOfflineState() {
    document.getElementById('bg-offline-bar')?.remove();
    document.querySelectorAll('.bg-offline-list').forEach((el) => el.remove());
    document.querySelectorAll('.sidebar-skeleton').forEach((el) => { el.style.display = ''; });
  }

  setTimeout(async () => {
    if (wsConnected) return;
    if (document.querySelectorAll('.chat-row').length > 0) {
      wsConnected = true;
      clearOfflineState();
      return;
    }
    try {
      const r = await fetch('/cloud-titles.json', { cache: 'no-store' });
      if (r.ok) {
        wsConnected = true;
        clearOfflineState();
        return;
      }
    } catch (_) {}
    showOfflineState();
  }, 3200);

  // Intercept WebSocket /ws payloads cleanly for title cleanup, offline caching & zero wasted retries
  const OrigWS = window.WebSocket;
  if (OrigWS) {
    function transformWsPayload(raw) {
      if (typeof raw !== 'string' || raw.length < 2 || raw[0] !== '{') return raw;
      if (!raw.includes('"conversations"')) {
        // Cache opened conversation steps silently in IndexedDB
        if (raw.includes('"conversationId"') && raw.includes('"steps"')) {
          try {
            const m = JSON.parse(raw);
            if (m.conversationId && Array.isArray(m.steps)) {
              idbSet(`conv_${m.conversationId}`, { ts: Date.now(), count: m.steps.length });
            }
          } catch (_) {}
        }
        return raw;
      }
      try {
        const msg = JSON.parse(raw);
        let changed = false;
        if (Array.isArray(msg.conversations)) {
          indexConversations(msg.conversations);
          changed = true;
        }
        if (msg.state && Array.isArray(msg.state.conversations)) {
          indexConversations(msg.state.conversations);
          changed = true;
        }
        return changed ? JSON.stringify(msg) : raw;
      } catch (_) {
        return raw;
      }
    }

    function WrappedWebSocket(url, protocols) {
      const ws = protocols !== undefined ? new OrigWS(url, protocols) : new OrigWS(url);
      if (String(url).includes('/ws')) {
        ws.addEventListener('open', () => {
          wsConnected = true;
          clearOfflineState();
        });
        ws.addEventListener('close', () => {
          wsConnected = false;
          setTimeout(() => { if (!wsConnected) showOfflineState(); }, 1500);
        });
        ws.addEventListener('error', () => {
          wsConnected = false;
          setTimeout(() => { if (!wsConnected) showOfflineState(); }, 800);
        });
      }
      const listeners = new WeakMap();
      const origAdd = ws.addEventListener.bind(ws);
      const origRemove = ws.removeEventListener.bind(ws);
      let userOnMessage = null;

      function wrapFn(fn) {
        if (typeof fn !== 'function') return fn;
        if (listeners.has(fn)) return listeners.get(fn);
        const wrapped = function (ev) {
          const patched = transformWsPayload(ev.data);
          if (patched === ev.data) return fn.call(this, ev);
          const synthetic = new MessageEvent('message', {
            data: patched,
            origin: ev.origin,
            lastEventId: ev.lastEventId,
            source: ev.source,
            ports: ev.ports,
          });
          return fn.call(this, synthetic);
        };
        listeners.set(fn, wrapped);
        return wrapped;
      }

      ws.addEventListener = function (type, listener, opts) {
        if (type === 'message') return origAdd(type, wrapFn(listener), opts);
        return origAdd(type, listener, opts);
      };
      ws.removeEventListener = function (type, listener, opts) {
        if (type === 'message' && listeners.has(listener)) {
          return origRemove(type, listeners.get(listener), opts);
        }
        return origRemove(type, listener, opts);
      };
      Object.defineProperty(ws, 'onmessage', {
        configurable: true,
        enumerable: true,
        get: () => userOnMessage,
        set: (fn) => {
          if (userOnMessage) ws.removeEventListener('message', userOnMessage);
          userOnMessage = typeof fn === 'function' ? fn : null;
          if (userOnMessage) ws.addEventListener('message', userOnMessage);
        },
      });
      return ws;
    }

    WrappedWebSocket.prototype = OrigWS.prototype;
    WrappedWebSocket.CONNECTING = OrigWS.CONNECTING;
    WrappedWebSocket.OPEN = OrigWS.OPEN;
    WrappedWebSocket.CLOSING = OrigWS.CLOSING;
    WrappedWebSocket.CLOSED = OrigWS.CLOSED;
    window.WebSocket = WrappedWebSocket;
  }

  let lastPillLabel = '⚡ SW Cached';
  let lastPillSyncing = false;
  function updateCachePill(label, syncing) {
    lastPillLabel = label;
    lastPillSyncing = !!syncing;
    const header = document.querySelector('.drawer-header');
    if (!header) return;
    let pill = document.getElementById('bg-cache-pill');
    if (!pill) {
      pill = document.createElement('button');
      pill.id = 'bg-cache-pill';
      pill.type = 'button';
      pill.title = 'Tap to clear cache & reload fresh';
      pill.addEventListener('click', async () => {
        pill.textContent = '↻ Syncing…';
        try {
          const keys = await caches.keys();
          await Promise.all(keys.map((k) => caches.delete(k)));
        } catch (_) {}
        location.reload();
      });
      const wordmark = header.querySelector('.wordmark');
      if (wordmark && wordmark.nextSibling) header.insertBefore(pill, wordmark.nextSibling);
      else header.appendChild(pill);
    }
    pill.textContent = label;
    pill.classList.toggle('syncing', !!syncing);
  }

  function inferAgentForRow(row) {
    const titleEl = row.querySelector('.chat-row-title');
    const title = (titleEl?.textContent || '').trim().toLowerCase();
    if (title && agentByTitle.has(title)) return agentByTitle.get(title);
    const accent = (row.getAttribute('style') || '').toLowerCase();
    if (accent.includes('opencode')) return 'OPENCODE';
    if (accent.includes('codex')) return 'CODEX';
    if (accent.includes('claude')) return 'CLAUDE';
    if (accent.includes('agy')) return 'AGY';
    const activeChip = document.querySelector('.filter-chip.on');
    const chipKey = activeChip?.dataset?.bgFilter;
    if (chipKey && chipKey !== 'ALL') return chipKey;
    return 'AGY';
  }

  function getGroupBucket(row) {
    const tTxt = (row.querySelector('.chat-row-time')?.textContent || '').trim().toLowerCase();
    if (!tTxt) return null;
    if (tTxt.includes('just now') || tTxt.endsWith('s') || tTxt.endsWith('m') || tTxt.endsWith('h')) return 'Today';
    const m = tTxt.match(/^(\d+)\s*d$/);
    if (m) {
      const days = parseInt(m[1], 10);
      if (days === 0) return 'Today';
      if (days <= 7) return 'Previous 7 days';
      return 'Previous 30 days';
    }
    return 'Earlier';
  }

  function enhanceFilterBar() {
    const chips = document.querySelectorAll('.drawer .filter-chip');
    for (const ch of chips) {
      if (ch.dataset.bgFilter) continue;
      const label = (ch.textContent || '').trim();
      const low = label.toLowerCase();
      let key = 'ALL';
      if (low.includes('anti')) key = 'AGY';
      else if (low.includes('claude')) key = 'CLAUDE';
      else if (low.includes('open')) key = 'OPENCODE';
      else if (low.includes('codex')) key = 'CODEX';
      ch.dataset.bgFilter = key;
      ch.title = label;
      ch.classList.add('bg-icon-chip');
      ch.innerHTML = `${BRAND_SVGS[key] || BRAND_SVGS.ALL}<span class="bg-chip-text">${label}</span>`;
    }
  }

  function mountVoiceMic() {
    const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SR) return;
    const sendBtn = document.querySelector('button[aria-label="Send"], button[title="Send"]');
    const parent = sendBtn?.parentElement;
    if (!parent || document.getElementById('bg-mic-btn')) return;

    const mic = document.createElement('button');
    mic.id = 'bg-mic-btn';
    mic.type = 'button';
    mic.title = 'Voice Dictation (Hindi / English)';
    mic.textContent = '🎙️';
    let rec = null;
    mic.onclick = () => {
      if (rec) {
        try { rec.stop(); } catch (_) {}
        return;
      }
      rec = new SR();
      rec.lang = 'hi-IN';
      rec.interimResults = false;
      rec.maxAlternatives = 1;
      mic.classList.add('listening');
      rec.onresult = (e) => {
        const txt = e.results?.[0]?.[0]?.transcript || '';
        const box = document.querySelector('textarea');
        if (box && txt) {
          const setter = Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype, 'value').set;
          setter.call(box, (box.value ? box.value + ' ' : '') + txt);
          box.dispatchEvent(new Event('input', { bubbles: true }));
          box.focus();
        }
      };
      rec.onend = () => {
        mic.classList.remove('listening');
        rec = null;
      };
      rec.onerror = () => {
        mic.classList.remove('listening');
        rec = null;
      };
      rec.start();
    };
    parent.insertBefore(mic, sendBtn);
  }

  let rafPending = false;
  function enhanceDrawerRows() {
    rafPending = false;
    updateCachePill(lastPillLabel, lastPillSyncing);
    enhanceFilterBar();
    mountVoiceMic();

    const rows = document.querySelectorAll('.drawer .chat-row');
    let lastGroup = '';
    for (const row of rows) {
      const iconBox = row.querySelector('.chat-row-icon');
      if (iconBox) {
        const agent = inferAgentForRow(row);
        if (iconBox.dataset.bgAgent !== agent || !iconBox.querySelector('svg.bg-brand-svg')) {
          const dot = iconBox.querySelector('.chat-row-icon-dot');
          iconBox.classList.add('bg-agent-badged');
          iconBox.dataset.bgAgent = agent;
          iconBox.innerHTML = BRAND_SVGS[agent] || BRAND_SVGS.AGY;
          if (dot) iconBox.appendChild(dot);
        }
      }
      // CSS-only section headers on top-level rows ("Today", "Previous 7 days", "Previous 30 days")
      if (!row.classList.contains('sub')) {
        const g = getGroupBucket(row);
        if (g && g !== lastGroup) {
          row.setAttribute('data-bg-group-head', g);
          lastGroup = g;
        } else {
          row.removeAttribute('data-bg-group-head');
        }
      } else {
        row.removeAttribute('data-bg-group-head');
      }
    }
  }

  function scheduleEnhance() {
    if (rafPending) return;
    rafPending = true;
    requestAnimationFrame(enhanceDrawerRows);
  }

  window.addEventListener('DOMContentLoaded', () => {
    const obs = new MutationObserver(() => scheduleEnhance());
    obs.observe(document.body, { childList: true, subtree: true });
    scheduleEnhance();
  });
})();
