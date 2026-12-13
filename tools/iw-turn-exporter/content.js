(() => {
  if (window.__iwTurnExporterMounted) return;
  window.__iwTurnExporterMounted = true;

  let savedDirHandle = null;
  let isExporting = false;
  let exportCancelled = false;

  // --- IndexedDB persistence for FileSystemDirectoryHandle across reloads ---
  const IDB_NAME = 'iwTurnExporterDB_v1';
  const IDB_STORE = 'handles';
  const IDB_DIR_KEY = 'savedDirHandle';

  function openExporterDb() {
    return new Promise((resolve, reject) => {
      if (!window.indexedDB) return resolve(null);
      try {
        const req = window.indexedDB.open(IDB_NAME, 1);
        req.onupgradeneeded = () => {
          const db = req.result;
          if (!db.objectStoreNames.contains(IDB_STORE)) {
            db.createObjectStore(IDB_STORE);
          }
        };
        req.onsuccess = () => resolve(req.result);
        req.onerror = () => reject(req.error);
      } catch (err) {
        reject(err);
      }
    });
  }

  async function persistDirHandle(handle) {
    let db = null;
    try {
      db = await openExporterDb();
      if (!db) return;
      await new Promise((resolve, reject) => {
        const tx = db.transaction(IDB_STORE, 'readwrite');
        const store = tx.objectStore(IDB_STORE);
        if (handle) store.put(handle, IDB_DIR_KEY);
        else store.delete(IDB_DIR_KEY);
        tx.oncomplete = () => resolve();
        tx.onerror = () => reject(tx.error);
        tx.onabort = () => reject(tx.error || new Error('IDB transaction aborted'));
      });
    } catch (err) {
      console.warn('[IW Turn Exporter] Could not persist folder handle:', err);
    } finally {
      if (db) {
        try { db.close(); } catch (_) {}
      }
    }
  }

  async function loadPersistedDirHandle() {
    let db = null;
    try {
      db = await openExporterDb();
      if (!db) return null;
      const handle = await new Promise((resolve, reject) => {
        const tx = db.transaction(IDB_STORE, 'readonly');
        const req = tx.objectStore(IDB_STORE).get(IDB_DIR_KEY);
        req.onsuccess = () => resolve(req.result || null);
        req.onerror = () => reject(req.error);
      });
      return handle && typeof handle.getFileHandle === 'function' ? handle : null;
    } catch (err) {
      console.warn('[IW Turn Exporter] Could not load persisted folder handle:', err);
      return null;
    } finally {
      if (db) {
        try { db.close(); } catch (_) {}
      }
    }
  }

  // Must be called immediately inside a user click gesture BEFORE async waits expire user activation!
  async function ensureFolderWritePermission(updateFolderBtnUi) {
    if (!savedDirHandle) return false;
    try {
      const perm = await savedDirHandle.queryPermission({ mode: 'readwrite' });
      if (perm === 'granted') {
        if (updateFolderBtnUi) updateFolderBtnUi('granted');
        return true;
      }
      const requested = await savedDirHandle.requestPermission({ mode: 'readwrite' });
      const ok = requested === 'granted';
      if (updateFolderBtnUi) updateFolderBtnUi(ok ? 'granted' : 'prompt');
      return ok;
    } catch (err) {
      console.warn('[IW Turn Exporter] Folder permission check failed:', err);
      return false;
    }
  }

  class ExportCancelledError extends Error {
    constructor() {
      super('Export stopped by user');
      this.name = 'ExportCancelledError';
    }
  }

  const cancelWaiters = new Set();

  function triggerExportCancel() {
    exportCancelled = true;
    for (const wake of Array.from(cancelWaiters)) {
      try { wake(); } catch (_) {}
    }
    cancelWaiters.clear();
  }

  function checkCancelled() {
    if (exportCancelled) throw new ExportCancelledError();
  }

  const sleep = (ms) =>
    new Promise((resolve, reject) => {
      if (exportCancelled) return reject(new ExportCancelledError());
      let settled = false;
      const onCancel = () => {
        if (settled) return;
        settled = true;
        clearTimeout(timer);
        cancelWaiters.delete(onCancel);
        reject(new ExportCancelledError());
      };
      const timer = setTimeout(() => {
        if (settled) return;
        settled = true;
        cancelWaiters.delete(onCancel);
        if (exportCancelled) reject(new ExportCancelledError());
        else resolve();
      }, ms);
      cancelWaiters.add(onCancel);
    });

  async function waitFor(fn, timeoutMs = 4000, intervalMs = 100) {
    const start = Date.now();
    while (Date.now() - start < timeoutMs) {
      checkCancelled();
      try {
        const res = fn();
        if (res) return res;
      } catch (_) {}
      await sleep(intervalMs);
    }
    return null;
  }

  function isVisible(el) {
    if (!el) return false;
    if (el.closest('.visible-false')) return false;
    const style = window.getComputedStyle(el);
    return style.display !== 'none' && style.visibility !== 'hidden' && el.getBoundingClientRect().height > 0;
  }

  function clickEl(el) {
    if (!el) return false;
    const btn = el.matches('button, a, [role="button"], [role="menuitem"]')
      ? el
      : el.querySelector('button, a, [role="button"], [role="menuitem"]') || el;
    btn.click();
    return true;
  }

  function findButtonByTitle(titleSubstr) {
    const lower = titleSubstr.toLowerCase();
    const candidates = Array.from(document.querySelectorAll('[title], [aria-label]'));
    for (const el of candidates) {
      const t = (el.getAttribute('title') || el.getAttribute('aria-label') || '').toLowerCase();
      if (t.includes(lower) && isVisible(el)) {
        return el.matches('button') ? el : (el.querySelector('button') || el);
      }
    }
    return null;
  }

  function findButtonByText(root, textMatch, { exact = false, visibleOnly = true } = {}) {
    const lower = textMatch.toLowerCase();
    const btns = Array.from((root || document).querySelectorAll('button, a, [role="menuitem"], [role="button"]'));
    for (const b of btns) {
      if (visibleOnly && !isVisible(b)) continue;
      const txt = (b.innerText || b.textContent || '').replace(/\s+/g, ' ').trim().toLowerCase();
      if (exact ? txt === lower : txt.includes(lower)) return b;
    }
    return null;
  }

  function getOpenModals() {
    return Array.from(document.querySelectorAll('.modal.in .modal-content, .modal.show .modal-content, .modal-content'))
      .filter((m) => isVisible(m));
  }

  function findModalContaining(textSubstr) {
    const lower = textSubstr.toLowerCase();
    const modals = getOpenModals();
    for (let i = modals.length - 1; i >= 0; i--) {
      const txt = (modals[i].textContent || '').toLowerCase();
      if (txt.includes(lower)) return modals[i];
    }
    return null;
  }

  async function closeModal(modal) {
    if (!modal) return;
    const okBtn = findButtonByText(modal, 'OK', { exact: true });
    if (okBtn) {
      okBtn.click();
      await sleep(250);
      return;
    }
    const closeBtn = modal.querySelector('button.close, [aria-label="Close"]') || findButtonByText(modal, 'Close');
    if (closeBtn) {
      closeBtn.click();
      await sleep(250);
    }
  }

  function extractRichText(el) {
    if (!el) return '';
    if (el.querySelector('p, div, li, h1, h2, h3, h4')) {
      return (el.innerText || el.textContent || '').replace(/\n{3,}/g, '\n\n').trim();
    }
    const clone = el.cloneNode(true);
    clone.querySelectorAll('hr').forEach((hr) => hr.replaceWith('\n---\n'));
    clone.querySelectorAll('br').forEach((br) => br.replaceWith('\n'));
    return (clone.textContent || '').trim();
  }

  function extractHeaderAndTurn() {
    const h3 = document.querySelector('[anvil-role="header3"] .label-text');
    const title = h3 ? h3.textContent.trim() : '';
    let turnNum = null;
    let charName = '';
    const m = title.match(/^(?:.+?\s-\s)?(.+?),\s*turn\s+(\d+)/i);
    if (m) {
      charName = m[1].trim();
      turnNum = m[2];
    } else {
      const m2 = title.match(/turn\s+(\d+)/i);
      if (m2) turnNum = m2[1];
    }
    return { title, charName, turnNum };
  }

  function extractPlayerActionAndOutput() {
    // Locate the main turn narrative richtext
    const richTexts = Array.from(document.querySelectorAll('.anvil-rich-text')).filter((el) => isVisible(el));
    let narrativeEl = null;
    let bestLen = 0;
    for (const rt of richTexts) {
      if (rt.closest('.modal-content')) continue;
      const len = (rt.textContent || '').trim().length;
      if (len > bestLen) {
        bestLen = len;
        narrativeEl = rt;
      }
    }

    const outputText = narrativeEl ? extractRichText(narrativeEl) : '';

    // Player action is the italic secondary-text label directly preceding narrativeEl in the turn column
    let playerAction = '';
    if (narrativeEl) {
      const turnContainer = narrativeEl.closest('.column-panel') || document;
      const labels = Array.from(turnContainer.querySelectorAll('[anvil-role="secondary-text"] .label-text'));
      for (const lbl of labels) {
        if (!isVisible(lbl)) continue;
        // Must appear before narrativeEl in DOM order
        if (!(lbl.compareDocumentPosition(narrativeEl) & Node.DOCUMENT_POSITION_FOLLOWING)) continue;
        const t = lbl.textContent.trim();
        if (!t || /^status text$/i.test(t) || /feedback on the quality/i.test(t) || /first turn hasn't been generated/i.test(t)) continue;
        playerAction = t;
      }
    }

    return { playerAction, outputText };
  }

  function extractSecretInfo() {
    const boxes = Array.from(document.querySelectorAll('[anvil-role="iw-section-box"] .label-text'))
      .filter((el) => !el.closest('.modal-content'));
    for (const box of boxes) {
      const t = (box.textContent || '').trim();
      if (t) return t;
    }
    return '';
  }

  async function readTrackedBoxText(box) {
    if (!box) return '';
    // Expand any HTML <details>
    const details = Array.from(box.querySelectorAll('details'));
    const prevDetails = details.map((d) => d.open);
    details.forEach((d) => { d.open = true; });

    // Expand every collapsed tracked-item row using IW's exact chevron tooltip: "Show this item's value"
    const clickedChevrons = [];
    const chevrons = Array.from(box.querySelectorAll('[title="Show this item\'s value"]'));
    for (const el of chevrons) {
      if (!isVisible(el)) continue;
      const clickTarget = el.matches('button, a') ? el : (el.querySelector('button, a') || el);
      clickTarget.click();
      clickedChevrons.push(clickTarget);
    }
    if (clickedChevrons.length > 0) {
      // Wait for Anvil to finish swapping collapsed previews to full <pre>/<br> bodies
      await waitFor(
        () => box.querySelectorAll('[title="Show this item\'s value"]').length === 0,
        3000,
        100
      );
      await sleep(250);
    }

    // Clone and strip <s> (deleted diff runs when "Show changes" is enabled)
    const clone = box.cloneNode(true);
    clone.querySelectorAll('s').forEach((s) => s.remove());
    // Convert <br> into explicit newlines so multi-line text items preserve every line break
    clone.querySelectorAll('br').forEach((br) => br.replaceWith('\n'));
    // Remove chevron toggle buttons so ▸/▾ noise doesn't leak into text
    clone.querySelectorAll('[title="Hide this item\'s value"], [title="Show this item\'s value"]').forEach((c) => c.remove());

    clone.style.position = 'fixed';
    clone.style.left = '-99999px';
    clone.style.top = '0';
    clone.style.width = '1200px';
    let text = '';
    document.body.appendChild(clone);
    try {
      text = (clone.innerText || clone.textContent || '')
        .replace(/[▾▸]/g, '')
        .replace(/\n{3,}/g, '\n\n')
        .trim();
    } finally {
      clone.remove();
    }

    // Collapse all expanded tracked-item rows cleanly (re-query fresh DOM nodes because Anvil
    // swaps each "Show this item's value" button for a new "Hide this item's value" node)
    for (let pass = 0; pass < 3; pass++) {
      const hideBtns = Array.from(box.querySelectorAll('[title="Hide this item\'s value"]'))
        .filter((el) => isVisible(el));
      if (hideBtns.length === 0) break;
      for (const el of hideBtns) {
        try {
          const clickTarget = el.matches('button, a') ? el : (el.querySelector('button, a') || el);
          clickTarget.click();
        } catch (_) {}
      }
      await waitFor(
        () => Array.from(box.querySelectorAll('[title="Hide this item\'s value"]')).filter((el) => isVisible(el)).length === 0,
        1200,
        80
      );
      await sleep(80);
    }
    details.forEach((d, i) => { d.open = prevDetails[i]; });
    return text;
  }

  async function extractTrackedItems(setStatus) {
    const boxes = Array.from(document.querySelectorAll('[anvil-role="iw-tracked-items-box"]'))
      .filter((el) => !el.closest('.modal-content'));
    const visibleBox = boxes[0] || null;
    const hiddenBox = boxes[1] || null;

    let toggledVisible = false;
    let toggledHidden = false;

    const btnVisible = findButtonByTitle('Show information on tracked items') || findButtonByTitle('Hide information on tracked items');
    const btnHidden = findButtonByTitle('Show hidden tracked items') || findButtonByTitle('Hide hidden tracked items');

    if (visibleBox && (!isVisible(visibleBox) || !(visibleBox.textContent || '').trim())) {
      if (btnVisible) {
        setStatus('Opening Tracked Items…');
        btnVisible.click();
        toggledVisible = true;
        await waitFor(() => isVisible(visibleBox) && (visibleBox.textContent || '').trim().length > 0, 3000);
        await sleep(150);
      }
    }

    if (hiddenBox && (!isVisible(hiddenBox) || !(hiddenBox.textContent || '').trim())) {
      if (btnHidden) {
        setStatus('Opening Hidden Tracked Items…');
        btnHidden.click();
        toggledHidden = true;
        await waitFor(() => isVisible(hiddenBox) && (hiddenBox.textContent || '').trim().length > 0, 3000);
        await sleep(150);
      }
    }

    setStatus('Reading Tracked Items…');
    const visibleText = await readTrackedBoxText(visibleBox);
    const hiddenText = await readTrackedBoxText(hiddenBox);

    // Restore original collapsed state cleanly
    if (toggledHidden) {
      const b = findButtonByTitle('Hide hidden tracked items') || findButtonByTitle('Show hidden tracked items');
      if (b) b.click();
      await sleep(100);
    }
    if (toggledVisible) {
      const b = findButtonByTitle('Hide information on tracked items') || findButtonByTitle('Show information on tracked items');
      if (b) b.click();
      await sleep(100);
    }

    return { visibleText, hiddenText };
  }

  function findDebugSectionPanel(modal, headerBtn) {
    // Try immediately following .anvil-panel-row first, then .anvil-panel-section, then next sibling component
    const row = headerBtn.closest('.anvil-panel-row');
    if (row && row.nextElementSibling) return row.nextElementSibling;
    const section = headerBtn.closest('.anvil-panel-section');
    if (section && section.nextElementSibling) return section.nextElementSibling;
    const comp = headerBtn.closest('.anvil-component');
    if (comp && comp.nextElementSibling) return comp.nextElementSibling;
    return null;
  }

  function getTreeNodeParts(row) {
    const col = row.closest('.anvil-panel-col');
    if (!col) return { col: null, fullTextEl: null, childrenEl: null };
    let fullTextEl = null;
    let childrenEl = null;
    for (const wrapper of Array.from(col.children)) {
      const full = wrapper.querySelector(':scope > [anvil-role="tree-full"]');
      if (full) {
        fullTextEl = full.querySelector('[anvil-role="tree-full-text"] .label-text');
      }
      const ch = wrapper.querySelector(':scope > [anvil-role="tree-children"]');
      if (ch) {
        childrenEl = ch;
      }
    }
    return { col, fullTextEl, childrenEl };
  }

  function getDirectChildTreeRows(container) {
    if (!container) return [];
    const allRows = Array.from(container.querySelectorAll('[anvil-role="tree-row"]'));
    return allRows.filter((r) => {
      let p = r.parentElement;
      while (p && p !== container) {
        if (p.getAttribute('anvil-role') === 'tree-children') return false;
        p = p.parentElement;
      }
      return true;
    });
  }

  let bridgeReqSeq = 0;

  function releaseBridgeLtm() {
    try {
      window.postMessage({ type: 'IW_EXPORTER_RELEASE_LTM' }, window.location.origin);
    } catch (_) {}
  }

  function bridgeCall(reqType, resType, timeoutMs = 1000) {
    return new Promise((resolve) => {
      const reqId = ++bridgeReqSeq;
      let done = false;
      const timer = setTimeout(() => {
        if (done) return;
        done = true;
        window.removeEventListener('message', onMsg);
        resolve(null);
      }, timeoutMs);

      function onMsg(ev) {
        if (ev.source !== window || ev.origin !== window.location.origin || !ev.data || ev.data.type !== resType || ev.data.reqId !== reqId) return;
        if (done) return;
        done = true;
        clearTimeout(timer);
        window.removeEventListener('message', onMsg);
        resolve(ev.data);
      }

      window.addEventListener('message', onMsg);
      window.postMessage({ type: reqType, reqId }, window.location.origin);
    });
  }

  async function waitForBridgeLtm(timeoutMs = 1800) {
    const start = Date.now();
    let lastRes = null;
    while (Date.now() - start < timeoutMs) {
      checkCancelled();
      const res = await bridgeCall('IW_EXPORTER_GET_LTM', 'IW_EXPORTER_GET_LTM_RESULT', 400);
      if (res) lastRes = res;
      if (res && res.ltm && typeof res.ltm === 'object') {
        return { ltm: res.ltm, diag: null };
      }
      await sleep(80);
    }
    if (!lastRes) return { ltm: null, diag: 'LTM bridge did not respond (reload extension & refresh tab)' };
    const h = lastRes.hooks || {};
    return {
      ltm: null,
      diag: `LTM bridge fell back to DOM (dtvBuild=${!!h.dtvBuild}, wdtSummary=${!!h.wdtSummary}, hasDtv=${!!lastRes.hasDtv}, hasWdt=${!!lastRes.hasWdt})`
    };
  }

  function prettyLtmKey(k) {
    const s = String(k || '').replace(/_/g, ' ').trim();
    if (!s) return '';
    return s.charAt(0).toUpperCase() + s.slice(1);
  }

  function formatLtmRecordItem(item) {
    if (item === null || item === undefined) return '';
    if (typeof item !== 'object') return String(item).trim();

    // Format structured LTM records (story arcs, key moments, facts, secrets, lore) cleanly without losing any fields
    const used = new Set();
    const take = (...keys) => {
      for (const k of keys) {
        if (Object.prototype.hasOwnProperty.call(item, k) && item[k] !== null && item[k] !== undefined && item[k] !== '') {
          used.add(k);
          return item[k];
        }
      }
      return null;
    };

    const headParts = [];
    const startTurn = take('start_turn', 'from_turn', 'from');
    const endTurn = take('end_turn', 'to_turn', 'to');
    const rawLevel = take('level', 'kind', 'type');
    const levelMap = { 0: 'chunk', 1: 'chapter', 2: 'arc', 3: 'act', 4: 'book' };
    const level = rawLevel !== null && Object.prototype.hasOwnProperty.call(levelMap, rawLevel) ? levelMap[rawLevel] : rawLevel;
    const turn = take('turn', 'turn_number', 't');

    if (startTurn !== null && endTurn !== null) {
      headParts.push(`Turns ${startTurn}-${endTurn}${level ? ` (${level})` : ''}`);
    } else if (turn !== null) {
      headParts.push(`T${turn}`);
    } else if (level !== null) {
      headParts.push(`(${level})`);
    }

    const day = take('day', 'when', 'time');
    const loc = take('location', 'place');
    if (day !== null || loc !== null) {
      headParts.push(`(${[day !== null ? (typeof day === 'number' ? `Day ${day}` : String(day)) : null, loc].filter(Boolean).join(', ')})`);
    }

    const imp = take('importance', 'stars', 'weight');
    if (typeof imp === 'number' && imp > 0 && imp <= 5) {
      headParts.push('★'.repeat(Math.round(imp)));
    } else if (imp !== null) {
      headParts.push(`[imp:${imp}]`);
    }

    const chars = take('characters', 'actors', 'people');
    if (Array.isArray(chars) && chars.length > 0) {
      headParts.push(`[${chars.join(', ')}]`);
    } else if (typeof chars === 'string') {
      headParts.push(`[${chars}]`);
    }

    const knownTo = take('known_to', 'known_by');
    if (Array.isArray(knownTo) && knownTo.length > 0) {
      headParts.push(`[known to ${knownTo.join(', ')}]`);
    } else if (typeof knownTo === 'string') {
      headParts.push(`[known to ${knownTo}]`);
    }

    const kws = take('keywords', 'tags');
    if (Array.isArray(kws) && kws.length > 0) {
      headParts.push(`[keywords: ${kws.join(', ')}]`);
    } else if (typeof kws === 'string') {
      headParts.push(`[keywords: ${kws}]`);
    }

    const body = take('summary', 'text', 'content', 'description', 'fact', 'detail', 'note', 'event', 'secret', 'lore');

    // Append any remaining unknown scalar/array fields so nothing is ever dropped
    const extras = [];
    for (const [k, v] of Object.entries(item)) {
      if (used.has(k) || v === null || v === undefined || v === '') continue;
      if (Array.isArray(v)) {
        if (v.length > 0) extras.push(`${k}: ${v.map((x) => (typeof x === 'object' ? JSON.stringify(x) : String(x))).join(', ')}`);
      } else if (typeof v === 'object') {
        extras.push(`${k}: ${JSON.stringify(v)}`);
      } else {
        extras.push(`${k}: ${v}`);
      }
    }

    const head = headParts.join(' ');
    const main = body !== null ? String(body).replace(/\r\n/g, '\n').trim() : '';
    const extraStr = extras.length > 0 ? ` [${extras.join(' | ')}]` : '';

    if (head && main) return `${head}: ${main}${extraStr}`;
    if (main) return `${main}${extraStr}`;
    if (head && extraStr) return `${head}:${extraStr}`;
    return JSON.stringify(item);
  }

  function formatLtmObject(ltmObj, headerLines = []) {
    const TOP_ORDER = [
      'story',
      'current_situation',
      'key_moments',
      'characters',
      'plot_threads',
      'secrets',
      'lore',
      'future_notes'
    ];
    const CHAR_ORDER = [
      'names',
      'one_liner',
      'tier',
      'personality',
      'voice',
      'appearance',
      'role',
      'relationship',
      'status',
      'location',
      'developments',
      'facts',
      'appearances',
      'compact',
      'gender',
      'last_seen',
      'first_seen'
    ];
    const PLOT_ORDER = ['keywords', 'status', 'summary'];

    const lines = [...headerLines];

    function sortKeys(keys, preferredOrder, alphaFallback = false) {
      const norm = (s) => String(s).toLowerCase().replace(/\s+/g, '_');
      return [...keys].sort((a, b) => {
        const ia = preferredOrder ? preferredOrder.indexOf(norm(a)) : -1;
        const ib = preferredOrder ? preferredOrder.indexOf(norm(b)) : -1;
        if (ia !== -1 && ib !== -1) return ia - ib;
        if (ia !== -1) return -1;
        if (ib !== -1) return 1;
        return alphaFallback ? String(a).localeCompare(String(b)) : 0;
      });
    }

    function writeEntry(key, val, depth, parentKind = '') {
      const indent = '  '.repeat(depth);
      const label = depth === 0 || parentKind === 'character' || parentKind === 'plot_thread'
        ? prettyLtmKey(key)
        : String(key);

      if (val === null || val === undefined) {
        lines.push(`${indent}${label}: (none)`);
        return;
      }

      if (Array.isArray(val)) {
        if (val.length === 0) {
          lines.push(`${indent}${label} (0 items)`);
          return;
        }
        lines.push(`${indent}${label} (${val.length} items):`);
        const childIndent = '  '.repeat(depth + 1);
        for (const item of val) {
          if (item && typeof item === 'object' && !Array.isArray(item)) {
            lines.push(`${childIndent}${formatLtmRecordItem(item)}`);
          } else {
            lines.push(`${childIndent}- ${String(item).replace(/\r\n/g, '\n').trim()}`);
          }
        }
        return;
      }

      if (typeof val === 'object') {
        const rawKeys = Object.keys(val);
        if (rawKeys.length === 0) {
          lines.push(`${indent}${label} (0 entries)`);
          return;
        }
        lines.push(`${indent}${label} (${rawKeys.length} entries):`);
        const normKey = String(key).toLowerCase().replace(/\s+/g, '_');
        let orderedKeys = rawKeys;
        let nextParentKind = '';
        if (normKey === 'characters') {
          orderedKeys = sortKeys(rawKeys, null, true);
          nextParentKind = 'characters_map';
        } else if (parentKind === 'characters_map') {
          orderedKeys = sortKeys(rawKeys, CHAR_ORDER, false);
          nextParentKind = 'character';
        } else if (normKey === 'plot_threads') {
          orderedKeys = sortKeys(rawKeys, null, true);
          nextParentKind = 'plot_threads_map';
        } else if (parentKind === 'plot_threads_map') {
          orderedKeys = sortKeys(rawKeys, PLOT_ORDER, false);
          nextParentKind = 'plot_thread';
        }
        for (const ck of orderedKeys) {
          writeEntry(ck, val[ck], depth + 1, nextParentKind);
        }
        return;
      }

      const strVal = typeof val === 'boolean' ? (val ? 'True' : 'False') : String(val).replace(/\r\n/g, '\n').trim();
      lines.push(`${indent}${label}: ${strVal}`);
    }

    const topKeys = sortKeys(Object.keys(ltmObj), TOP_ORDER, false);
    for (const k of topKeys) {
      writeEntry(k, ltmObj[k], 0, 'root');
    }
    return lines.join('\n').trim();
  }

  function extractLtmHeaderLines(targets) {
    const headers = [];
    for (const root of targets) {
      const labels = Array.from(root.querySelectorAll('.label-text'));
      for (const lbl of labels) {
        if (lbl.closest('[anvil-role="tree-row"], [anvil-role="tree-full"], [anvil-role="tree-children"]')) continue;
        if (!isVisible(lbl)) continue;
        const txt = (lbl.textContent || '').trim();
        if (txt && !headers.includes(txt)) headers.push(txt);
      }
    }
    return headers;
  }

  function findTreeToggle(row, iconClass) {
    return Array.from(row.querySelectorAll('[anvil-role="tree-toggle"] button'))
      .find((b) => isVisible(b) && b.querySelector(`i.${iconClass}`)) || null;
  }

  async function readFullLtmTree(targets, setStatus) {
    // Wait briefly in case Anvil is still rendering top-level LTM tree rows
    await waitFor(
      () => targets.some((t) => t.querySelector('[anvil-role="tree-row"]')),
      2500,
      100
    );

    const lines = [];
    // Capture any header label (e.g. "Memory to turn 216") outside tree nodes
    for (const root of targets) {
      const labels = Array.from(root.querySelectorAll('.label-text'));
      for (const lbl of labels) {
        if (lbl.closest('[anvil-role="tree-row"], [anvil-role="tree-full"], [anvil-role="tree-children"]')) continue;
        if (!isVisible(lbl)) continue;
        const txt = (lbl.textContent || '').trim();
        if (txt && !lines.includes(txt)) lines.push(txt);
      }
    }

    // Stream depth-first: expand ONE container at a time, read its text/children, then collapse it
    // immediately so Anvil never holds hundreds of expanded widgets in DOM/RAM at once.
    async function walkRow(row, depth, parentLabel = '') {
      checkCancelled();
      if (depth > 6) return;
      const indent = '  '.repeat(depth);
      const keyEl = row.querySelector('[anvil-role~="tree-key"] .label-text');
      const previewEl = row.querySelector('[anvil-role="tree-preview"] .label-text');
      const key = (keyEl?.textContent || '').trim();
      const preview = (previewEl?.textContent || '').trim();
      const isZeroCount = /^\(0\s+(?:item|items|entry|entries)\)$/i.test(preview);
      const isCountPreview = /^\(\d+\s+(?:item|items|entry|entries)\)$/i.test(preview);

      let { fullTextEl, childrenEl } = getTreeNodeParts(row);
      let fullText = (fullTextEl?.textContent || '').replace(/\r\n/g, '\n').trim();
      let childRows = getDirectChildTreeRows(childrenEl);

      // Fast path for empty buckets
      if (isZeroCount && !fullText && childRows.length === 0) {
        lines.push(`${indent}${key || 'Section'} ${preview}`);
        return;
      }

      // Only expand if this row is currently collapsed AND actually needs expansion:
      //  - it is a non-empty container (count preview or existing child rows), OR
      //  - its fullText is empty AND preview is either empty or truncated with "..."
      // Skip short non-truncated scalar fields (Tier, Appearances, Compact, Gender, Last seen, etc.)!
      let didExpand = false;
      const expandBtn = findTreeToggle(row, 'fa-angle-right');
      const isTruncatedPreview = /(?:\.\.\.|…)$/.test(preview);
      const needsExpand = Boolean(expandBtn) && (
        isCountPreview ||
        childRows.length > 0 ||
        (!fullText && (!preview || isTruncatedPreview))
      );

      if (needsExpand) {
        if (depth === 0 && key) {
          setStatus(`Reading LTM: ${key}…`);
        }
        try {
          expandBtn.click();
          didExpand = true;
        } catch (_) {}

        if (didExpand) {
          await waitFor(() => {
            const parts = getTreeNodeParts(row);
            const hasKids = getDirectChildTreeRows(parts.childrenEl).length > 0;
            const hasTxt = Boolean((parts.fullTextEl?.textContent || '').trim());
            const flipped = Boolean(findTreeToggle(row, 'fa-angle-down'));
            return isCountPreview ? hasKids : (hasKids || hasTxt || flipped);
          }, 2500, 15);
          await sleep(15);
          ({ fullTextEl, childrenEl } = getTreeNodeParts(row));
          fullText = (fullTextEl?.textContent || '').replace(/\r\n/g, '\n').trim();
          childRows = getDirectChildTreeRows(childrenEl);
        }
      }

      if (childRows.length > 0) {
        const suffix = isCountPreview ? ` ${preview}` : '';
        lines.push(`${indent}${key || 'Section'}${suffix}:`);
        for (let i = 0; i < childRows.length; i++) {
          if (depth === 0 && childRows.length >= 10 && (i === 0 || (i + 1) % 5 === 0 || i === childRows.length - 1)) {
            setStatus(`Reading LTM: ${key || parentLabel} (${i + 1}/${childRows.length})…`);
          }
          await walkRow(childRows[i], depth + 1, key || parentLabel);
          if ((i + 1) % 15 === 0) await sleep(15);
        }
      } else if (fullText) {
        lines.push(key ? `${indent}${key}: ${fullText}` : `${indent}- ${fullText}`);
      } else if (preview) {
        lines.push(key ? `${indent}${key}: ${preview}` : `${indent}- ${preview}`);
      } else if (key) {
        lines.push(`${indent}${key}`);
      }

      // Immediately collapse this container to keep DOM/RAM tiny
      if (didExpand) {
        const collapseBtn = findTreeToggle(row, 'fa-angle-down');
        if (collapseBtn) {
          try { collapseBtn.click(); } catch (_) {}
          await sleep(10);
        }
      }
    }

    let foundAnyRow = false;
    for (const root of targets) {
      const topRows = getDirectChildTreeRows(root);
      if (topRows.length > 0) {
        foundAnyRow = true;
        for (const topRow of topRows) {
          await walkRow(topRow, 0);
        }
      }
    }
    return foundAnyRow ? lines.join('\n').trim() : '';
  }

  async function expandAndReadDebugSection(modal, headerLabel, { collectChildButtonsOnly = false, expandLtm = false, setStatus = null, diag = null } = {}) {
    const lower = headerLabel.toLowerCase();
    const btns = Array.from(modal.querySelectorAll('button, a, [role="button"]')).filter((b) => isVisible(b));
    const btn =
      btns.find((b) => (b.innerText || b.textContent || '').replace(/\s+/g, ' ').trim().toLowerCase() === lower) ||
      btns.find((b) => (b.innerText || b.textContent || '').replace(/\s+/g, ' ').trim().toLowerCase().startsWith(lower));
    if (!btn) return '';

    // Snapshot currently hidden anvil-components inside modal BEFORE clicking
    const hiddenBefore = new Set(Array.from(modal.querySelectorAll('.anvil-component.visible-false')));

    const icon = btn.querySelector('i.fa');
    const panelGuess = findDebugSectionPanel(modal, btn);
    const looksCollapsed =
      (icon && icon.className.includes('fa-angle-right')) ||
      (panelGuess && !isVisible(panelGuess));

    let clicked = false;
    if (looksCollapsed) {
      btn.click();
      clicked = true;
      await sleep(300);
    }

    // Find newly revealed top-level component(s) inside modal, falling back to structural sibling
    let targetEl = null;
    if (clicked) {
      const newlyRevealed = Array.from(hiddenBefore).filter(
        (el) => !el.classList.contains('visible-false') && isVisible(el)
      );
      // Pick the outermost newly revealed container (not nested inside another newly revealed one)
      const topRevealed = newlyRevealed.filter(
        (el) => !newlyRevealed.some((other) => other !== el && other.contains(el))
      );
      if (topRevealed.length === 1) {
        targetEl = topRevealed[0];
      } else if (topRevealed.length > 1) {
        // Wrap reading across all newly revealed top-level components in DOM order
        targetEl = topRevealed;
      }
    }
    if (!targetEl) {
      targetEl = findDebugSectionPanel(modal, btn);
    }

    let result = '';
    const targets = Array.isArray(targetEl) ? targetEl : (targetEl ? [targetEl] : []);
    if (targets.length > 0) {
      if (collectChildButtonsOnly) {
        // For Active instructions, capture only the instruction & keyword block titles
        const names = [];
        for (const t of targets) {
          const btns = Array.from(t.querySelectorAll('button .button-text'));
          const els = btns.length > 0 ? btns : Array.from(t.querySelectorAll('.label-text'));
          for (const el of els) {
            if (!isVisible(el)) continue;
            const txt = el.textContent.trim();
            if (txt && !names.includes(txt)) names.push(txt);
          }
        }
        result = names.join('\n');
      } else if (expandLtm) {
        // Fast path: read the already-loaded LTM dict straight from memory via page-bridge.js (<50ms, 0 clicks!)
        setStatus('Reading full LTM from memory…');
        const { ltm: bridgeLtm, diag: bridgeDiag } = await waitForBridgeLtm(1800);
        if (bridgeLtm) {
          setStatus('✓ Full LTM read from memory!');
          const headers = extractLtmHeaderLines(targets);
          result = formatLtmObject(bridgeLtm, headers);
        } else {
          if (bridgeDiag && diag) diag.push(bridgeDiag);
          // Safe fallback: streaming DOM walker if bridge didn't capture
          const treeText = await readFullLtmTree(targets, setStatus || (() => {}));
          if (treeText) {
            result = treeText;
          } else {
            const chunks = targets
              .map((t) => (t.innerText || t.textContent || '').replace(/\n{3,}/g, '\n\n').trim())
              .filter(Boolean);
            result = chunks.join('\n\n');
          }
        }
      } else {
        const chunks = [];
        for (const t of targets) {
          const details = Array.from(t.querySelectorAll('details'));
          const prev = details.map((d) => d.open);
          details.forEach((d) => { d.open = true; });
          const txt = (t.innerText || t.textContent || '').replace(/\n{3,}/g, '\n\n').trim();
          details.forEach((d, i) => { d.open = prev[i]; });
          if (txt) chunks.push(txt);
        }
        result = chunks.join('\n\n');
      }
    }

    if (clicked) {
      btn.click();
      await sleep(120);
    }
    return result;
  }

  async function extractWorldDebug(setStatus, diag, { includeFullLtm = false } = {}) {
    const out = {
      activeInstructions: '',
      evaluation: '',
      thinking: '',
      triggers: '',
      pawscript: '',
      ltm: ''
    };

    const debugBtn =
      findButtonByTitle('World debug tools') ||
      Array.from(document.querySelectorAll('button')).find(
        (b) => isVisible(b) && b.querySelector('.fa-bug')
      );
    if (!debugBtn) {
      diag.push('World debug tools button not found/visible');
      return out;
    }

    if (includeFullLtm) {
      await bridgeCall('IW_EXPORTER_PREPARE_LTM', 'IW_EXPORTER_PREPARE_LTM_ACK', 500);
    }

    try {
      setStatus('Opening World Debug Tools…');
      debugBtn.click();

      // Wait up to 12s (long-term memory server call on 200+ turn saves can take several seconds)
      const modal = await waitFor(
        () =>
          findModalContaining('World debug tools') ||
          findModalContaining('Active instructions') ||
          findModalContaining('Model thinking') ||
          findModalContaining('No world debug data available'),
        12000,
        150
      );
      if (!modal) {
        diag.push('World debug modal did not appear within 12s');
        return out;
      }

      // Wait for debug buttons (or settings picker / empty notice) inside modal to finish rendering
      await waitFor(
        () =>
          findButtonByText(modal, 'Active instructions', { exact: true }) ||
          findButtonByText(modal, 'Triggers', { exact: true }) ||
          findButtonByText(modal, 'Evaluation', { exact: true }) ||
          findButtonByText(modal, 'Model thinking', { exact: true }) ||
          findButtonByText(modal, 'PawScript', { exact: true }) ||
          findButtonByText(modal, 'Long term memory', { exact: false }) ||
          (modal.textContent || '').includes('No world debug data available') ||
          (modal.textContent || '').includes('Select the extra information to make visible') ||
          (modal.textContent || '').includes('Here be dragons'),
        8000,
        150
      );
      await sleep(300);

      const modalTxt = modal.textContent || '';
      const isDebugSettingsPicker =
        modalTxt.includes('Select the extra information to make visible') ||
        modalTxt.includes('Here be dragons');

      if (isDebugSettingsPicker) {
        diag.push('World debug tools options are disabled in Infinite Worlds — open World debug tools and enable all 6 options for full turn exports');
      } else {
        setStatus('Reading Debug Sections…');
        out.activeInstructions = await expandAndReadDebugSection(modal, 'Active instructions', { collectChildButtonsOnly: true });
        out.evaluation = await expandAndReadDebugSection(modal, 'Evaluation');
        out.thinking = await expandAndReadDebugSection(modal, 'Model thinking');
        out.triggers = await expandAndReadDebugSection(modal, 'Triggers');
        out.pawscript = await expandAndReadDebugSection(modal, 'PawScript');
        const hasLtmBtn = Boolean(findButtonByText(modal, 'Long term memory', { exact: false }));
        out.ltm = await expandAndReadDebugSection(modal, 'Long term memory', {
          expandLtm: includeFullLtm,
          setStatus,
          diag
        });

        if (includeFullLtm && !hasLtmBtn) {
          diag.push('Long term memory section not visible — enable "Long term memory" in Infinite Worlds World debug tools');
        }
        if (
          !out.evaluation &&
          !out.thinking &&
          !out.triggers &&
          !out.activeInstructions &&
          !out.pawscript &&
          !out.ltm &&
          !modalTxt.includes('No world debug data available')
        ) {
          diag.push('Debug modal opened but no enabled debug sections were found (check World debug tools settings in Infinite Worlds)');
        }
      }

      await closeModal(modal);
      await sleep(250);
      return out;
    } finally {
      if (includeFullLtm) releaseBridgeLtm();
    }
  }

  function extractCostModalText(costModal) {
    const lines = [];
    const seen = new Set();
    const els = Array.from(costModal.querySelectorAll('.label-text, .button-text'));
    for (const el of els) {
      const t = (el.textContent || '').trim();
      if (!t || seen.has(t)) continue;
      if (/^The cost breakdown below/i.test(t) || /^AI providers charge/i.test(t) || /^OK$/i.test(t) || /^×?\s*Close$/i.test(t) || /^\{'images':/.test(t)) continue;
      seen.add(t);
      lines.push(t);
    }
    return lines.join('\n').replace(/\n{3,}/g, '\n\n').trim();
  }

  async function extractCostBreakdown(turnNum, setStatus, diag) {
    const creditsBtn = document.querySelector('.iw-top-bar__credits');
    if (!creditsBtn) {
      diag.push('Top-bar credits button not found');
      return '';
    }

    setStatus('Opening Credit Activity…');
    creditsBtn.click();
    await sleep(350);

    // Click "Credit activity" in the .iw-top-bar-menu dropdown
    const activityItem = await waitFor(() => {
      const menu = document.querySelector('.iw-top-bar-menu');
      const scope = menu || document;
      const candidates = Array.from(scope.querySelectorAll('button, a, [role="menuitem"], .iw-top-bar-menu__item'));
      for (const el of candidates) {
        if (!isVisible(el)) continue;
        const txt = (el.innerText || el.textContent || '').replace(/\s+/g, ' ').trim().toLowerCase();
        if (txt.includes('credit activity')) return el;
      }
      return null;
    }, 3500);

    if (!activityItem) {
      diag.push('Credit activity menu item not found');
      creditsBtn.click();
      return '';
    }
    activityItem.click();

    const activityModal = await waitFor(() => findModalContaining('Credit activity'), 8000, 150);
    if (!activityModal) {
      diag.push('Credit activity modal did not appear');
      return '';
    }

    // Wait for transaction list or type filter dropdown to load (page 1 may have only Bonus/Purchase rows initially)
    const hasAnyContent = await waitFor(
      () =>
        Boolean(activityModal.querySelector('select')) ||
        /\b\d+\s+credits\b/i.test(activityModal.textContent || '') ||
        Array.from(activityModal.querySelectorAll('button')).some(
          (b) => (b.textContent || '').trim().toLowerCase() === 'cost breakdown'
        ),
      8000,
      150
    );
    if (!hasAnyContent) {
      diag.push('Credit activity rows did not load');
      await closeModal(activityModal);
      return '';
    }
    await sleep(250);

    // Auto-switch the "All types" filter dropdown to "Turns" / "Turns only" so Bonus/Purchase rows don't crowd out turns
    const typeSelect = activityModal.querySelector('select');
    if (typeSelect && typeSelect.options && typeSelect.options.length > 0) {
      const turnOpt = Array.from(typeSelect.options).find((o) =>
        /\bturns?\b/i.test((o.textContent || o.label || o.value || '').trim())
      );
      if (turnOpt && typeSelect.value !== turnOpt.value) {
        setStatus('Filtering Credit Activity to Turns…');
        const hadNonTurnBefore = /\b(bonus credits|credit purchase|purchased|subscription|refund|top[- ]?up)\s*:/i.test(
          activityModal.textContent || ''
        );
        typeSelect.value = turnOpt.value;
        turnOpt.selected = true;
        typeSelect.dispatchEvent(new Event('input', { bubbles: true }));
        typeSelect.dispatchEvent(new Event('change', { bubbles: true }));
        await waitFor(
          () => {
            const txt = activityModal.textContent || '';
            const hasTurn = /\bTurn\s+\d+\s*:/i.test(txt);
            const hasNonTurn = /\b(bonus credits|credit purchase|purchased|subscription|refund|top[- ]?up)\s*:/i.test(txt);
            return hadNonTurnBefore ? (hasTurn && !hasNonTurn) : hasTurn;
          },
          4500,
          120
        );
        await sleep(350);
      }
    }

    // Helper: find visible single-row toggle elements matching "Turn <N>:" (strictly ignores Bonus credits / Purchases)
    function findTurnToggles() {
      const els = Array.from(activityModal.querySelectorAll('a, button, [role="button"]')).filter((el) => isVisible(el));
      const matches = [];
      for (const el of els) {
        const txt = (el.innerText || el.textContent || '').replace(/\s+/g, ' ').trim();
        const m = txt.match(/^[▸▾>›\s]*Turn\s+(\d+)\s*:/i);
        if (m) {
          matches.push({ el, num: m[1], txt });
        }
      }
      // Fallback: if row text lives in a sibling label next to an icon-only toggle, locate via each Cost breakdown button's single-row card
      if (matches.length === 0) {
        const btns = Array.from(activityModal.querySelectorAll('button')).filter(
          (b) => (b.textContent || '').trim().toLowerCase() === 'cost breakdown'
        );
        for (const b of btns) {
          let node = b.parentElement;
          let card = node;
          while (node && node !== activityModal) {
            const cCount = Array.from(node.querySelectorAll('button')).filter(
              (x) => (x.textContent || '').trim().toLowerCase() === 'cost breakdown'
            ).length;
            if (cCount > 1) break;
            const rowText = (node.innerText || node.textContent || '');
            const nonTurnHits = (rowText.match(/\b(Bonus credits|Credit purchase|Purchased|Subscription|Refund)\s*:/gi) || []).length;
            if (nonTurnHits > 0) break;
            card = node;
            if (/\bTurn\s+\d+\s*:/i.test(rowText)) break;
            node = node.parentElement;
          }
          const cardTxt = (card?.innerText || card?.textContent || '').replace(/\s+/g, ' ').trim();
          const m = cardTxt.match(/\bTurn\s+(\d+)\s*:/i);
          if (m) {
            const toggle =
              card.querySelector('a.link, a') ||
              card.querySelector('.fa-angle-right, .fa-angle-down')?.closest('a, button, div');
            if (toggle) matches.push({ el: toggle, num: m[1], txt: `Turn ${m[1]}` });
          }
        }
      }
      return matches;
    }

    // Helper: find the narrowest card container for a Turn toggle without ever climbing into a multi-row container
    function findCardForToggle(toggleEl) {
      let node = toggleEl.parentElement;
      let best = node;
      while (node && node !== activityModal) {
        const turnHeaderCount = Array.from(node.querySelectorAll('a, button, [role="button"]')).filter((x) => {
          const t = (x.innerText || x.textContent || '').replace(/\s+/g, ' ').trim();
          return /^[▸▾>›\s]*(Turn\s+\d+|Bonus credits|Credit purchase|Purchased|Subscription|Refund)\s*:/i.test(t);
        }).length;
        if (turnHeaderCount > 1) break;
        const costBtnCount = Array.from(node.querySelectorAll('button')).filter(
          (x) => (x.textContent || '').trim().toLowerCase() === 'cost breakdown'
        ).length;
        if (costBtnCount > 1) break;
        best = node;
        if (costBtnCount === 1) break;
        node = node.parentElement;
      }
      return best;
    }

    // Locate the matching Turn row; click "Show more" up to 2 times if the target turn is further down
    let targetEntry = null;
    for (let attempt = 0; attempt < 3; attempt++) {
      const toggles = findTurnToggles();
      if (turnNum) {
        targetEntry = toggles.find((t) => t.num === String(turnNum)) || null;
      }
      if (targetEntry) break;
      if (!turnNum && toggles.length > 0) {
        targetEntry = toggles[0];
        break;
      }
      const showMore = findButtonByText(activityModal, 'Show more');
      if (showMore && attempt < 2) {
        const prevCount = toggles.length;
        showMore.click();
        await waitFor(() => findTurnToggles().length > prevCount, 3500, 120);
        await sleep(250);
      } else {
        break;
      }
    }

    // If exact turnNum wasn't found, fall back to the most recent Turn row (never a Bonus/Purchase row)
    if (!targetEntry) {
      const toggles = findTurnToggles();
      if (toggles.length > 0) {
        targetEntry = toggles[0];
      }
    }

    let costText = '';
    if (targetEntry) {
      let targetCard = findCardForToggle(targetEntry.el);
      const getCardCostBtn = (card) =>
        card
          ? Array.from(card.querySelectorAll('button')).find(
              (b) => (b.textContent || '').trim().toLowerCase() === 'cost breakdown'
            ) || null
          : null;

      let targetCostBtn = getCardCostBtn(targetCard);
      if (!targetCostBtn || !isVisible(targetCostBtn)) {
        targetEntry.el.click();
        await waitFor(() => {
          targetCard = findCardForToggle(targetEntry.el);
          targetCostBtn = getCardCostBtn(targetCard);
          return Boolean(targetCostBtn && isVisible(targetCostBtn));
        }, 3500, 100);
        await sleep(200);
      }

      // Also capture AI model label from the expanded transaction row when present
      let aiModelLine = '';
      if (targetCard) {
        const mModel = (targetCard.innerText || targetCard.textContent || '').match(/AI model:\s*([^\n\r]+)/i);
        if (mModel) aiModelLine = `AI model: ${mModel[1].trim()}`;
      }

      if (targetCostBtn && isVisible(targetCostBtn)) {
        setStatus('Reading Cost Breakdown…');
        targetCostBtn.click();
        const costModal = await waitFor(() => findModalContaining('Total turn cost'), 5000);
        if (costModal) {
          await sleep(250);
          costText = extractCostModalText(costModal);
          if (aiModelLine && costText && !/^AI model:/im.test(costText)) {
            costText = `${aiModelLine}\n${costText}`;
          }
          await closeModal(costModal);
          await sleep(250);
        } else {
          diag.push('Total turn cost modal did not appear');
        }
      } else {
        diag.push(`Could not find Cost breakdown button for ${targetEntry.txt}`);
      }
    } else {
      diag.push('No Turn rows found in Credit activity');
    }

    await closeModal(activityModal);
    await sleep(200);
    return costText;
  }

  function buildTurnDump({ header, playerAction, outputText, secretInfo, debug, tracked, costText }) {
    const parts = [];
    parts.push(`Player Action:\n${playerAction || '(none)'}`);
    parts.push(`Output:\n${header.title ? header.title + '\n\n' : ''}${outputText || '(none)'}`);
    parts.push(`Secret Info:\n${secretInfo || '(none)'}`);
    parts.push(`Evaluation:\n${debug.evaluation || '(none)'}`);
    parts.push(`Model Thinking:\n${debug.thinking || '(none)'}`);
    if (debug.activeInstructions) {
      parts.push(`Active Instructions:\n${debug.activeInstructions}`);
    }
    if (costText) {
      parts.push(`Cost Breakdown:\n${costText}`);
    }
    parts.push(`Triggers:\n${debug.triggers || '(none)'}`);
    parts.push(`PawScript:\n${debug.pawscript || '(none)'}`);
    if (debug.ltm) {
      parts.push(`Long Term Memory:\n${debug.ltm}`);
    }
    parts.push(
      `Trackers:\n\nTracked Items\n${tracked.visibleText || '(none)'}\n\nHidden Tracked Items\n${tracked.hiddenText || '(none)'}`
    );
    return parts.join('\n\n') + '\n';
  }

  async function saveOutput(filename, content, { copyToClipboard = true, mimeType = 'text/plain;charset=utf-8' } = {}) {
    // 1. Direct write to chosen folder (Chrome / Edge File System Access API)
    if (savedDirHandle) {
      try {
        const perm = await savedDirHandle.queryPermission({ mode: 'readwrite' });
        if (perm === 'granted' || (await savedDirHandle.requestPermission({ mode: 'readwrite' })) === 'granted') {
          const fh = await savedDirHandle.getFileHandle(filename, { create: true });
          const writable = await fh.createWritable();
          await writable.write(content);
          await writable.close();
          return `Saved to ${savedDirHandle.name}/${filename}`;
        }
      } catch (err) {
        console.warn('[IW Turn Exporter] Direct folder save failed, falling back to download:', err);
      }
    }

    // 2. Fallback: browser download
    const blob = new Blob([content], { type: mimeType });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 5000);

    if (copyToClipboard) {
      try {
        await navigator.clipboard.writeText(content);
        return `Downloaded ${filename} + copied!`;
      } catch (_) {}
    }
    return `Downloaded ${filename}!`;
  }

  // ==================== Selective LTM Patcher (v1.2.0) ====================

  function normLtmKey(s) {
    return String(s || '')
      .toLowerCase()
      .replace(/[\s_-]+/g, ' ')
      .trim();
  }

  function extractLtmItemBody(item) {
    if (item === null || item === undefined) return '';
    if (typeof item !== 'object') return String(item);
    const bodyKeys = ['summary', 'text', 'content', 'description', 'fact', 'detail', 'note', 'event', 'secret', 'lore'];
    for (const k of bodyKeys) {
      if (Object.prototype.hasOwnProperty.call(item, k) && item[k] !== null && item[k] !== undefined) {
        return String(item[k]);
      }
    }
    return formatLtmRecordItem(item);
  }

  function resolveObjKey(obj, seg) {
    if (!obj || typeof obj !== 'object' || Array.isArray(obj)) return null;
    if (Object.prototype.hasOwnProperty.call(obj, seg)) return seg;
    const want = normLtmKey(seg);
    for (const k of Object.keys(obj)) {
      if (normLtmKey(k) === want) return k;
    }
    return null;
  }

  function getEditableNodeParts(row) {
    const col = row ? row.closest('.anvil-panel-col') : null;
    const res = {
      col,
      fullEl: null,
      fullTextEl: null,
      editBtn: null,
      textarea: null,
      saveBtn: null,
      cancelBtn: null,
      trashBtn: null,
      childrenEl: null
    };
    if (!col) return res;

    const trashIcon = row.querySelector('i.fa-trash');
    if (trashIcon) {
      const btn = trashIcon.closest('button');
      if (btn) res.trashBtn = btn;
    }

    for (const wrapper of Array.from(col.children)) {
      if (wrapper.contains(row)) continue;
      const ch = wrapper.matches('[anvil-role="tree-children"]')
        ? wrapper
        : wrapper.querySelector(':scope > [anvil-role="tree-children"]');
      if (ch) {
        res.childrenEl = ch;
        continue;
      }
      const full = wrapper.matches('[anvil-role="tree-full"]')
        ? wrapper
        : wrapper.querySelector(':scope > [anvil-role="tree-full"]');
      if (full) {
        res.fullEl = full;
        res.fullTextEl = full.querySelector('[anvil-role="tree-full-text"] .label-text');
        res.editBtn = full.querySelector('[anvil-role="tree-edit"] button');
        continue;
      }
      const ta = wrapper.matches('textarea.anvil-text-area, textarea')
        ? wrapper
        : wrapper.querySelector('textarea.anvil-text-area, textarea');
      if (ta && !res.textarea) {
        res.textarea = ta;
        continue;
      }
      const btns = Array.from(wrapper.querySelectorAll('button'));
      for (const b of btns) {
        const t = (b.innerText || b.textContent || '').replace(/\s+/g, ' ').trim().toLowerCase();
        if (t === 'save' && !res.saveBtn) res.saveBtn = b;
        else if (t === 'cancel' && !res.cancelBtn) res.cancelBtn = b;
      }
    }
    return res;
  }

  function setTextareaValue(ta, value) {
    const proto = Object.getOwnPropertyDescriptor(window.HTMLTextAreaElement.prototype, 'value');
    if (proto && typeof proto.set === 'function') {
      proto.set.call(ta, value);
    } else {
      ta.value = value;
    }
    ta.focus();
    ta.dispatchEvent(new Event('input', { bubbles: true }));
    ta.dispatchEvent(new Event('change', { bubbles: true }));
  }

  async function expandTreeRow(row, expectChildren = false) {
    const expandBtn = findTreeToggle(row, 'fa-angle-right');
    if (!expandBtn) return false;
    expandBtn.click();
    await waitFor(() => {
      const parts = getEditableNodeParts(row);
      const flipped = Boolean(findTreeToggle(row, 'fa-angle-down'));
      if (expectChildren) {
        return getDirectChildTreeRows(parts.childrenEl).length > 0 || flipped;
      }
      return (
        flipped ||
        isVisible(parts.fullEl) ||
        isVisible(parts.textarea) ||
        getDirectChildTreeRows(parts.childrenEl).length > 0
      );
    }, 3500, 30);
    await sleep(60);
    return true;
  }

  async function collapseTreeRow(row) {
    const collapseBtn = findTreeToggle(row, 'fa-angle-down');
    if (!collapseBtn) return;
    try { collapseBtn.click(); } catch (_) {}
    await sleep(40);
  }

  function findRowByKeyInContainer(container, segment) {
    const want = normLtmKey(segment);
    const rows = getDirectChildTreeRows(container);
    for (const r of rows) {
      const keyEl = r.querySelector('[anvil-role~="tree-key"] .label-text');
      const keyTxt = (keyEl?.textContent || '').trim();
      if (normLtmKey(keyTxt) === want) return r;
    }
    return null;
  }

  async function openEditableLtmModal(setStatus) {
    try {
      let modal =
        findModalContaining('World debug tools') ||
        findModalContaining('Long term memory') ||
        findModalContaining('Memory to turn');

      if (!modal) {
        const debugBtn =
          findButtonByTitle('World debug tools') ||
          Array.from(document.querySelectorAll('button')).find((b) => isVisible(b) && b.querySelector('.fa-bug'));
        if (!debugBtn) {
          throw new Error('World debug tools button not found (open an active game turn first).');
        }
        await bridgeCall('IW_EXPORTER_PREPARE_LTM', 'IW_EXPORTER_PREPARE_LTM_ACK', 500);
        setStatus('Opening World Debug Tools…');
        debugBtn.click();
        modal = await waitFor(
          () =>
            findModalContaining('World debug tools') ||
            findModalContaining('Long term memory') ||
            findModalContaining('Active instructions'),
          12000,
          150
        );
        if (!modal) throw new Error('World Debug Tools modal did not open.');
        await waitFor(
          () =>
            findButtonByText(modal, 'Long term memory', { exact: false }) ||
            findButtonByText(modal, 'Active instructions', { exact: true }) ||
            findButtonByText(modal, 'Triggers', { exact: true }) ||
            findButtonByText(modal, 'Evaluation', { exact: true }) ||
            findButtonByText(modal, 'Model thinking', { exact: true }) ||
            findButtonByText(modal, 'PawScript', { exact: true }) ||
            (modal.textContent || '').includes('No world debug data available') ||
            (modal.textContent || '').includes('Select the extra information to make visible') ||
            (modal.textContent || '').includes('Here be dragons'),
          8000,
          150
        );
        await sleep(250);
      } else {
        await bridgeCall('IW_EXPORTER_PREPARE_LTM', 'IW_EXPORTER_PREPARE_LTM_ACK', 500);
      }

      // Expand "Long term memory" section if collapsed
      const ltmBtn = findButtonByText(modal, 'Long term memory', { exact: false });
      const hasTreeAlready = Boolean(modal.querySelector('[anvil-role="tree-row"]'));
      if (!ltmBtn && !hasTreeAlready) {
        await closeModal(modal);
        throw new Error(
          'Long Term Memory is not enabled in Infinite Worlds. Open Infinite Worlds → World debug tools and check "Long term memory", then try again.'
        );
      }
      if (ltmBtn) {
        const icon = ltmBtn.querySelector('i.fa');
        const panelGuess = findDebugSectionPanel(modal, ltmBtn);
        const looksCollapsed =
          (icon && icon.className.includes('fa-angle-right')) ||
          (panelGuess && !isVisible(panelGuess));
        if (looksCollapsed) {
          setStatus('Opening Long Term Memory…');
          ltmBtn.click();
          await sleep(350);
        }
      }

      // If viewing an older turn, automatically click "Edit the latest memory" if present
      const editLatestBtn = findButtonByText(modal, 'Edit the latest memory', { exact: false });
      if (editLatestBtn && isVisible(editLatestBtn)) {
        await bridgeCall('IW_EXPORTER_PREPARE_LTM', 'IW_EXPORTER_PREPARE_LTM_ACK', 500);
        setStatus('Switching to latest editable memory…');
        editLatestBtn.click();
        await sleep(600);
        await waitFor(() => {
          const latestModal = findModalContaining('Memory to turn') || modal;
          return latestModal && latestModal.querySelector('[anvil-role="tree-row"]');
        }, 8000, 150);
        modal = findModalContaining('Memory to turn') || modal;
      }

      // Wait for tree rows to render
      const treeReady = await waitFor(() => modal.querySelector('[anvil-role="tree-row"]'), 6000, 100);
      if (!treeReady) {
        throw new Error('Long term memory tree did not load inside modal.');
      }

      // Locate the immediate tree container holding top-level rows (Story, Current situation, etc.)
      const firstRow = modal.querySelector('[anvil-role="tree-row"]');
      let ltmRoot = modal;
      if (firstRow) {
        let p = firstRow.parentElement;
        while (p && p !== modal) {
          const directRows = getDirectChildTreeRows(p);
          if (directRows.length >= 2) {
            ltmRoot = p;
            break;
          }
          p = p.parentElement;
        }
      }

      const { ltm: bridgeLtm } = await waitForBridgeLtm(2200);
      return { modal, ltmRoot, bridgeLtm };
    } finally {
      releaseBridgeLtm();
    }
  }

  function parseLtmPatchJson(rawText) {
    let parsed;
    try {
      parsed = JSON.parse(rawText);
    } catch (err) {
      throw new Error(`Invalid JSON: ${err.message}`);
    }
    const edits = Array.isArray(parsed) ? parsed : (parsed && Array.isArray(parsed.edits) ? parsed.edits : null);
    if (!edits || edits.length === 0) {
      throw new Error('Patch JSON must contain a non-empty "edits" array.');
    }
    return edits.map((raw, i) => {
      if (!raw || typeof raw !== 'object') {
        throw new Error(`Edit #${i + 1} must be an object.`);
      }
      const path = Array.isArray(raw.path)
        ? raw.path.map((s) => String(s))
        : (typeof raw.path === 'string' ? raw.path.split('.').map((s) => s.trim()).filter(Boolean) : null);
      if (!path || path.length === 0) {
        throw new Error(`Edit #${i + 1} is missing a valid "path" array.`);
      }
      const hasDelete = Boolean(raw.delete);
      const hasSet = Object.prototype.hasOwnProperty.call(raw, 'set');
      const hasFindReplace = Object.prototype.hasOwnProperty.call(raw, 'find') && Object.prototype.hasOwnProperty.call(raw, 'replace');
      if (!hasDelete && !hasSet && !hasFindReplace) {
        throw new Error(`Edit #${i + 1} (${path.join(' → ')}) must specify "set", "find"+"replace", or "delete": true.`);
      }
      return {
        origOrder: i,
        path,
        match: raw.match !== undefined && raw.match !== null ? String(raw.match) : null,
        index: typeof raw.index === 'number' ? raw.index : null,
        all: Boolean(raw.all),
        delete: hasDelete,
        set: hasSet ? String(raw.set) : null,
        find: hasFindReplace ? String(raw.find) : null,
        replace: hasFindReplace ? String(raw.replace) : null,
        replaceAll: Boolean(raw.replaceAll)
      };
    });
  }

  function computeReplacementText(currentText, op) {
    const before = String(currentText ?? '');
    if (op.set !== null) return { changed: op.set !== before, after: op.set, error: null };
    if (op.find !== null) {
      if (!before.includes(op.find)) {
        return { changed: false, after: before, error: `Substring "${op.find.slice(0, 40)}" not found in current value` };
      }
      const after = op.replaceAll ? before.split(op.find).join(op.replace) : before.replace(op.find, op.replace);
      return { changed: after !== before, after, error: null };
    }
    return { changed: false, after: before, error: 'Unsupported edit operation' };
  }

  function planLtmEdits(edits, bridgeLtm) {
    const planned = [];
    for (const op of edits) {
      const pathStr = op.path.join(' → ');
      // Guard known read-only field: Characters -> <Name> -> Names
      if (op.path.length >= 3 && normLtmKey(op.path[0]) === 'characters' && normLtmKey(op.path[2]) === 'names') {
        planned.push({
          op,
          pathStr,
          status: 'error',
          error: 'Character "Names" is read-only in Infinite Worlds UI.'
        });
        continue;
      }

      if (!bridgeLtm) {
        // Fallback when bridge didn't capture: allow direct scalar/index operations without pre-diff
        planned.push({
          op,
          pathStr,
          targetIndex: op.index,
          verifyHint: op.match || '',
          before: '(live DOM lookup at apply time)',
          after: op.delete ? '(DELETE)' : (op.set !== null ? op.set : `replace "${op.find}" → "${op.replace}"`),
          status: 'ready'
        });
        continue;
      }

      // Walk bridgeLtm along op.path
      let cur = bridgeLtm;
      let missingSeg = null;
      const resolvedPath = [];
      for (const seg of op.path) {
        const rk = resolveObjKey(cur, seg);
        if (rk === null) {
          missingSeg = seg;
          break;
        }
        resolvedPath.push(rk);
        cur = cur[rk];
      }

      if (missingSeg !== null) {
        planned.push({
          op,
          pathStr,
          status: 'error',
          error: `Path segment "${missingSeg}" not found in current LTM.`
        });
        continue;
      }

      // Case A: Target is an Array (Story, Key moments, Secrets, Lore, Developments, Facts, Character Secrets, etc.)
      if (Array.isArray(cur)) {
        if (op.index !== null) {
          if (op.index < 0 || op.index >= cur.length) {
            planned.push({
              op,
              pathStr,
              status: 'error',
              error: `Index ${op.index} out of range (0..${cur.length - 1}).`
            });
            continue;
          }
          const item = cur[op.index];
          const before = extractLtmItemBody(item);
          if (op.delete) {
            planned.push({
              op,
              resolvedPath,
              pathStr: `${resolvedPath.join(' → ')}[${op.index}]`,
              isListItem: true,
              targetIndex: op.index,
              verifyHint: before.slice(0, 40),
              before: formatLtmRecordItem(item),
              after: '(DELETE)',
              status: 'ready'
            });
          } else {
            const calc = computeReplacementText(before, op);
            planned.push({
              op,
              resolvedPath,
              pathStr: `${resolvedPath.join(' → ')}[${op.index}]`,
              isListItem: true,
              targetIndex: op.index,
              verifyHint: before.slice(0, 40),
              before,
              after: calc.after,
              status: calc.error ? 'error' : (calc.changed ? 'ready' : 'noop'),
              error: calc.error
            });
          }
          continue;
        }

        if (!op.match) {
          planned.push({
            op,
            pathStr,
            status: 'error',
            error: `Target "${pathStr}" is a list (${cur.length} items) — provide "match" or "index".`
          });
          continue;
        }

        const needle = op.match.toLowerCase();
        const hits = [];
        cur.forEach((item, idx) => {
          const formatted = formatLtmRecordItem(item);
          const body = extractLtmItemBody(item);
          if (formatted.toLowerCase().includes(needle) || body.toLowerCase().includes(needle)) {
            hits.push({ idx, item, formatted, body });
          }
        });

        if (hits.length === 0) {
          planned.push({
            op,
            pathStr,
            status: 'error',
            error: `No item in "${pathStr}" matched "${op.match}".`
          });
          continue;
        }
        if (hits.length > 1 && !op.all) {
          planned.push({
            op,
            pathStr,
            status: 'error',
            error: `Ambiguous match "${op.match}" hit ${hits.length} items in "${pathStr}" (refine "match" or set "all": true).`
          });
          continue;
        }

        for (const h of hits) {
          if (op.delete) {
            planned.push({
              op,
              resolvedPath,
              pathStr: `${resolvedPath.join(' → ')}[${h.idx}]`,
              isListItem: true,
              targetIndex: h.idx,
              verifyHint: h.body.slice(0, 40),
              before: h.formatted,
              after: '(DELETE)',
              status: 'ready'
            });
          } else {
            const calc = computeReplacementText(h.body, op);
            planned.push({
              op,
              resolvedPath,
              pathStr: `${resolvedPath.join(' → ')}[${h.idx}]`,
              isListItem: true,
              targetIndex: h.idx,
              verifyHint: h.body.slice(0, 40),
              before: h.body,
              after: calc.after,
              status: calc.error ? 'error' : (calc.changed ? 'ready' : 'noop'),
              error: calc.error
            });
          }
        }
        continue;
      }

      // Case B: Target is an Object (e.g. deleting a whole Character or Plot thread entry)
      if (cur && typeof cur === 'object') {
        if (op.delete) {
          planned.push({
            op,
            resolvedPath,
            pathStr: resolvedPath.join(' → '),
            isListItem: false,
            targetIndex: null,
            verifyHint: '',
            before: `(${Object.keys(cur).length} entries)`,
            after: '(DELETE ENTRY)',
            status: 'ready'
          });
        } else {
          planned.push({
            op,
            pathStr,
            status: 'error',
            error: `Target "${pathStr}" is a container object; specify a leaf field or use "delete": true.`
          });
        }
        continue;
      }

      // Case C: Scalar leaf field (Current situation, Future notes, Character one_liner/background/goals/etc.)
      const before = cur === null || cur === undefined ? '' : String(cur);
      if (op.delete) {
        planned.push({
          op,
          resolvedPath,
          pathStr: resolvedPath.join(' → '),
          isListItem: false,
          targetIndex: null,
          verifyHint: before.slice(0, 40),
          before,
          after: '(DELETE FIELD)',
          status: 'ready'
        });
      } else {
        const calc = computeReplacementText(before, op);
        planned.push({
          op,
          resolvedPath,
          pathStr: resolvedPath.join(' → '),
          isListItem: false,
          targetIndex: null,
          verifyHint: before.slice(0, 40),
          before,
          after: calc.after,
          status: calc.error ? 'error' : (calc.changed ? 'ready' : 'noop'),
          error: calc.error
        });
      }
    }

    // Order execution: non-deletes first in original order, then deletes in DESCENDING index order per list so earlier deletes never shift indices
    const ready = planned.filter((p) => p.status === 'ready');
    ready.sort((a, b) => {
      if (a.op.delete !== b.op.delete) return a.op.delete ? 1 : -1;
      if (a.op.delete && b.op.delete && a.isListItem && b.isListItem) {
        const pkA = (a.resolvedPath || a.op.path).join('/');
        const pkB = (b.resolvedPath || b.op.path).join('/');
        if (pkA === pkB) return (b.targetIndex ?? 0) - (a.targetIndex ?? 0);
      }
      return a.op.origOrder - b.op.origOrder;
    });

    return { all: planned, ready };
  }

  async function applySinglePlannedEdit(ltmRoot, modal, item) {
    const pathSegs = item.resolvedPath || item.op.path;
    const expandedParents = [];
    let container = ltmRoot;
    let targetRow = null;

    try {
      // Navigate down pathSegs to the target row (or parent list row)
      for (let i = 0; i < pathSegs.length; i++) {
        const seg = pathSegs[i];
        const row = findRowByKeyInContainer(container, seg);
        if (!row) {
          return { ok: false, reason: `DOM row "${seg}" not found` };
        }
        const isLast = i === pathSegs.length - 1;
        if (!isLast || item.isListItem) {
          const didExp = await expandTreeRow(row, true);
          if (didExp) expandedParents.push(row);
          const parts = getEditableNodeParts(row);
          if (!parts.childrenEl) {
            return { ok: false, reason: `Container "${seg}" has no child rows` };
          }
          container = parts.childrenEl;
        } else {
          targetRow = row;
        }
      }

      // If targeting a list item inside container, select by verified index (with fallback scan if no bridge index)
      if (item.isListItem) {
        const rows = getDirectChildTreeRows(container);
        if (item.targetIndex !== null && item.targetIndex >= 0 && item.targetIndex < rows.length) {
          targetRow = rows[item.targetIndex];
        } else if (item.op.match) {
          const needle = item.op.match.toLowerCase();
          targetRow = rows.find((r) => (r.textContent || '').toLowerCase().includes(needle)) || null;
        }
        if (!targetRow) {
          return { ok: false, reason: `List row [${item.targetIndex}] not found in DOM` };
        }
      }

      // Expand target row so full text, Edit button, and Trash icon become visible
      const didExpTarget = await expandTreeRow(targetRow, false);
      if (didExpTarget) expandedParents.push(targetRow);
      await sleep(80);

      let parts = getEditableNodeParts(targetRow);

      // Verify full text matches expectation before mutating (if verifyHint is present)
      if (item.verifyHint && parts.fullTextEl) {
        const liveTxt = (parts.fullTextEl.textContent || '').trim();
        if (liveTxt && !liveTxt.toLowerCase().includes(item.verifyHint.toLowerCase().slice(0, 24))) {
          return { ok: false, reason: `Safety mismatch: DOM text did not match expected item ("${liveTxt.slice(0, 35)}…")` };
        }
      }

      if (item.op.delete) {
        if (!parts.trashBtn || !isVisible(parts.trashBtn)) {
          return { ok: false, reason: 'Delete button (trash) not visible on this node (read-only)' };
        }
        const parentRowCountBefore = targetRow.parentElement ? targetRow.parentElement.children.length : 0;
        parts.trashBtn.click();
        await sleep(220);
        // Handle optional confirmation modal if IW prompts on delete
        const modalsNow = getOpenModals();
        if (modalsNow.length > 1) {
          const topModal = modalsNow[modalsNow.length - 1];
          if (topModal !== modal) {
            const confirmBtn =
              findButtonByText(topModal, 'Delete', { exact: false }) ||
              findButtonByText(topModal, 'Yes', { exact: true }) ||
              findButtonByText(topModal, 'Confirm', { exact: false }) ||
              findButtonByText(topModal, 'OK', { exact: true });
            if (confirmBtn) {
              confirmBtn.click();
              await sleep(250);
            }
          }
        }
        await waitFor(
          () => !document.body.contains(targetRow) || (targetRow.parentElement && targetRow.parentElement.children.length < parentRowCountBefore),
          2000,
          60
        );
        return { ok: true };
      }

      // Edit operation (set or find+replace)
      if (!isVisible(parts.textarea)) {
        if (!parts.editBtn || !isVisible(parts.editBtn)) {
          return { ok: false, reason: 'No visible Edit button on this node (read-only)' };
        }
        parts.editBtn.click();
        const taOpened = await waitFor(() => {
          const p = getEditableNodeParts(targetRow);
          return p.textarea && isVisible(p.textarea) ? p.textarea : null;
        }, 2500, 40);
        if (!taOpened) {
          return { ok: false, reason: 'Edit textarea did not open' };
        }
        await sleep(50);
        parts = getEditableNodeParts(targetRow);
      }

      const liveCurrent = parts.textarea.value;
      const finalCalc = computeReplacementText(liveCurrent, item.op);
      if (finalCalc.error) {
        if (parts.cancelBtn && isVisible(parts.cancelBtn)) parts.cancelBtn.click();
        return { ok: false, reason: finalCalc.error };
      }

      setTextareaValue(parts.textarea, finalCalc.after);
      await sleep(80);
      parts = getEditableNodeParts(targetRow);
      if (!parts.saveBtn || !isVisible(parts.saveBtn)) {
        return { ok: false, reason: 'Inline Save button not visible' };
      }
      parts.saveBtn.click();
      await waitFor(() => !isVisible(getEditableNodeParts(targetRow).textarea), 2500, 40);
      await sleep(100);
      return { ok: true };
    } finally {
      // Collapse expanded branches cleanly in reverse order
      for (let i = expandedParents.length - 1; i >= 0; i--) {
        if (document.body.contains(expandedParents[i])) {
          await collapseTreeRow(expandedParents[i]);
        }
      }
    }
  }

  function openLtmPatcherDialog(setStatus) {
    const existing = document.getElementById('iw-ltm-patcher-overlay');
    if (existing) {
      releaseBridgeLtm();
      existing.remove();
    }

    const overlay = document.createElement('div');
    overlay.id = 'iw-ltm-patcher-overlay';
    Object.assign(overlay.style, {
      position: 'fixed',
      inset: '0',
      zIndex: '100001',
      background: 'rgba(8, 10, 16, 0.78)',
      backdropFilter: 'blur(4px)',
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      padding: '16px',
      fontFamily: 'system-ui, -apple-system, sans-serif'
    });

    const card = document.createElement('div');
    Object.assign(card.style, {
      width: 'min(680px, 95vw)',
      maxHeight: '88vh',
      display: 'flex',
      flexDirection: 'column',
      gap: '10px',
      padding: '16px 18px',
      borderRadius: '12px',
      background: '#141722',
      border: '1px solid rgba(130, 155, 225, 0.45)',
      boxShadow: '0 14px 40px rgba(0,0,0,0.6)',
      color: '#e8ecf8',
      fontSize: '13px'
    });

    const headerRow = document.createElement('div');
    Object.assign(headerRow.style, { display: 'flex', justifyContent: 'space-between', alignItems: 'center' });
    const titleEl = document.createElement('div');
    titleEl.textContent = '⬆ Selective LTM Patcher (Only Listed Fields Edited)';
    Object.assign(titleEl.style, { fontWeight: '700', fontSize: '15px', color: '#f3f6ff' });
    const xBtn = document.createElement('button');
    xBtn.textContent = '✕';
    Object.assign(xBtn.style, {
      cursor: 'pointer', border: 'none', background: 'transparent', color: '#aab6d8', fontSize: '16px', padding: '2px 6px'
    });
    let lastSession = null;
    const closeDialog = () => {
      lastSession = null;
      previewBox.innerHTML = '';
      releaseBridgeLtm();
      overlay.remove();
    };
    xBtn.onclick = closeDialog;
    headerRow.appendChild(titleEl);
    headerRow.appendChild(xBtn);

    const hint = document.createElement('div');
    hint.textContent = 'Load a .json patch file or paste patch JSON below. Untouched LTM fields are never modified. A full JSON backup is saved automatically before applying.';
    Object.assign(hint.style, { fontSize: '12px', color: '#a5b3d6', lineHeight: '1.4' });

    const toolsRow = document.createElement('div');
    Object.assign(toolsRow.style, { display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' });

    const mkBtn = (label, primary = false, danger = false) => {
      const b = document.createElement('button');
      b.textContent = label;
      Object.assign(b.style, {
        cursor: 'pointer',
        border: `1px solid ${danger ? 'rgba(255,130,145,0.6)' : primary ? 'rgba(140,175,255,0.65)' : 'rgba(150,170,230,0.4)'}`,
        borderRadius: '6px',
        padding: '6px 11px',
        background: danger
          ? 'linear-gradient(135deg, #c93b4b, #9e2a3b)'
          : primary
            ? 'linear-gradient(135deg, #3b6fd8, #5848c9)'
            : 'rgba(42, 48, 72, 0.92)',
        color: '#eef2ff',
        fontSize: '12px',
        fontWeight: '600'
      });
      return b;
    };

    const fileInput = document.createElement('input');
    fileInput.type = 'file';
    fileInput.accept = '.json,application/json';
    fileInput.style.display = 'none';

    const loadBtn = mkBtn('📂 Load .json File');
    loadBtn.onclick = () => fileInput.click();

    const exampleBtn = mkBtn('📋 Insert Example');
    const backupLabel = document.createElement('label');
    Object.assign(backupLabel.style, { display: 'flex', alignItems: 'center', gap: '4px', fontSize: '12px', cursor: 'pointer', marginLeft: 'auto' });
    const backupCheck = document.createElement('input');
    backupCheck.type = 'checkbox';
    backupCheck.checked = true;
    backupLabel.appendChild(backupCheck);
    backupLabel.appendChild(document.createTextNode('Save LTM JSON backup first'));

    toolsRow.appendChild(fileInput);
    toolsRow.appendChild(loadBtn);
    toolsRow.appendChild(exampleBtn);
    toolsRow.appendChild(backupLabel);

    const jsonArea = document.createElement('textarea');
    jsonArea.placeholder = '{\n  "edits": [\n    { "path": ["characters", "Thoren Ironshield", "one_liner"], "set": "..." },\n    { "path": ["key_moments"], "match": "I couldn\'t make this", "delete": true }\n  ]\n}';
    Object.assign(jsonArea.style, {
      width: '100%',
      minHeight: '150px',
      maxHeight: '220px',
      resize: 'vertical',
      boxSizing: 'border-box',
      borderRadius: '8px',
      border: '1px solid rgba(130, 150, 210, 0.35)',
      background: '#0d1018',
      color: '#dce4fb',
      padding: '10px',
      fontFamily: 'ui-monospace, SFMono-Regular, Menlo, Consolas, monospace',
      fontSize: '12px',
      lineHeight: '1.4'
    });

    fileInput.addEventListener('change', async () => {
      const f = fileInput.files && fileInput.files[0];
      if (!f) return;
      jsonArea.value = await f.text();
      fileInput.value = '';
    });

    exampleBtn.onclick = () => {
      jsonArea.value = JSON.stringify({
        edits: [
          {
            path: ['current_situation'],
            find: 'old phrase',
            replace: 'new phrase'
          },
          {
            path: ['characters', 'Thoren Ironshield', 'one_liner'],
            set: "Garrick's father, a T2 Common metalworker running the family smithy."
          },
          {
            path: ['key_moments'],
            match: 'exact unique phrase to remove',
            delete: true
          }
        ]
      }, null, 2);
    };

    const previewBox = document.createElement('div');
    Object.assign(previewBox.style, {
      display: 'none',
      overflowY: 'auto',
      maxHeight: '240px',
      padding: '10px',
      borderRadius: '8px',
      background: '#0c0f17',
      border: '1px solid rgba(130, 150, 210, 0.3)',
      fontSize: '12px',
      lineHeight: '1.45',
      whiteSpace: 'pre-wrap'
    });

    const msgLine = document.createElement('div');
    Object.assign(msgLine.style, { fontSize: '12px', color: '#9fb0d8', minHeight: '16px' });

    const actionRow = document.createElement('div');
    Object.assign(actionRow.style, { display: 'flex', justifyContent: 'flex-end', gap: '8px', flexWrap: 'wrap' });

    const previewBtn = mkBtn('🔍 Preview Diff Against Live LTM', true);
    const applyReviewBtn = mkBtn('✓ Apply & Review (Manual Save)', true);
    const applySaveBtn = mkBtn('⚡ Apply & Save Changes');
    applyReviewBtn.style.display = 'none';
    applySaveBtn.style.display = 'none';

    actionRow.appendChild(previewBtn);
    actionRow.appendChild(applyReviewBtn);
    actionRow.appendChild(applySaveBtn);

    card.appendChild(headerRow);
    card.appendChild(hint);
    card.appendChild(toolsRow);
    card.appendChild(jsonArea);
    card.appendChild(previewBox);
    card.appendChild(msgLine);
    card.appendChild(actionRow);
    overlay.appendChild(card);
    document.body.appendChild(overlay);

    const setMsg = (txt, isErr = false) => {
      msgLine.textContent = txt;
      msgLine.style.color = isErr ? '#ff8b8b' : '#9be7b8';
    };

    previewBtn.onclick = async () => {
      try {
        const edits = parseLtmPatchJson(jsonArea.value);
        previewBtn.disabled = true;
        applyReviewBtn.style.display = 'none';
        applySaveBtn.style.display = 'none';
        setMsg('Reading live LTM from World Debug Tools…');
        overlay.style.display = 'none';

        let opened;
        try {
          opened = await openEditableLtmModal(setStatus);
        } finally {
          overlay.style.display = 'flex';
        }

        const plan = planLtmEdits(edits, opened.bridgeLtm);
        lastSession = { ...opened, plan };

        previewBox.innerHTML = '';
        previewBox.style.display = 'block';

        for (const p of plan.all) {
          const entry = document.createElement('div');
          Object.assign(entry.style, {
            padding: '6px 8px',
            marginBottom: '6px',
            borderRadius: '6px',
            background: p.status === 'error'
              ? 'rgba(180, 45, 60, 0.22)'
              : p.status === 'noop'
                ? 'rgba(120, 130, 160, 0.16)'
                : 'rgba(45, 130, 90, 0.18)',
            borderLeft: `3px solid ${p.status === 'error' ? '#ff6b7b' : p.status === 'noop' ? '#8c99ba' : '#4cd98c'}`
          });

          const head = document.createElement('div');
          head.style.fontWeight = '700';
          head.textContent = `${p.status === 'error' ? '✖' : p.status === 'noop' ? '•' : (p.op.delete ? '🗑' : '✎')} ${p.pathStr}`;
          entry.appendChild(head);

          if (p.status === 'error') {
            const eDiv = document.createElement('div');
            eDiv.style.color = '#ff9ea8';
            eDiv.textContent = p.error;
            entry.appendChild(eDiv);
          } else if (p.status === 'noop') {
            const nDiv = document.createElement('div');
            nDiv.style.color = '#b2bddb';
            nDiv.textContent = 'No change needed (value already matches).';
            entry.appendChild(nDiv);
          } else {
            const bDiv = document.createElement('div');
            bDiv.style.color = '#f5a5a5';
            bDiv.textContent = `- ${String(p.before).slice(0, 220)}${String(p.before).length > 220 ? '…' : ''}`;
            const aDiv = document.createElement('div');
            aDiv.style.color = '#8ef0b5';
            aDiv.textContent = `+ ${String(p.after).slice(0, 220)}${String(p.after).length > 220 ? '…' : ''}`;
            entry.appendChild(bDiv);
            entry.appendChild(aDiv);
          }
          previewBox.appendChild(entry);
        }

        const errCount = plan.all.filter((x) => x.status === 'error').length;
        if (plan.ready.length > 0) {
          applyReviewBtn.style.display = '';
          applySaveBtn.style.display = '';
          setMsg(`Ready: ${plan.ready.length} edit(s) matched${errCount ? `, ${errCount} skipped/error` : ''}. Choose Apply & Review or Apply & Save.`);
        } else {
          setMsg(`No applicable edits found (${errCount} error(s)).`, true);
        }
      } catch (err) {
        setMsg(err.message || String(err), true);
      } finally {
        previewBtn.disabled = false;
      }
    };

    const runApply = async (autoClickSaveChanges) => {
      if (!lastSession || lastSession.plan.ready.length === 0) return;
      previewBtn.disabled = true;
      applyReviewBtn.disabled = true;
      applySaveBtn.disabled = true;

      try {
        // 1. Optional full JSON backup first (request folder permission immediately inside click gesture)
        if (backupCheck.checked && lastSession.bridgeLtm) {
          await ensureFolderWritePermission();
          const header = extractHeaderAndTurn();
          const safeChar = (header.charName || 'IW').replace(/[<>:"/\\|?*]+/g, '').trim();
          const stamp = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
          const bName = `${safeChar}-LTM-Backup-T${header.turnNum || 'latest'}-${stamp}.json`;
          await saveOutput(bName, JSON.stringify(lastSession.bridgeLtm, null, 2), {
            copyToClipboard: false,
            mimeType: 'application/json;charset=utf-8'
          });
        }

        // Hide overlay while driving IW's LTM modal controls
        overlay.style.display = 'none';
        const results = [];
        for (let i = 0; i < lastSession.plan.ready.length; i++) {
          const item = lastSession.plan.ready[i];
          setStatus(`Patching LTM (${i + 1}/${lastSession.plan.ready.length}): ${item.pathStr}…`);
          const res = await applySinglePlannedEdit(lastSession.ltmRoot, lastSession.modal, item);
          results.push({ pathStr: item.pathStr, ...res });
        }

        const okCount = results.filter((r) => r.ok).length;
        const failList = results.filter((r) => !r.ok);

        if (okCount > 0 && autoClickSaveChanges) {
          setStatus('Clicking "Save changes"…');
          const saveChangesBtn = await waitFor(
            () => findButtonByText(lastSession.modal, 'Save changes', { exact: true }),
            3000,
            100
          );
          if (saveChangesBtn && isVisible(saveChangesBtn)) {
            saveChangesBtn.click();
            await sleep(700);
          }
          closeDialog();
          setStatus(
            failList.length
              ? `✓ Saved ${okCount}/${results.length} LTM edits (${failList.length} skipped)`
              : `✓ Patched & saved ${okCount} LTM edit(s)!`
          );
        } else {
          // Leave IW's modal open right at "Save changes" / "Discard changes" for manual review
          const saveChangesBtn = findButtonByText(lastSession.modal, 'Save changes', { exact: true });
          if (saveChangesBtn && isVisible(saveChangesBtn)) {
            saveChangesBtn.scrollIntoView({ behavior: 'smooth', block: 'center' });
          }
          closeDialog();
          setStatus(
            failList.length
              ? `Staged ${okCount}/${results.length} LTM edits (${failList[0].reason}) — click "Save changes"`
              : `✓ Staged ${okCount} LTM edit(s) — click "Save changes" to commit!`
          );
        }
      } catch (err) {
        overlay.style.display = 'flex';
        setMsg(`Apply error: ${err.message || err}`, true);
      } finally {
        previewBtn.disabled = false;
        applyReviewBtn.disabled = false;
        applySaveBtn.disabled = false;
      }
    };

    applyReviewBtn.onclick = () => runApply(false);
    applySaveBtn.onclick = () => runApply(true);
  }

  function mountUI() {
    const POS_STORAGE_KEY = 'iwTurnExporterPos_v1';
    const COLLAPSE_STORAGE_KEY = 'iwTurnExporterCollapsed_v1';

    const bar = document.createElement('div');
    bar.id = 'iw-turn-exporter-bar';
    Object.assign(bar.style, {
      position: 'fixed',
      right: '14px',
      bottom: '14px',
      zIndex: '99999',
      display: 'flex',
      flexDirection: 'column',
      gap: '6px',
      padding: '8px 10px',
      borderRadius: '10px',
      background: 'rgba(18, 20, 28, 0.92)',
      border: '1px solid rgba(130, 150, 210, 0.35)',
      boxShadow: '0 6px 20px rgba(0, 0, 0, 0.45)',
      color: '#e8ecf8',
      fontFamily: 'system-ui, -apple-system, sans-serif',
      fontSize: '12px',
      backdropFilter: 'blur(6px)',
      touchAction: 'none'
    });

    const row = document.createElement('div');
    Object.assign(row.style, { display: 'flex', alignItems: 'center', gap: '6px' });

    const dragHandle = document.createElement('span');
    dragHandle.textContent = '⋮⋮';
    dragHandle.title = 'Drag to move exporter (double-click to reset to bottom-right)';
    Object.assign(dragHandle.style, {
      cursor: 'grab',
      userSelect: 'none',
      color: 'rgba(180, 195, 235, 0.7)',
      fontSize: '14px',
      lineHeight: '1',
      padding: '2px 3px',
      borderRadius: '4px',
      letterSpacing: '-2px',
      touchAction: 'none'
    });
    dragHandle.addEventListener('mouseenter', () => {
      dragHandle.style.color = '#ffffff';
      dragHandle.style.background = 'rgba(130, 150, 210, 0.22)';
    });
    dragHandle.addEventListener('mouseleave', () => {
      dragHandle.style.color = 'rgba(180, 195, 235, 0.7)';
      dragHandle.style.background = 'transparent';
    });

    const btnStyle = {
      cursor: 'pointer',
      border: '1px solid rgba(150, 170, 230, 0.4)',
      borderRadius: '6px',
      padding: '5px 9px',
      background: 'rgba(42, 48, 72, 0.9)',
      color: '#eef2ff',
      fontSize: '12px',
      fontWeight: '600',
      whiteSpace: 'nowrap'
    };

    const collapseBtn = document.createElement('button');
    collapseBtn.textContent = '—';
    collapseBtn.title = 'Minimize / expand exporter bar';
    Object.assign(collapseBtn.style, btnStyle, {
      padding: '3px 6px',
      fontSize: '11px',
      background: 'transparent',
      borderColor: 'rgba(150, 170, 230, 0.28)',
      color: '#b8c4e4'
    });

    const folderBtn = document.createElement('button');
    folderBtn.textContent = '📁 Folder';
    folderBtn.title = 'Pick a local folder (e.g. MyCampaign) to save Turn N.txt directly';
    Object.assign(folderBtn.style, btnStyle);

    const exportBtn = document.createElement('button');
    exportBtn.textContent = '⬇ Export Turn';
    Object.assign(exportBtn.style, btnStyle, {
      background: 'linear-gradient(135deg, #3b6fd8, #5848c9)',
      borderColor: 'rgba(140, 170, 255, 0.6)'
    });

    const patchLtmBtn = document.createElement('button');
    patchLtmBtn.textContent = '⬆ Patch LTM';
    patchLtmBtn.title = 'Selectively patch only specified Long Term Memory fields from JSON (with auto-backup & diff preview)';
    Object.assign(patchLtmBtn.style, btnStyle, {
      background: 'linear-gradient(135deg, #2b7a68, #285d7a)',
      borderColor: 'rgba(110, 215, 185, 0.55)'
    });
    patchLtmBtn.addEventListener('click', () => {
      if (isExporting) {
        setStatus('Wait for export to finish first.', true);
        return;
      }
      openLtmPatcherDialog(setStatus);
    });

    const costLabel = document.createElement('label');
    Object.assign(costLabel.style, { display: 'flex', alignItems: 'center', gap: '3px', cursor: 'pointer', userSelect: 'none' });
    const costCheck = document.createElement('input');
    costCheck.type = 'checkbox';
    costCheck.checked = true;
    costLabel.appendChild(costCheck);
    costLabel.appendChild(document.createTextNode('+Cost'));

    const ltmLabel = document.createElement('label');
    ltmLabel.title = 'Expand and export full Long Term Memory (Story, Key Moments, Characters, Plot Threads, Secrets, Lore & Future Notes)';
    Object.assign(ltmLabel.style, { display: 'flex', alignItems: 'center', gap: '3px', cursor: 'pointer', userSelect: 'none' });
    const ltmCheck = document.createElement('input');
    ltmCheck.type = 'checkbox';
    ltmCheck.checked = false;
    ltmLabel.appendChild(ltmCheck);
    ltmLabel.appendChild(document.createTextNode('+LTM'));

    const status = document.createElement('div');
    Object.assign(status.style, {
      fontSize: '11px',
      color: '#9fb0d8',
      display: 'none',
      maxWidth: '420px',
      overflow: 'hidden',
      textOverflow: 'ellipsis',
      whiteSpace: 'nowrap',
      cursor: 'pointer'
    });
    status.title = 'Click to dismiss status';

    let statusAutoHideTimer = null;
    const setStatus = (msg, isError = false, autoClearMs = 0) => {
      if (statusAutoHideTimer) {
        clearTimeout(statusAutoHideTimer);
        statusAutoHideTimer = null;
      }
      status.textContent = msg;
      status.style.color = isError ? '#ff8b8b' : '#9fb0d8';
      status.style.display = msg ? 'block' : 'none';
      const delay = autoClearMs > 0
        ? autoClearMs
        : (msg && /^(✓|⏹|Position reset|Target folder saved|Staged \d+)/i.test(msg) ? 6500 : 0);
      if (delay > 0) {
        statusAutoHideTimer = setTimeout(() => {
          status.textContent = '';
          status.style.display = 'none';
          statusAutoHideTimer = null;
        }, delay);
      }
    };
    status.addEventListener('click', () => setStatus(''));

    const updateFolderBtnUi = (permState = 'none') => {
      if (!savedDirHandle) {
        folderBtn.textContent = '📁 Folder';
        folderBtn.style.borderColor = 'rgba(150, 170, 230, 0.4)';
        folderBtn.title = 'Pick a local folder (e.g. MyCampaign) to save Turn N.txt directly (remembered across reloads)';
        return;
      }
      folderBtn.textContent = `📁 ${savedDirHandle.name}`;
      if (permState === 'granted') {
        folderBtn.style.borderColor = '#4cd98c';
        folderBtn.title = `Saving directly to "${savedDirHandle.name}" (click to pick a different folder)`;
      } else {
        folderBtn.style.borderColor = '#e6b85c';
        folderBtn.title = `Remembered folder: "${savedDirHandle.name}" (1-click browser permission on next export; click here to change folder)`;
      }
    };

    folderBtn.addEventListener('click', async () => {
      if (!window.showDirectoryPicker) {
        setStatus('Direct folder save requires Chrome/Edge; will download instead.', true);
        return;
      }
      try {
        const opts = { mode: 'readwrite' };
        if (savedDirHandle) opts.startIn = savedDirHandle;
        savedDirHandle = await window.showDirectoryPicker(opts);
        await persistDirHandle(savedDirHandle);
        updateFolderBtnUi('granted');
        setStatus(`Target folder saved: ${savedDirHandle.name}`);
      } catch (err) {
        if (err && err.name !== 'AbortError') {
          setStatus(`Folder error: ${err.message}`, true);
        }
      }
    });

    // Restore remembered folder handle from IndexedDB on load
    (async () => {
      const restored = await loadPersistedDirHandle();
      if (!restored) return;
      savedDirHandle = restored;
      try {
        const perm = await savedDirHandle.queryPermission({ mode: 'readwrite' });
        updateFolderBtnUi(perm === 'granted' ? 'granted' : 'prompt');
      } catch (_) {
        updateFolderBtnUi('prompt');
      }
    })();

    const exportDefaultBg = 'linear-gradient(135deg, #3b6fd8, #5848c9)';
    const exportDefaultBorder = 'rgba(140, 170, 255, 0.6)';
    const exportStopBg = 'linear-gradient(135deg, #c93b4b, #9e2a3b)';
    const exportStopBorder = 'rgba(255, 130, 145, 0.7)';

    exportBtn.addEventListener('click', async () => {
      if (isExporting) {
        triggerExportCancel();
        setStatus('Stopping export…', true);
        return;
      }
      isExporting = true;
      exportCancelled = false;
      exportBtn.textContent = '⏹ Stop';
      exportBtn.style.background = exportStopBg;
      exportBtn.style.borderColor = exportStopBorder;

      try {
        const header = extractHeaderAndTurn();
        if (!header.title && !document.querySelector('.anvil-rich-text')) {
          setStatus('Open a game turn first!', true);
          return;
        }

        // Request remembered folder write permission immediately while the click gesture is fresh
        if (savedDirHandle) {
          setStatus(`Confirming access to ${savedDirHandle.name}…`);
          await ensureFolderWritePermission(updateFolderBtnUi);
        }

        const diag = [];
        setStatus('Reading turn text…');
        const { playerAction, outputText } = extractPlayerActionAndOutput();
        const secretInfo = extractSecretInfo();
        const tracked = await extractTrackedItems(setStatus);
        const debug = await extractWorldDebug(setStatus, diag, { includeFullLtm: ltmCheck.checked });
        const costText = costCheck.checked ? await extractCostBreakdown(header.turnNum, setStatus, diag) : '';

        checkCancelled();
        let content = buildTurnDump({ header, playerAction, outputText, secretInfo, debug, tracked, costText });
        if (diag.length > 0) {
          content += `\n[Exporter Diagnostics: ${diag.join(' | ')}]\n`;
        }
        const safeChar = (header.charName || 'IW').replace(/[<>:"/\\|?*]+/g, '').trim();
        const filename = header.turnNum
          ? (savedDirHandle ? `Turn ${header.turnNum}.txt` : `${safeChar} - Turn ${header.turnNum}.txt`)
          : `${safeChar} - Turn Export.txt`;

        const savedMsg = await saveOutput(filename, content);
        setStatus(`✓ ${savedMsg}`);
      } catch (err) {
        if (err && err.name === 'ExportCancelledError') {
          setStatus('⏹ Export stopped', true);
          // Close any modal left open by the aborted export
          try {
            const openModals = getOpenModals();
            for (let i = openModals.length - 1; i >= 0; i--) {
              const okBtn = findButtonByText(openModals[i], 'OK', { exact: true }) ||
                openModals[i].querySelector('button.close, [aria-label="Close"]');
              if (okBtn) okBtn.click();
            }
          } catch (_) {}
        } else {
          console.error('[IW Turn Exporter] Export failed:', err);
          setStatus(`Error: ${err.message}`, true);
        }
      } finally {
        isExporting = false;
        exportCancelled = false;
        exportBtn.textContent = '⬇ Export Turn';
        exportBtn.style.background = exportDefaultBg;
        exportBtn.style.borderColor = exportDefaultBorder;
      }
    });

    row.appendChild(dragHandle);
    row.appendChild(folderBtn);
    row.appendChild(exportBtn);
    row.appendChild(patchLtmBtn);
    row.appendChild(costLabel);
    row.appendChild(ltmLabel);
    row.appendChild(collapseBtn);
    bar.appendChild(row);
    bar.appendChild(status);
    document.body.appendChild(bar);

    // --- Position persistence, viewport clamping & drag-to-move ---
    const MARGIN = 6;
    const clampPos = (left, top) => {
      const maxLeft = Math.max(MARGIN, window.innerWidth - bar.offsetWidth - MARGIN);
      const maxTop = Math.max(MARGIN, window.innerHeight - bar.offsetHeight - MARGIN);
      return {
        left: Math.min(Math.max(MARGIN, Math.round(left)), maxLeft),
        top: Math.min(Math.max(MARGIN, Math.round(top)), maxTop)
      };
    };

    const applyPosition = (left, top, persist = false) => {
      const clamped = clampPos(left, top);
      bar.style.left = `${clamped.left}px`;
      bar.style.top = `${clamped.top}px`;
      bar.style.right = 'auto';
      bar.style.bottom = 'auto';
      if (persist) {
        try { localStorage.setItem(POS_STORAGE_KEY, JSON.stringify(clamped)); } catch (_) {}
      }
    };

    const resetPosition = () => {
      bar.style.left = 'auto';
      bar.style.top = 'auto';
      bar.style.right = '14px';
      bar.style.bottom = '14px';
      try { localStorage.removeItem(POS_STORAGE_KEY); } catch (_) {}
    };

    const restorePosition = () => {
      try {
        const raw = localStorage.getItem(POS_STORAGE_KEY);
        if (!raw) return;
        const pos = JSON.parse(raw);
        if (pos && typeof pos.left === 'number' && typeof pos.top === 'number') {
          applyPosition(pos.left, pos.top, false);
        }
      } catch (_) {}
    };

    // Minimize / expand toggle
    let isCollapsed = false;
    const applyCollapsed = (collapsed, persist = true) => {
      isCollapsed = Boolean(collapsed);
      const display = isCollapsed ? 'none' : '';
      folderBtn.style.display = display;
      exportBtn.style.display = display;
      patchLtmBtn.style.display = display;
      costLabel.style.display = isCollapsed ? 'none' : 'flex';
      ltmLabel.style.display = isCollapsed ? 'none' : 'flex';
      if (isCollapsed) {
        status.style.display = 'none';
        collapseBtn.textContent = '⬇';
        collapseBtn.title = 'Expand IW Turn Exporter';
        bar.style.padding = '5px 7px';
      } else {
        if (status.textContent) status.style.display = 'block';
        collapseBtn.textContent = '—';
        collapseBtn.title = 'Minimize exporter bar';
        bar.style.padding = '8px 10px';
      }
      if (bar.style.left && bar.style.left !== 'auto') {
        const rect = bar.getBoundingClientRect();
        applyPosition(rect.left, rect.top, false);
      }
      if (persist) {
        try { localStorage.setItem(COLLAPSE_STORAGE_KEY, isCollapsed ? '1' : '0'); } catch (_) {}
      }
    };

    collapseBtn.addEventListener('click', () => applyCollapsed(!isCollapsed, true));

    // Dragging via handle OR any non-interactive background area of the bar
    let dragState = null;
    const startDrag = (e) => {
      if (e.button !== 0 && e.pointerType === 'mouse') return;
      if (e.target.closest('button, input, label')) return;
      e.preventDefault();
      const rect = bar.getBoundingClientRect();
      applyPosition(rect.left, rect.top, false);
      dragState = {
        pointerId: e.pointerId,
        offsetX: e.clientX - rect.left,
        offsetY: e.clientY - rect.top,
        moved: false
      };
      bar.style.cursor = 'grabbing';
      dragHandle.style.cursor = 'grabbing';
      try { bar.setPointerCapture(e.pointerId); } catch (_) {}
    };

    bar.addEventListener('pointerdown', startDrag);
    bar.addEventListener('pointermove', (e) => {
      if (!dragState || e.pointerId !== dragState.pointerId) return;
      dragState.moved = true;
      applyPosition(e.clientX - dragState.offsetX, e.clientY - dragState.offsetY, false);
    });
    const endDrag = (e) => {
      if (!dragState || e.pointerId !== dragState.pointerId) return;
      const rect = bar.getBoundingClientRect();
      if (dragState.moved) {
        applyPosition(rect.left, rect.top, true);
      }
      dragState = null;
      bar.style.cursor = '';
      dragHandle.style.cursor = 'grab';
      try { bar.releasePointerCapture(e.pointerId); } catch (_) {}
    };
    bar.addEventListener('pointerup', endDrag);
    bar.addEventListener('pointercancel', endDrag);

    dragHandle.addEventListener('dblclick', (e) => {
      e.preventDefault();
      resetPosition();
      setStatus('Position reset to bottom-right');
    });

    window.addEventListener('resize', () => {
      if (bar.style.left && bar.style.left !== 'auto') {
        const rect = bar.getBoundingClientRect();
        applyPosition(rect.left, rect.top, false);
      }
    });

    try {
      if (localStorage.getItem(COLLAPSE_STORAGE_KEY) === '1') {
        applyCollapsed(true, false);
      }
    } catch (_) {}
    restorePosition();
  }

  mountUI();
})();
