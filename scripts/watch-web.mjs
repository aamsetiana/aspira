#!/usr/bin/env node
// ============================================================================
// ASPIRA — Auto-Update Watcher untuk Flutter Web di Chrome
// ----------------------------------------------------------------------------
// Memantau perubahan di lib/, web/, assets/, dan pubspec.yaml lalu mengirim
// sinyal SIGUSR2 (Hot Restart, default) atau SIGUSR1 (Hot Reload) ke proses
// `flutter run -d chrome` / `web-server` yang sedang berjalan.
// Tanpa dependensi eksternal (Node.js bawaan + FSEvents di macOS).
// ============================================================================

import { execFileSync, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function parseArgs(argv) {
  const opts = {
    pidFile: path.join(ROOT, '.dart_tool', 'aspira_web.pid'),
    port: '3000',
    hotReload: false,
    once: false,
  };

  for (const arg of argv) {
    if (arg.startsWith('--pid-file=')) {
      const value = arg.slice('--pid-file='.length).trim();
      if (value) opts.pidFile = path.resolve(value);
    } else if (arg.startsWith('--port=')) {
      const value = arg.slice('--port='.length).trim();
      if (value) opts.port = value;
    } else if (arg === '--hot-reload') {
      opts.hotReload = true;
    } else if (arg === '--once') {
      opts.once = true;
    }
  }
  return opts;
}

function isPidAlive(pid) {
  if (!Number.isInteger(pid) || pid <= 0) return false;
  try {
    process.kill(pid, 0);
    return true;
  } catch (err) {
    return err?.code === 'EPERM';
  }
}

function readPidFromFile(pidFile) {
  try {
    if (!fs.existsSync(pidFile)) return null;
    const raw = fs.readFileSync(pidFile, 'utf8').trim();
    const pid = Number.parseInt(raw, 10);
    return isPidAlive(pid) ? pid : null;
  } catch {
    return null;
  }
}

function findFlutterWebPid({ pidFile, port }) {
  const fromFile = readPidFromFile(pidFile);
  if (fromFile) return { pid: fromFile, source: 'pid-file' };

  let output = '';
  try {
    output = execFileSync('ps', ['-eo', 'pid=,command='], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore'],
    });
  } catch {
    return null;
  }

  const devicePattern = /(?:-d\s+(?:chrome|web-server)|--device-id(?:=|\s+)(?:chrome|web-server))\b/;
  const portPattern = new RegExp(`--web-port(?:=|\\s+)${port.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}\\b`);

  const exactMatches = [];
  const fallbackMatches = [];

  for (const line of output.split('\n')) {
    const trimmed = line.trim();
    if (!trimmed) continue;
    const match = trimmed.match(/^(\d+)\s+(.*)$/);
    if (!match) continue;
    const pid = Number.parseInt(match[1], 10);
    const cmd = match[2];

    // Hanya proses utama flutter_tools.snapshot yang menjalankan `flutter run`.
    if (!cmd.includes('flutter_tools.snapshot')) continue;
    if (!/\brun\b/.test(cmd)) continue;
    if (!devicePattern.test(cmd)) continue;
    if (!isPidAlive(pid)) continue;

    if (portPattern.test(cmd)) {
      exactMatches.push(pid);
    } else {
      fallbackMatches.push(pid);
    }
  }

  if (exactMatches.length > 0) {
    return { pid: exactMatches[0], source: `ps(port=${port})` };
  }
  if (fallbackMatches.length > 0) {
    return { pid: fallbackMatches[0], source: 'ps' };
  }
  return null;
}

function timestamp() {
  return new Date().toLocaleTimeString('id-ID', { hour12: false });
}

function log(message) {
  console.log(`[aspira-watch ${timestamp()}] ${message}`);
}

function shouldIgnoreFilename(filename) {
  if (!filename) return false;
  const parts = filename.split(path.sep);
  return parts.some((part) => {
    if (!part) return false;
    return (
      part.startsWith('.') ||
      part.endsWith('~') ||
      part.endsWith('.swp') ||
      part.endsWith('.swo') ||
      part.endsWith('.tmp')
    );
  });
}

function sendSignal(opts, reason) {
  const target = findFlutterWebPid(opts);
  const signal = opts.hotReload ? 'SIGUSR1' : 'SIGUSR2';
  const modeLabel = opts.hotReload ? 'Hot Reload (SIGUSR1)' : 'Hot Restart (SIGUSR2)';

  if (!target) {
    log(`Sesi Flutter Web (port ${opts.port}) belum ditemukan — menunggu dijalankan ulang.`);
    return false;
  }

  try {
    process.kill(target.pid, signal);
    log(`Mengirim ${modeLabel} ke PID ${target.pid} [${target.source}]${reason ? ` (${reason})` : ''}.`);
    return true;
  } catch (err) {
    log(`Gagal mengirim ${signal} ke PID ${target.pid}: ${err.message}`);
    return false;
  }
}

