// src/index.js — entry point and process lifecycle for OryvexInfinallProxy.

import { config } from "./config.js";
import { createServer } from "./server.js";
import * as store from "./store.js";
import * as up from "./upstream.js";
import * as pool from "./pool.js";
import * as oa from "./openai.js";
import { pruneLogFiles } from "./store.js";

const useColor = Boolean(process.stdout.isTTY) && !process.env.NO_COLOR;
const c = {
  reset: useColor ? "\x1b[0m" : "",
  bold: useColor ? "\x1b[1m" : "",
  dim: useColor ? "\x1b[2m" : "",
  blue: useColor ? "\x1b[38;2;71;155;255m" : "",
  cobalt: useColor ? "\x1b[38;2;26;123;255m" : "",
  green: useColor ? "\x1b[38;2;46;229;139m" : "",
  amber: useColor ? "\x1b[38;2;255;176;32m" : "",
  red: useColor ? "\x1b[38;2;255;69;87m" : "",
  white: useColor ? "\x1b[38;2;244;247;252m" : "",
  muted: useColor ? "\x1b[38;2;147;160;184m" : "",
  border: useColor ? "\x1b[38;2;45;60;89m" : "",
};

function ts() {
  return new Date().toTimeString().slice(0, 8);
}

function logOk(msg) {
  console.log(`  ${c.muted}[${ts()}]${c.reset} ${c.green}●${c.reset} ${msg}`);
}

function logWarn(msg) {
  console.log(`  ${c.muted}[${ts()}]${c.reset} ${c.amber}▲${c.reset} ${msg}`);
}

function logErr(msg) {
  console.error(`  ${c.muted}[${ts()}]${c.reset} ${c.red}✖${c.reset} ${msg}`);
}

function printBanner(base) {
  const accounts = store.getState().accounts;
  const activeCount = accounts.filter((a) => a.enabled && !a.needsReauth).length;
  const scopeText = config.allowRemotePanel
    ? `${c.amber}LAN / Remote enabled${c.reset}`
    : `${c.green}Localhost only${c.reset} ${c.muted}(set ALLOW_REMOTE_PANEL=1 for LAN)${c.reset}`;
  const acctText = accounts.length
    ? `${c.green}${activeCount} active${c.reset} ${c.muted}/ ${accounts.length} total${c.reset}`
    : `${c.amber}0 configured${c.reset} ${c.muted}(add one in the Control Panel)${c.reset}`;

  const bar = "─".repeat(62);
  console.log("");
  console.log(`  ${c.border}╭${bar}╮${c.reset}`);
  console.log(
    `  ${c.border}│${c.reset}  ${c.cobalt}${c.bold}∞ OryvexInfinallProxy${c.reset} ${c.muted}v${config.version}${c.reset}   ${c.green}● ONLINE${c.reset}`
  );
  console.log(`  ${c.border}├${bar}┤${c.reset}`);
  console.log(`  ${c.border}│${c.reset}  ${c.muted}Control Panel${c.reset}   ${c.blue}${c.bold}${base}/panel${c.reset}`);
  console.log(`  ${c.border}│${c.reset}  ${c.muted}OpenAI API   ${c.reset}   ${c.white}${base}/v1${c.reset}`);
  console.log(`  ${c.border}│${c.reset}  ${c.muted}Accounts     ${c.reset}   ${acctText}`);
  console.log(`  ${c.border}│${c.reset}  ${c.muted}Access Scope ${c.reset}   ${scopeText}`);
  console.log(`  ${c.border}│${c.reset}  ${c.muted}Data Folder  ${c.reset}   ${c.muted}${config.dataDir}${c.reset}`);
  console.log(`  ${c.border}╰${bar}╯${c.reset}`);
  console.log(`  ${c.dim}Press Ctrl+C to stop cleanly.${c.reset}\n`);
}

const args = new Set(process.argv.slice(2));

