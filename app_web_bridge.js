/**
 * Thiên Thư — Cầu nối trình duyệt nhẹ (IndexedDB, chọn tệp sách/sao lưu, Media Session).
 * Đã gỡ bỏ hoàn toàn bộ máy VieNeu-TTS ONNX Web cũ.
 */
(function () {
  'use strict';

  const IDB_NAME = 'SachHoiThanhBooksDB';
  const IDB_STORE = 'kv';
  let mediaHandlersRegistered = false;

  function dispatchMediaAction(action) {
    try {
      if (typeof window.__thienThuOnMediaAction === 'function') {
        window.__thienThuOnMediaAction(action);
      }
    } catch (_) {}
  }

  function setupMediaSessionHandlers() {
    if (mediaHandlersRegistered || !('mediaSession' in navigator)) return;
    mediaHandlersRegistered = true;
    const bind = (action, fn) => {
      try {
        navigator.mediaSession.setActionHandler(action, fn);
      } catch (_) {}
    };
    bind('play', () => dispatchMediaAction('play'));
    bind('pause', () => dispatchMediaAction('pause'));
    bind('previoustrack', () => dispatchMediaAction('previous'));
    bind('nexttrack', () => dispatchMediaAction('next'));
    bind('seekbackward', () => dispatchMediaAction('previous'));
    bind('seekforward', () => dispatchMediaAction('next'));
    bind('stop', () => dispatchMediaAction('stop'));
  }

  function updateMediaSession(jsonStr) {
    if (!('mediaSession' in navigator)) return;
    try {
      if (!jsonStr) {
        navigator.mediaSession.metadata = null;
        navigator.mediaSession.playbackState = 'none';
        return;
      }
      const meta = JSON.parse(jsonStr);
      const artworkUrl = new URL(
        meta.artworkPath || 'icons/Icon-512.png',
        document.baseURI
      ).href;
      const artworkType =
        artworkUrl.endsWith('.jpg') || artworkUrl.endsWith('.jpeg')
          ? 'image/jpeg'
          : 'image/png';
      if (typeof MediaMetadata !== 'undefined') {
        navigator.mediaSession.metadata = new MediaMetadata({
          title: meta.bookTitle || 'Thiên Thư',
          artist: `${meta.chapterTitle || ''} • ${meta.voiceName || 'VietTiny-TTS'}`,
          album: 'Thiên Thư',
          artwork: [
            { src: artworkUrl, sizes: '512x512', type: artworkType },
            {
              src: new URL('icons/Icon-192.png', document.baseURI).href,
              sizes: '192x192',
              type: 'image/png',
            },
          ],
        });
      }
      navigator.mediaSession.playbackState = meta.isPlaying ? 'playing' : 'paused';
      setupMediaSessionHandlers();
      if (
        typeof navigator.mediaSession.setPositionState === 'function' &&
        meta.totalSentences > 0
      ) {
        const dur = Math.max(1, meta.totalSentences * 6);
        const pos = Math.min(dur, Math.max(0, (meta.sentenceIndex || 0) * 6));
        navigator.mediaSession.setPositionState({
          duration: dur,
          playbackRate: meta.speed || 1.0,
          position: pos,
        });
      }
    } catch (_) {}
  }

  function pickBookFileWeb() {
    return new Promise((resolve) => {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = '*/*';
      input.style.position = 'fixed';
      input.style.top = '-1000px';
      input.style.opacity = '0';
      document.body.appendChild(input);

      let settled = false;
      const finish = (val) => {
        if (settled) return;
        settled = true;
        if (input.parentNode) input.parentNode.removeChild(input);
        resolve(val);
      };

      input.addEventListener('change', async () => {
        const file = input.files && input.files[0];
        if (!file) {
          finish('');
          return;
        }
        try {
          const ab = await file.arrayBuffer();
          const u8 = new Uint8Array(ab);
          let bin = '';
          const chunk = 0x8000;
          for (let i = 0; i < u8.length; i += chunk) {
            bin += String.fromCharCode.apply(null, u8.subarray(i, i + chunk));
          }
          finish(JSON.stringify({ name: file.name, base64: btoa(bin) }));
        } catch (e) {
          finish(JSON.stringify({ error: String(e) }));
        }
      });

      input.addEventListener('cancel', () => finish(''));
      input.click();
    });
  }

  function openIdb() {
    return new Promise((resolve, reject) => {
      const req = indexedDB.open(IDB_NAME, 1);
      req.onupgradeneeded = () => {
        if (!req.result.objectStoreNames.contains(IDB_STORE)) {
          req.result.createObjectStore(IDB_STORE);
        }
      };
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => reject(req.error);
    });
  }

  async function idbGet(key) {
    try {
      const db = await openIdb();
      return await new Promise((resolve) => {
        const tx = db.transaction(IDB_STORE, 'readonly');
        const req = tx.objectStore(IDB_STORE).get(key);
        req.onsuccess = () => resolve(req.result || '');
        req.onerror = () => resolve('');
      });
    } catch (_) {
      return '';
    }
  }

  async function idbSet(key, val) {
    try {
      const db = await openIdb();
      return await new Promise((resolve) => {
        const tx = db.transaction(IDB_STORE, 'readwrite');
        tx.objectStore(IDB_STORE).put(val, key);
        tx.oncomplete = () => resolve(true);
        tx.onerror = () => resolve(false);
      });
    } catch (_) {
      return false;
    }
  }

  async function idbDelete(key) {
    try {
      const db = await openIdb();
      return await new Promise((resolve) => {
        const tx = db.transaction(IDB_STORE, 'readwrite');
        tx.objectStore(IDB_STORE).delete(key);
        tx.oncomplete = () => resolve(true);
        tx.onerror = () => resolve(false);
      });
    } catch (_) {
      return false;
    }
  }

  function downloadTextFileWeb(fileName, content) {
    try {
      const blob = new Blob([content], { type: 'application/json;charset=utf-8' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = fileName || 'thien_thu_backup.json';
      a.style.display = 'none';
      document.body.appendChild(a);
      a.click();
      setTimeout(() => {
        if (a.parentNode) a.parentNode.removeChild(a);
        try {
          URL.revokeObjectURL(url);
        } catch (_) {}
      }, 1200);
      return true;
    } catch (_) {
      return false;
    }
  }

  function pickTextFileWeb() {
    return new Promise((resolve) => {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = '.json,application/json,text/plain';
      input.style.position = 'fixed';
      input.style.top = '-1000px';
      input.style.opacity = '0';
      document.body.appendChild(input);

      let settled = false;
      const finish = (val) => {
        if (settled) return;
        settled = true;
        if (input.parentNode) input.parentNode.removeChild(input);
        resolve(val);
      };

      input.addEventListener('change', async () => {
        const file = input.files && input.files[0];
        if (!file) {
          finish('');
          return;
        }
        try {
          const text = await file.text();
          finish(text || '');
        } catch (_) {
          finish('');
        }
      });

      input.addEventListener('cancel', () => finish(''));
      input.click();
    });
  }

  window.ThienThuWebBridge = {
    updateMediaSession,
    pickBookFileWeb,
    idbGet,
    idbSet,
    idbDelete,
    downloadTextFileWeb,
    pickTextFileWeb,
  };
})();
