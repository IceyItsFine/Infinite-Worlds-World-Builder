(() => {
  if (window.__iwTurnExporterBridgeMounted) return;
  window.__iwTurnExporterBridgeMounted = true;

  const LTM_SIGNATURE_KEYS = new Set([
    'story',
    'current_situation',
    'current situation',
    'key_moments',
    'key moments',
    'characters',
    'plot_threads',
    'plot threads',
    'secrets',
    'lore',
    'future_notes',
    'future notes'
  ]);

  let captureActive = false;
  let latestLtm = null;
  let lastDtvSelf = null;
  let lastWdtSelf = null;
  let hookWatchInterval = null;
  let autoReleaseTimer = null;
  const hookedFlags = { dtvInit: false, dtvBuild: false, wdtInit: false, wdtSummary: false, wdtShow: false };

  function stopHookWatcher() {
    if (hookWatchInterval !== null) {
      clearInterval(hookWatchInterval);
      hookWatchInterval = null;
    }
  }

  function clearAutoRelease() {
    if (autoReleaseTimer !== null) {
      clearTimeout(autoReleaseTimer);
      autoReleaseTimer = null;
    }
  }

  function releaseCapturedRefs() {
    captureActive = false;
    latestLtm = null;
    lastDtvSelf = null;
    lastWdtSelf = null;
    stopHookWatcher();
    clearAutoRelease();
  }

  function armAutoRelease(ms = 25000) {
    clearAutoRelease();
    autoReleaseTimer = setTimeout(() => {
      releaseCapturedRefs();
    }, ms);
  }

  function getSysModule(name) {
    try {
      const Sk = window.Sk;
      if (!Sk || !Sk.sysmodules || !Sk.builtin || !Sk.builtin.str) return null;
      const mod = Sk.sysmodules.mp$subscript(new Sk.builtin.str(name));
      return mod && mod.$d ? mod.$d : null;
    } catch (_) {
      return null;
    }
  }

  function isPyDict(obj) {
    if (!obj || typeof obj !== 'object') return false;
    const Sk = window.Sk;
    if (Sk && Sk.builtin && Sk.builtin.dict && obj instanceof Sk.builtin.dict) return true;
    return Boolean(obj.entries && typeof obj.entries === 'object' && (obj.tp$name === 'dict' || typeof obj.size === 'number'));
  }

  function iterPyDict(pyDict) {
    const pairs = [];
    if (!pyDict || !pyDict.entries || typeof pyDict.entries !== 'object') return pairs;
    for (const entry of Object.values(pyDict.entries)) {
      if (!entry || typeof entry !== 'object') continue;
      if (Array.isArray(entry) && entry.length >= 2) {
        pairs.push([entry[0], entry[1]]);
      } else if ('0' in entry && '1' in entry) {
        pairs.push([entry[0], entry[1]]);
      } else if ('lhs' in entry && 'rhs' in entry) {
        pairs.push([entry.lhs, entry.rhs]);
      }
    }
    return pairs;
  }

  function pyKeyToStr(k) {
    if (typeof k === 'string') return k;
    const Sk = window.Sk;
    if (Sk && Sk.builtin && Sk.builtin.str && k instanceof Sk.builtin.str) return k.v;
    if (k && typeof k.v === 'string') return k.v;
    return String(k);
  }

  function pyToJsSafe(val, depth = 0) {
    if (depth > 12 || val === null || val === undefined) return null;
    const t = typeof val;
    if (t === 'string' || t === 'number' || t === 'boolean') return val;

    const Sk = window.Sk;
    if (!Sk || !Sk.builtin) return undefined;

    if (val === Sk.builtin.none.none$) return null;
    if (val instanceof Sk.builtin.bool) return Boolean(val.v);
    if (val instanceof Sk.builtin.str) return val.v;
    if (val instanceof Sk.builtin.int_ || val instanceof Sk.builtin.float_) {
      try {
        return Sk.builtin.asnum$(val);
      } catch (_) {
        return Number(val.v);
      }
    }
    if (val instanceof Sk.builtin.list || val instanceof Sk.builtin.tuple) {
      const arr = [];
      for (const item of val.v || []) {
        const converted = pyToJsSafe(item, depth + 1);
        if (converted !== undefined) arr.push(converted);
      }
      return arr;
    }
    if (isPyDict(val)) {
      const obj = {};
      for (const [k, v] of iterPyDict(val)) {
        const keyStr = pyKeyToStr(k);
        const jsVal = pyToJsSafe(v, depth + 1);
        if (jsVal !== undefined) obj[keyStr] = jsVal;
      }
      return obj;
    }
    if (Array.isArray(val)) {
      return val.map((x) => pyToJsSafe(x, depth + 1)).filter((x) => x !== undefined);
    }
    return undefined;
  }

  function looksLikeLtmDict(pyObj, depth = 0) {
    if (depth > 3 || !isPyDict(pyObj)) return null;
    let hits = 0;
    const nested = [];
    for (const [k, v] of iterPyDict(pyObj)) {
      const ks = pyKeyToStr(k).toLowerCase();
      if (LTM_SIGNATURE_KEYS.has(ks)) hits++;
      if (isPyDict(v) && (ks === 'summary' || ks === 'memory' || ks === 'long_term_memory' || ks === 'ltm' || ks === 'data' || ks === '_data')) {
        nested.push(v);
      }
    }
    if (hits >= 2) return pyObj;
    for (const n of nested) {
      const found = looksLikeLtmDict(n, depth + 1);
      if (found) return found;
    }
    return null;
  }

  function scanPyObjectAttrs(pyObj, depth = 0, seen = new Set()) {
    if (depth > 2 || !pyObj || typeof pyObj !== 'object' || seen.has(pyObj)) return null;
    seen.add(pyObj);

    const direct = looksLikeLtmDict(pyObj, 0);
    if (direct) return direct;

    if (pyObj.$d && isPyDict(pyObj.$d)) {
      for (const [, v] of iterPyDict(pyObj.$d)) {
        if (!v || typeof v !== 'object') continue;
        const m = looksLikeLtmDict(v, 0);
        if (m) return m;
        if (depth < 2 && v.$d && isPyDict(v.$d)) {
          const nested = scanPyObjectAttrs(v, depth + 1, seen);
          if (nested) return nested;
        }
      }
    }
    return null;
  }

  function tryCaptureFrom(candidates) {
    for (const c of candidates) {
      if (!c) continue;
      const match = scanPyObjectAttrs(c, 0);
      if (match) {
        const jsData = pyToJsSafe(match, 0);
        if (jsData && typeof jsData === 'object' && Object.keys(jsData).length >= 2) {
          latestLtm = { data: jsData, capturedAt: Date.now() };
          // Release Skulpt form references immediately once plain JS LTM snapshot is captured
          lastDtvSelf = null;
          lastWdtSelf = null;
          return true;
        }
      }
    }
    return false;
  }

  function collectArgs(args, kw) {
    const out = [];
    if (Array.isArray(args)) {
      for (const a of args) out.push(a);
    }
    if (Array.isArray(kw)) {
      for (let i = 1; i < kw.length; i += 2) out.push(kw[i]);
    }
    return out;
  }

  function wrapSkFunc(fnObj, flagKey, onSelf) {
    if (!fnObj || typeof fnObj.tp$call !== 'function') return false;
    if (fnObj.__iwLtmWrapped) {
      hookedFlags[flagKey] = true;
      return true;
    }
    const origCall = fnObj.tp$call;
    fnObj.tp$call = function (args, kw) {
      if (!captureActive) {
        return origCall.call(this, args, kw);
      }
      if (!latestLtm) {
        try {
          if (onSelf && Array.isArray(args) && args[0]) onSelf(args[0]);
          tryCaptureFrom(collectArgs(args, kw));
        } catch (_) {}
      }
      const res = origCall.call(this, args, kw);
      if (captureActive && !latestLtm) {
        try {
          if (onSelf && Array.isArray(args) && args[0]) onSelf(args[0]);
          tryCaptureFrom(collectArgs(args, kw));
        } catch (_) {}
      }
      return res;
    };
    fnObj.__iwLtmWrapped = true;
    hookedFlags[flagKey] = true;
    return true;
  }

  function installHooks() {
    const dtvMod = getSysModule('InfiniteWorlds.Components.DictTreeView');
    const dtvProto = dtvMod && dtvMod.DictTreeView && dtvMod.DictTreeView.prototype;
    if (dtvProto) {
      wrapSkFunc(dtvProto.__init__, 'dtvInit', (s) => { lastDtvSelf = s; });
      wrapSkFunc(dtvProto._build_tree, 'dtvBuild', (s) => { lastDtvSelf = s; });
    }

    const wdtMod = getSysModule('InfiniteWorlds.MainForm.WorldDebugToolsViewForm');
    const wdtProto = wdtMod && wdtMod.WorldDebugToolsViewForm && wdtMod.WorldDebugToolsViewForm.prototype;
    if (wdtProto) {
      wrapSkFunc(wdtProto.__init__, 'wdtInit', (s) => { lastWdtSelf = s; });
      wrapSkFunc(wdtProto._build_summary_section, 'wdtSummary', (s) => { lastWdtSelf = s; });
      wrapSkFunc(wdtProto._show_latest_long_term_memory, 'wdtShow', (s) => { lastWdtSelf = s; });
    }
    return hookedFlags.dtvBuild && hookedFlags.wdtSummary;
  }

  // Only watch lazily during an active LTM capture window (bounded max 15s, zero idle polling)
  function startBoundedHookWatcher() {
    stopHookWatcher();
    if (installHooks()) return;
    const startedAt = Date.now();
    hookWatchInterval = setInterval(() => {
      try {
        if (!captureActive || Date.now() - startedAt > 15000 || installHooks()) {
          stopHookWatcher();
        }
      } catch (_) {
        stopHookWatcher();
      }
    }, 150);
  }

  window.addEventListener('message', (ev) => {
    if (ev.source !== window || ev.origin !== window.location.origin || !ev.data || typeof ev.data !== 'object') return;
    if (ev.data.type === 'IW_EXPORTER_PREPARE_LTM') {
      releaseCapturedRefs();
      captureActive = true;
      armAutoRelease(25000);
      startBoundedHookWatcher();
      window.postMessage(
        { type: 'IW_EXPORTER_PREPARE_LTM_ACK', reqId: ev.data.reqId, hooks: { ...hookedFlags } },
        window.location.origin
      );
    } else if (ev.data.type === 'IW_EXPORTER_GET_LTM') {
      if (captureActive) {
        installHooks();
        if (!latestLtm && (lastDtvSelf || lastWdtSelf)) {
          tryCaptureFrom([lastDtvSelf, lastWdtSelf]);
        }
      }
      const ltmPayload = latestLtm ? latestLtm.data : null;
      const hasDtv = Boolean(lastDtvSelf);
      const hasWdt = Boolean(lastWdtSelf);
      if (ltmPayload) {
        // Drop all retained LTM and Skulpt references the instant the payload is handed off
        releaseCapturedRefs();
      }
      window.postMessage(
        {
          type: 'IW_EXPORTER_GET_LTM_RESULT',
          reqId: ev.data.reqId,
          ltm: ltmPayload,
          hooks: { ...hookedFlags },
          hasDtv,
          hasWdt
        },
        window.location.origin
      );
    } else if (ev.data.type === 'IW_EXPORTER_RELEASE_LTM') {
      releaseCapturedRefs();
      if (ev.data.reqId !== undefined) {
        window.postMessage({ type: 'IW_EXPORTER_RELEASE_LTM_ACK', reqId: ev.data.reqId }, window.location.origin);
      }
    }
  });
})();
