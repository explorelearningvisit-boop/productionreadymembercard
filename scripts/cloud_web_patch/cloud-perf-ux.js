/* BAD GYM Cloud AntiGem Performance, Cache & Mobile UX Parity Engine
 * 1. Registers Offline-First Service Worker (/sw.js) so assets/icons never burn repeat data.
 * 2. Prevents desktop 200px drawer trap on mobile viewports (<= 768px).
 * 3. Caches WS conversation index + recent threads in IndexedDB for instant paint.
 * 4. Hydrates readable chat titles & renders explicit Agent Brand Badges (AGY/OC/CX/CC).
 */
(() => {
  'use strict';

  const MOBILE_MAX = 768;
  const DB_NAME = 'badgym_antigem_cache_v1';
  const STORE_META = 'meta';
  const AGENT_LABEL = { AGY: 'AGY', OPENCODE: 'OC', CODEX: 'CX', CLAUDE: 'CC' };

  // 1. Mobile drawer layout un-trap & persistent token check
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

  // 2. Register Offline-First Service Worker
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('/sw.js', { scope: '/' }).catch(() => {});
    });
  }

  // 3. IndexedDB helper for lightweight conversation list & title caching
  let dbPromise = null;
  function openDb() {
    if (dbPromise) return dbPromise;
    if (!('indexedDB' in window)) return Promise.resolve(null);
    dbPromise = new Promise((resolve) => {
      const req = indexedDB.open(DB_NAME, 1);
      req.onupgradeneeded = () => {
        const db = req.result;
        if (!db.objectStoreNames.contains(STORE_META)) {
          db.createObjectStore(STORE_META);
        }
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

  // Maps for agent & readable titles
  const agentByTitleTime = new Map();
  const agentById = new Map();
  const cachedTitlesById = new Map();
  let extraTitles = {};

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
    const t = (c && c.title ? String(c.title).trim() : '');
    if (t && t !== 'Untitled' && t !== 'Conversation') return t;
    if (c && c.id && extraTitles[c.id]) return extraTitles[c.id];
    if (c && c.subagentRole && String(c.subagentRole).trim()) return String(c.subagentRole).trim();
    if (c && c.id && cachedTitlesById.has(c.id)) return cachedTitlesById.get(c.id);
    return t || 'Untitled';
  }

  function indexConversations(convs) {
    if (!Array.isArray(convs)) return;
    const slim = [];
    for (const c of convs) {
      if (!c || !c.id) continue;
      const newTitle = cleanFallbackTitle(c);
      if (newTitle && newTitle !== c.title) {
        c.title = newTitle;
      }
      if (c.agent) {
        agentById.set(c.id, c.agent);
        agentByTitleTime.set((newTitle || '').toLowerCase(), c.agent);
        if (c.subagentRole) agentByTitleTime.set(String(c.subagentRole).trim().toLowerCase(), c.agent);
      }
      slim.push({
        id: c.id,
        title: newTitle,
        agent: c.agent || 'AGY',
        updatedAt: c.updatedAt || 0,
        stepCount: c.stepCount || 0,
      });
    }
    idbSet('conversations_slim', { ts: Date.now(), items: slim.slice(0, 150) });
    updateCachePill(`⚡ ${slim.length} Cached`, false);
  }

  // 4. Intercept WebSocket /ws messages + detect CS:OFF / sleeping backend cleanly
  let wsConnected = false;
  let cachedSlimList = [];
  const LAUNCHER_URL = 'https://explorelearningvisit-boop.github.io/productionreadymembercard/';

  function showOfflineState(reason) {
    if (wsConnected) return;
    updateCachePill('⏸ Cloud Sleeping', true);
    let bar = document.getElementById('bg-offline-bar');
    if (!bar) {
      bar = document.createElement('div');
      bar.id = 'bg-offline-bar';
      bar.innerHTML = `
        <span>⏸ Codespace Offline (Cached)</span>
        <button type="button" class="bg-wake-btn">Wake ▶</button>
        <button type="button" class="bg-retry-btn">↻ Retry</button>
      `;
      bar.querySelector('.bg-wake-btn').onclick = () => window.open(LAUNCHER_URL, '_blank', 'noopener');
      bar.querySelector('.bg-retry-btn').onclick = () => location.reload();
      document.body.appendChild(bar);
    }
    // Replace stuck "Loading models..." label cleanly
    for (const btn of document.querySelectorAll('button')) {
      if (btn.textContent && btn.textContent.includes('Loading models')) {
        btn.textContent = '⏸ Cloud Offline (Wake CS)';
      }
    }
    // Replace stuck shimmer skeleton in drawer with real cached conversations!
    const drawerList = document.querySelector('.drawer-list');
    const skeleton = drawerList?.querySelector('.sidebar-skeleton');
    if (drawerList && skeleton && !drawerList.querySelector('.bg-offline-list')) {
      skeleton.style.display = 'none';
      const wrap = document.createElement('div');
      wrap.className = 'bg-offline-list';
      const info = document.createElement('div');
      info.className = 'bg-offline-banner';
      info.textContent = cachedSlimList.length
        ? `Offline Cache: ${cachedSlimList.length} chats ready · Wake Codespace to send messages.`
        : 'Codespace is currently stopped (CS:OFF). Wake it via HUD or Launcher to load live chats.';
      wrap.appendChild(info);
      for (const c of cachedSlimList.slice(0, 40)) {
        const tag = AGENT_LABEL[c.agent] || 'AGY';
        const row = document.createElement('div');
        row.className = 'chat-row';
        row.innerHTML = `
          <span class="chat-row-icon bg-agent-badged" data-bg-agent="${c.agent || 'AGY'}">
            <span class="bg-agent-tag">${tag}</span>
          </span>
          <span class="chat-row-main">
            <span class="chat-row-title"></span>
            <span class="chat-row-meta"><span class="chat-row-time">cached</span></span>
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

  idbGet('conversations_slim').then((cached) => {
    if (cached && Array.isArray(cached.items)) {
      cachedSlimList = cached.items;
      for (const c of cached.items) {
        if (c.id && c.agent) agentById.set(c.id, c.agent);
        if (c.title && c.agent) agentByTitleTime.set(String(c.title).toLowerCase(), c.agent);
        if (c.id && c.title) cachedTitlesById.set(c.id, c.title);
      }
      updateCachePill(`⚡ ${cached.items.length} Offline Ready`, true);
      scheduleEnhance();
    }
  });

  setTimeout(() => {
    if (!wsConnected) showOfflineState('timeout');
  }, 3200);

  const OrigWS = window.WebSocket;
  if (OrigWS) {
    function transformWsPayload(raw) {
      if (typeof raw !== 'string' || raw.length < 2 || raw[0] !== '{') return raw;
      if (!raw.includes('"conversations"')) return raw;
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
      const isMainWs = String(url).includes('/ws');
      if (isMainWs) {
        ws.addEventListener('open', () => {
          wsConnected = true;
          clearOfflineState();
        });
        ws.addEventListener('close', () => {
          wsConnected = false;
          setTimeout(() => { if (!wsConnected) showOfflineState('closed'); }, 1500);
        });
        ws.addEventListener('error', () => {
          wsConnected = false;
          setTimeout(() => { if (!wsConnected) showOfflineState('error'); }, 800);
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

  // 5. Render Agent Brand Badges (AGY / OC / CX / CC) & Cache Pill in Drawer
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
      pill.title = 'Tap to refresh browser cache & service worker';
      pill.addEventListener('click', async () => {
        pill.textContent = '↻ Clearing…';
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
    if (title && agentByTitleTime.has(title)) return agentByTitleTime.get(title);
    const accent = (row.getAttribute('style') || '').toLowerCase();
    if (accent.includes('opencode')) return 'OPENCODE';
    if (accent.includes('codex')) return 'CODEX';
    if (accent.includes('claude')) return 'CLAUDE';
    if (accent.includes('agy')) return 'AGY';
    // Respect active filter chip if specific agent selected
    const activeChip = document.querySelector('.filter-chip.on')?.textContent?.trim().toLowerCase();
    if (activeChip === 'opencode') return 'OPENCODE';
    if (activeChip === 'codex') return 'CODEX';
    if (activeChip === 'claude') return 'CLAUDE';
    return 'AGY';
  }

  let rafPending = false;
  function enhanceDrawerRows() {
    rafPending = false;
    updateCachePill(lastPillLabel, lastPillSyncing);
    const rows = document.querySelectorAll('.drawer .chat-row');
    for (const row of rows) {
      const iconBox = row.querySelector('.chat-row-icon');
      if (!iconBox) continue;
      // Preserve Jarvis/Team custom avatars or already badged non-stale rows
      const agent = inferAgentForRow(row);
      const tag = AGENT_LABEL[agent] || 'AGY';
      const existingTag = iconBox.querySelector('.bg-agent-tag');
      if (existingTag && iconBox.dataset.bgAgent === agent) continue;
      // Preserve status dot if present
      const dot = iconBox.querySelector('.chat-row-icon-dot');
      iconBox.classList.add('bg-agent-badged');
      iconBox.dataset.bgAgent = agent;
      iconBox.innerHTML = `<span class="bg-agent-tag">${tag}</span>`;
      if (dot) iconBox.appendChild(dot);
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