const opts = parseArgs(process.argv.slice(2));

if (opts.once) {
  const ok = sendSignal(opts, 'pemicu manual --once');
  process.exit(ok ? 0 : 1);
}

const DEBOUNCE_MS = 600;
const COOLDOWN_MS = 1500;
const watchers = [];
const changedFiles = new Set();
let pubspecDirty = false;
let debounceTimer = null;
let isTriggering = false;
let lastTriggerAt = 0;
let pendingAfterCooldown = false;
let shuttingDown = false;

function scheduleTrigger(relPath, isPubspec = false) {
  if (shuttingDown) return;
  if (isPubspec) pubspecDirty = true;
  changedFiles.add(relPath);

  if (debounceTimer) clearTimeout(debounceTimer);
  debounceTimer = setTimeout(() => {
    debounceTimer = null;
    flushTrigger();
  }, DEBOUNCE_MS);
}

function flushTrigger() {
  if (shuttingDown) return;
  if (isTriggering) {
    pendingAfterCooldown = true;
    return;
  }

  const now = Date.now();
  const elapsed = now - lastTriggerAt;
  if (elapsed < COOLDOWN_MS) {
    pendingAfterCooldown = true;
    if (debounceTimer) clearTimeout(debounceTimer);
    debounceTimer = setTimeout(() => {
      debounceTimer = null;
      pendingAfterCooldown = false;
      flushTrigger();
    }, COOLDOWN_MS - elapsed);
    return;
  }

  isTriggering = true;
  const files = [...changedFiles];
  const needsPubGet = pubspecDirty;
  changedFiles.clear();
  pubspecDirty = false;

  try {
    if (needsPubGet) {
      log('pubspec.yaml berubah — menjalankan flutter pub get...');
      const res = spawnSync('flutter', ['pub', 'get'], {
        cwd: ROOT,
        stdio: 'inherit',
      });
      if (res.status !== 0) {
        log(`flutter pub get gagal (exit ${res.status ?? 'unknown'}). Reload ditunda.`);
        return;
      }
    }

    const sample = files.slice(0, 3).join(', ');
    const more = files.length > 3 ? ` +${files.length - 3} berkas` : '';
    sendSignal(opts, `${sample}${more}`);
    lastTriggerAt = Date.now();
  } finally {
    isTriggering = false;
    if (pendingAfterCooldown && !shuttingDown && changedFiles.size > 0) {
      pendingAfterCooldown = false;
      scheduleTrigger([...changedFiles][0], pubspecDirty);
    } else {
      pendingAfterCooldown = false;
    }
  }
}

for (const dirName of ['lib', 'web', 'assets']) {
  const fullPath = path.join(ROOT, dirName);
  if (!fs.existsSync(fullPath)) continue;
  const watcher = fs.watch(fullPath, { recursive: true }, (_event, filename) => {
    const raw = filename ? filename.toString() : '';
    if (shouldIgnoreFilename(raw)) return;
    scheduleTrigger(raw ? path.join(dirName, raw) : dirName);
  });
  watcher.on('error', (err) => log(`Watcher ${dirName}/ error: ${err.message}`));
  watchers.push(watcher);
}

const pubspecPath = path.join(ROOT, 'pubspec.yaml');
if (fs.existsSync(pubspecPath)) {
  const watcher = fs.watch(pubspecPath, () => {
    scheduleTrigger('pubspec.yaml', true);
  });
  watcher.on('error', (err) => log(`Watcher pubspec.yaml error: ${err.message}`));
  watchers.push(watcher);
}

const initialTarget = findFlutterWebPid(opts);
log(
  `Aktif memantau lib/, web/, assets/, pubspec.yaml ` +
    `(mode: ${opts.hotReload ? 'SIGUSR1 Hot Reload' : 'SIGUSR2 Hot Restart'}, port: ${opts.port}). ` +
    (initialTarget
      ? `Terhubung ke PID ${initialTarget.pid} [${initialTarget.source}].`
      : 'Menunggu sesi flutter run web dimulai.'),
);

function shutdown() {
  if (shuttingDown) return;
  shuttingDown = true;
  if (debounceTimer) clearTimeout(debounceTimer);
  for (const watcher of watchers) {
    try {
      watcher.close();
    } catch {
      // Abaikan saat keluar.
    }
  }
  log('Watcher dihentikan.');
  process.exit(0);
}

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
