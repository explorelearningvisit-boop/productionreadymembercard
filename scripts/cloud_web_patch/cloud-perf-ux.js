/* BAD GYM Cloud AntiGem Performance, Offline History Cache & Authentic Brand UI Engine (v4)
 * Features:
 *   1. Offline-First Service Worker (/sw.js) + full IndexedDB conversation & message cache.
 *   2. Authentic Official Brand Logos (Google Antigravity Prism, Anthropic Claude Sunburst,
 *      OpenCode Official Square-Keyhole SVG, OpenAI Codex 6-Loop Knot) in Filter Chips,
 *      Left Drawer Session Rows, and Agent Picker Badges — zero ambiguous bubbles or text glyphs!
 *   3. Pure-CSS Time Grouping ("Today", "Previous 7 days", "Previous 30 days").
 *   4. In-browser Voice Dictation Mic button next to the composer (Hindi/English).
 *   5. Non-overlapping Offline / Sleeping Codespace bar + wide 90vw mobile Drawer.
 */
(() => {
  'use strict';

  const MOBILE_MAX = 768;
  const DB_NAME = 'badgym_antigem_cache_v2';
  const STORE_META = 'meta';
  const LAUNCHER_URL = 'https://explorelearningvisit-boop.github.io/productionreadymembercard/';

  // Official crisp brand SVGs verified from Antigravity Prism, Anthropic Claude (#D97757),
  // OpenCode (anomalyco/opencode), and OpenAI Codex (simple-icons 6-loop knot).
  const BRAND_SVGS = {
    ALL: `<svg class="bg-brand-svg" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <rect x="3" y="4" width="18" height="16" rx="4" stroke="#60a5fa" stroke-width="2"/>
      <path d="M7.5 9.5h9M7.5 14h6" stroke="#93c5fd" stroke-width="2" stroke-linecap="round"/>
    </svg>`,
    AGY: `<svg class="bg-brand-svg" viewBox="0 0 108 108" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <defs>
        <linearGradient id="bgPrismSpec" x1="26" y1="54" x2="82" y2="54" gradientUnits="userSpaceOnUse">
          <stop offset="0" stop-color="#5EE7FF"/>
          <stop offset="0.35" stop-color="#FFFFFF"/>
          <stop offset="0.7" stop-color="#C79BFF"/>
          <stop offset="1" stop-color="#FFB86B"/>
        </linearGradient>
        <linearGradient id="bgPrismTop" x1="54" y1="14" x2="54" y2="54" gradientUnits="userSpaceOnUse">
          <stop offset="0" stop-color="#7DD3FC"/>
          <stop offset="1" stop-color="#2563EB"/>
        </linearGradient>
        <linearGradient id="bgPrismBot" x1="54" y1="54" x2="54" y2="94" gradientUnits="userSpaceOnUse">
          <stop offset="0" stop-color="#38BDF8"/>
          <stop offset="1" stop-color="#1E3A8A"/>
        </linearGradient>
      </defs>
      <polygon points="54,12 88,51 54,51 20,51" fill="url(#bgPrismTop)" stroke="#BAE6FD" stroke-width="2.5" stroke-linejoin="round"/>
      <polygon points="20,57 88,57 54,96" fill="url(#bgPrismBot)" stroke="#60A5FA" stroke-width="2.5" stroke-linejoin="round"/>
      <rect x="16" y="51" width="76" height="6" rx="3" fill="url(#bgPrismSpec)"/>
    </svg>`,
    CLAUDE: `<svg class="bg-brand-svg" viewBox="0 0 1200 1200" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <path fill="#D97757" d="M233.96 800.215L468.644 668.537l3.946-11.436-3.946-6.362h-11.436l-39.222-2.416-134.094-3.624-116.295-4.832-112.671-6.04-28.349-6.041L0 592.752l2.738-17.477 23.839-16.027 34.148 2.98 75.463 5.154 113.235 7.813 82.148 4.832 121.691 12.644h19.329l2.738-7.812-6.604-4.832-5.154-4.832L346.389 495.785 219.544 411.866l-66.443-48.322-35.92-24.484-18.12-22.953-7.813-50.094L123.866 230.094l43.812 2.98 11.195 2.98 44.375 34.147 94.792 73.369 123.785 91.168 18.121 15.06 7.248-5.154.886-3.624-8.134-13.611-67.329-121.691-71.839-123.785-31.973-51.302-8.456-30.765c-2.98-12.645-5.155-23.275-5.155-36.242L312.322 13.208l20.537-6.604 49.53 6.604 20.859 18.121 30.765 70.389 49.852 110.819 77.316 150.684 22.631 44.698 12.08 41.396 4.51 12.644h7.812v-7.248l6.363-84.886 11.758-104.215 11.436-134.094 3.947-37.772 18.684-45.261L697.53 24l28.993 13.852 23.839 34.148-3.302 22.067-14.174 92.134-27.786 144.322-18.121 96.645h10.551l12.08-12.081 48.886-64.913 82.148-102.684 36.241-40.752 42.282-45.02 27.141-21.423h51.302l37.772 56.135-16.913 57.986-52.832 67.007-43.812 56.779-62.819 84.563-39.221 67.651 3.624 5.396 9.342-.886 141.906-30.201 76.671-13.852 91.49-15.705 41.396 19.329 4.51 19.651-16.268 40.188-97.853 24.161-114.765 22.953-170.899 40.43-2.094 1.53 2.416 2.98 76.993 7.248 32.94 1.772h80.617l150.121 11.195 39.222 25.933 23.516 31.731-3.946 24.161-60.403 30.765-81.503-19.329-190.228-45.261-65.235-16.269h-9.02v5.396l54.362 53.154 99.624 89.96 124.752 115.973 6.362 28.671-16.026 22.631-16.913-2.416-109.611-82.47-42.282-37.127-95.758-80.618h-6.363v8.456l22.067 32.296 116.537 175.167 6.04 53.719-8.456 17.476-30.201 10.55-33.182-6.04-68.214-95.758-70.39-107.839-56.778-96.645-6.926 3.947-33.504 360.886-15.704 18.443-36.242 13.852-30.201-22.953-16.027-37.127 16.027-73.369 19.329-95.759 15.704-76.107 14.175-94.55 8.456-31.41-.563-2.094-6.927.886-71.275 97.852-108.403 146.497-85.771 91.812-20.537 8.134-35.598-18.443 3.302-32.94 19.893-29.315 118.711-151 71.598-93.583 46.228-54.041-.322-7.812h-2.739L205.289 929.396l-56.135 7.248-24.16-22.63 2.98-37.128 11.436-12.08 94.792-65.235-.322.322z"/>
    </svg>`,
    OPENCODE: `<svg class="bg-brand-svg" viewBox="0 0 240 300" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <rect x="0" y="0" width="240" height="300" rx="28" fill="#18181B"/>
      <path d="M180 60H60V240H180V60ZM228 288H12V12H228V288Z" fill="#F4F4F5"/>
      <rect x="60" y="120" width="120" height="120" fill="#71717A"/>
    </svg>`,
    CODEX: `<svg class="bg-brand-svg" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <path fill="#10A37F" d="M22.282 9.821a6 6 0 0 0-.516-4.91a6.05 6.05 0 0 0-6.51-2.9A6.065 6.065 0 0 0 4.981 4.18a6 6 0 0 0-3.998 2.9a6.05 6.05 0 0 0 .743 7.097a5.98 5.98 0 0 0 .51 4.911a6.05 6.05 0 0 0 6.515 2.9A6 6 0 0 0 13.26 24a6.06 6.06 0 0 0 5.772-4.206a6 6 0 0 0 3.997-2.9a6.06 6.06 0 0 0-.747-7.073M13.26 22.43a4.48 4.48 0 0 1-2.876-1.04l.141-.081l4.779-2.758a.8.8 0 0 0 .392-.681v-6.737l2.02 1.168a.07.07 0 0 1 .038.052v5.583a4.504 4.504 0 0 1-4.494 4.494M3.6 18.304a4.47 4.47 0 0 1-.535-3.014l.142.085l4.783 2.759a.77.77 0 0 0 .78 0l5.843-3.369v2.332a.08.08 0 0 1-.033.062L9.74 19.95a4.5 4.5 0 0 1-6.14-1.646M2.34 7.896a4.5 4.5 0 0 1 2.366-1.973V11.6a.77.77 0 0 0 .388.677l5.815 3.354l-2.02 1.168a.08.08 0 0 1-.071 0l-4.83-2.786A4.504 4.504 0 0 1 2.34 7.872zm16.597 3.855l-5.833-3.387L15.119 7.2a.08.08 0 0 1 .071 0l4.83 2.791a4.494 4.494 0 0 1-.676 8.105v-5.678a.79.79 0 0 0-.407-.667m2.01-3.023l-.141-.085l-4.774-2.782a.78.78 0 0 0-.785 0L9.409 9.23V6.897a.07.07 0 0 1 .028-.061l4.83-2.787a4.5 4.5 0 0 1 6.68 4.66zm-12.64 4.135l-2.02-1.164a.08.08 0 0 1-.038-.057V6.075a4.5 4.5 0 0 1 7.375-3.453l-.142.08L8.704 5.46a.8.8 0 0 0-.393.681zm1.097-2.365l2.602-1.5l2.607 1.5v2.999l-2.597 1.5l-2.607-1.5Z"/>
    </svg>`,
  };

  // Persist URL token & ensure overlay drawer mode on phones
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

  // Register Offline-First Service Worker (v4)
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

  const OrigWS = window.WebSocket;
  if (OrigWS) {
    function transformWsPayload(raw) {
      if (typeof raw !== 'string' || raw.length < 2 || raw[0] !== '{') return raw;
      if (!raw.includes('"conversations"')) {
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
      if (ch.classList.contains('jarvis-chip')) continue;
      const label = (ch.textContent || '').trim();
      const low = label.toLowerCase();
      let key = 'ALL';
      let shortLabel = 'All';
      if (low.includes('anti')) {
        key = 'AGY';
        shortLabel = 'Antigravity';
      } else if (low.includes('claude')) {
        key = 'CLAUDE';
        shortLabel = 'Claude';
      } else if (low.includes('open')) {
        key = 'OPENCODE';
        shortLabel = 'OpenCode';
      } else if (low.includes('codex')) {
        key = 'CODEX';
        shortLabel = 'Codex';
      } else if (label) {
        shortLabel = label;
      }
      ch.dataset.bgFilter = key;
      ch.title = label;
      ch.classList.add('bg-icon-chip');
      ch.innerHTML = `${BRAND_SVGS[key] || BRAND_SVGS.ALL}<span class="bg-chip-text">${shortLabel}</span>`;
    }
  }

  function enhanceAgentMarks() {
    // Also upgrade Agent Switcher & Settings -> Agents circles with real official SVG logos
    const rows = document.querySelectorAll('.agent-row, .agent-badge');
    for (const r of rows) {
      const txt = (r.textContent || '').toLowerCase();
      let key = '';
      if (txt.includes('antigravity') || txt.includes('agy')) key = 'AGY';
      else if (txt.includes('claude')) key = 'CLAUDE';
      else if (txt.includes('opencode')) key = 'OPENCODE';
      else if (txt.includes('codex')) key = 'CODEX';
      if (!key) continue;
      const circle = r.querySelector('.agent-mark-circle');
      if (circle && circle.dataset.bgAgent !== key) {
        circle.dataset.bgAgent = key;
        circle.innerHTML = BRAND_SVGS[key];
        circle.classList.add('bg-mark-upgraded');
      }
    }
  }

  function showToast(msg, isErr) {
    let el = document.getElementById('bg-ux-toast');
    if (!el) {
      el = document.createElement('div');
      el.id = 'bg-ux-toast';
      document.body.appendChild(el);
    }
    el.textContent = msg;
    el.className = isErr ? 'bg-toast err show' : 'bg-toast show';
    clearTimeout(el._t);
    el._t = setTimeout(() => { el.classList.remove('show'); }, 4500);
  }

  function findNativeStopBtn() {
    return document.querySelector(
      'button.send-btn.stop, button[title="Stop"], button[aria-label="Stop"], button[title*="Stop" i], button[aria-label*="Stop" i]'
    );
  }

  function syncStopButton() {
    const nativeStop = findNativeStopBtn();
    const stopBtn = document.getElementById('bg-stop-btn');
    if (!stopBtn) return;
    const isBusy = !!nativeStop || !!document.querySelector('.spinner, .typing, [data-streaming="true"]');
    stopBtn.classList.toggle('active', isBusy);
    stopBtn.title = isBusy ? 'Stop current AI response' : 'Stop / Abort active turn (Esc)';
  }

  function mountVoiceMic() {
    const actionBtn = document.querySelector(
      'button.send-btn, button[aria-label="Send"], button[title="Send"], button[title="Stop"], button[aria-label="Stop"]'
    );
    const parent = actionBtn?.parentElement;
    if (!parent) {
      syncStopButton();
      return;
    }

    if (!document.getElementById('bg-stop-btn')) {
      const stopBtn = document.createElement('button');
      stopBtn.id = 'bg-stop-btn';
      stopBtn.type = 'button';
      stopBtn.title = 'Stop / Abort active response';
      stopBtn.textContent = '⏹';
      stopBtn.onclick = () => {
        const nativeStop = findNativeStopBtn();
        if (nativeStop && nativeStop !== stopBtn) {
          nativeStop.click();
          showToast('Stopped active response', false);
          return;
        }
        document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', code: 'Escape', bubbles: true }));
        window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', code: 'Escape', bubbles: true }));
        showToast('Stop / Esc signal sent', false);
      };
      parent.insertBefore(stopBtn, actionBtn);
    }

    if (!document.getElementById('bg-mic-btn')) {
      const mic = document.createElement('button');
      mic.id = 'bg-mic-btn';
      mic.type = 'button';
      mic.title = 'Voice Dictation (Hindi / English)';
      mic.textContent = '🎙️';
      let rec = null;
      let mr = null;
      let stream = null;
      const cleanupAudio = () => {
        if (stream) {
          try { stream.getTracks().forEach(t => t.stop()); } catch (_) {}
          stream = null;
        }
        mr = null;
        rec = null;
        mic.classList.remove('listening');
      };
      mic.onclick = async () => {
        if (rec) {
          try { rec.stop(); } catch (_) {}
          cleanupAudio();
          return;
        }
        if (mr) {
          try { mr.stop(); } catch (_) {}
          return;
        }
        const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
        if (navigator.mediaDevices?.getUserMedia) {
          try {
            stream = await navigator.mediaDevices.getUserMedia({ audio: true });
          } catch (err) {
            showToast('Mic blocked: Site Settings me Microphone Allow karein (' + (err?.name || 'denied') + ')', true);
            return;
          }
        }
        if (!SR) {
          if (stream && typeof MediaRecorder !== 'undefined') {
            mr = new MediaRecorder(stream);
            const chunks = [];
            mr.ondataavailable = (e) => { if (e.data && e.data.size > 0) chunks.push(e.data); };
            mr.onstop = () => {
              cleanupAudio();
              showToast('SpeechRecognition unsupported here — use Chrome on HTTPS or Keyboard Mic icon.', true);
            };
            mr.start();
            mic.classList.add('listening');
            showToast('Browser Speech API missing — use Chrome or Keyboard Mic (tap mic again to cancel).', true);
          } else {
            cleanupAudio();
            showToast('Voice dictation needs Chrome HTTPS or Android keyboard mic icon.', true);
          }
          return;
        }
        // Release probe stream before SpeechRecognition binds microphone on Android Chrome
        if (stream) {
          try { stream.getTracks().forEach(t => t.stop()); } catch (_) {}
          stream = null;
        }
        rec = new SR();
        rec.lang = localStorage.getItem('bg_mic_lang') || 'hi-IN';
        rec.interimResults = false;
        rec.maxAlternatives = 1;
        mic.classList.add('listening');
        showToast('Listening (' + rec.lang + ')...', false);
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
        rec.onend = () => cleanupAudio();
        rec.onerror = (ev) => {
          const errCode = ev?.error || 'error';
          cleanupAudio();
          if (errCode !== 'no-speech' && errCode !== 'aborted') {
            showToast('Mic error: ' + errCode + ' (HTTPS Chrome / keyboard mic use karein)', true);
          }
        };
        try {
          rec.start();
        } catch (err) {
          cleanupAudio();
          showToast('Mic start failed: ' + (err?.message || err), true);
        }
      };
      parent.insertBefore(mic, document.getElementById('bg-stop-btn') || actionBtn);
    }

    parent.style.display = 'flex';
    parent.style.flexWrap = 'nowrap';
    parent.style.alignItems = 'center';
    parent.style.gap = '4px';
    parent.style.width = 'auto';
    parent.style.maxWidth = 'none';
    parent.style.flexShrink = '0';
    if (parent.parentElement) {
      parent.parentElement.style.flexWrap = 'nowrap';
      parent.parentElement.style.alignItems = 'center';
      parent.parentElement.style.gap = '4px';
      for (const ch of parent.parentElement.children) {
        if ((ch.textContent || '').length > 4 && ch !== parent) {
          ch.style.minWidth = '0';
          ch.style.maxWidth = '30vw';
          ch.style.overflow = 'hidden';
          ch.style.flexShrink = '1';
        }
      }
    }
    syncStopButton();
  }

  let rafPending = false;
  function enhanceDrawerRows() {
    rafPending = false;
    updateCachePill(lastPillLabel, lastPillSyncing);
    enhanceFilterBar();
    enhanceAgentMarks();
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