if (args.has("--help") || args.has("-h")) {
  console.log(`OryvexInfinallProxy v${config.version}

Usage: node src/index.js [options]

  --accounts       list configured accounts
  --health         check that the local server answers

Environment:
  HOST, PORT, INFPROXY_DATA, PUBLIC_URL, ALLOW_REMOTE_PANEL,
  API_BASE, APP_ORIGIN, CHAT_BASE, DEFAULT_MODEL,
  PER_ACCOUNT_CONCURRENCY, LOG_RETENTION_DAYS, TRUST_PROXY`);
  process.exit(0);
}

if (args.has("--accounts")) {
  const list = store.getState().accounts;
  if (!list.length) {
    console.log("no accounts configured");
  } else {
    for (const a of list) {
      const flags = [a.primary ? "primary" : "", a.enabled ? "" : "disabled"].filter(Boolean).join(",");
      console.log(`${a.id}  ${a.email || a.label}  plan=${a.tokens?.plan || "?"}  ${flags}`);
    }
  }
  process.exit(0);
}

if (args.has("--set-password")) {
  console.error("the panel no longer uses a password; it is limited to this machine");
  process.exit(1);
} else {
  start();
}

function start() {
  const server = createServer();
  server.listen(config.port, config.host, () => {
    const base = config.publicUrl || `http://${config.host}:${config.port}`;
    printBanner(base);
  });

  server.on("error", (err) => {
    logErr(`[server] ${err.message}`);
    process.exitCode = 1;
  });

  // Warm the catalog so /v1/models answers with the real list before anyone opens the panel.
  (async () => {
    const account = pool.candidates()[0];
    if (!account) return;
    try {
      const models = await oa.loadCatalog(account, { force: true });
      const count = Array.isArray(models) ? models.length : (models?.data?.length || 0);
      logOk(`Model catalog ready${count ? ` (${count} models)` : ""}`);
    } catch (err) {
      logWarn(`Catalog warm-up skipped: ${err.message}`);
    }
  })();

  if (config.clearUpstreamMemory) {
    const sweep = async (label) => {
      for (const a of store.getState().accounts) {
        if (!a.enabled || a.needsReauth) continue;
        try {
          const { found, removed } = await up.clearMemories(a);
          if (found) logOk(`Memory sweep (${label}) ${a.label || a.email}: cleared ${removed}/${found}`);
        } catch (err) {
          logWarn(`Memory sweep (${a.label || a.email}): ${err.message}`);
        }
      }
    };
    (async () => {
      const account = pool.candidates()[0];
      if (!account) return;
      try { await up.ensureToken(account); } catch { return; }
      await sweep("start");
    })();
    const memorySweep = setInterval(() => sweep("periodic"), 10 * 60_000);
    memorySweep.unref?.();
  }

  const keepAlive = setInterval(async () => {
    for (const a of store.getState().accounts) {
      if (!a.enabled || !a.tokens?.cookies || a.needsReauth) continue;
      const exp = a.tokens.accessExp || 0;
      if (exp && exp - Date.now() > 3 * 60_000) continue;
      try { await up.forceRefresh(a); } catch (err) {
        logWarn(`Keep-alive refresh (${a.label || a.email}): ${err.message}`);
      }
    }
  }, 5 * 60_000);
  keepAlive.unref?.();

  const prune = setInterval(() => pruneLogFiles(), 24 * 3600_000);
  prune.unref?.();
  pruneLogFiles();

  const shutdown = (sig) => {
    console.log("");
    logWarn(`Received ${sig} — shutting down cleanly...`);
    server.close(() => {
      store.flush();
      logOk("State saved. Goodbye.");
      process.exit(0);
    });
    setTimeout(() => { store.flush(); process.exit(0); }, 3000).unref();
  };
  process.on("SIGINT", () => shutdown("SIGINT"));
  process.on("SIGTERM", () => shutdown("SIGTERM"));
  process.on("uncaughtException", (err) => {
    logErr(`[uncaught] ${err?.stack || err}`);
  });
  process.on("unhandledRejection", (err) => {
    logErr(`[unhandled] ${err?.stack || err}`);
  });
}
