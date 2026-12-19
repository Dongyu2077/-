var __defProp = Object.defineProperty;
var __getOwnPropNames = Object.getOwnPropertyNames;
var __esm = (fn, res, err) => function __init() {
  if (err) throw err[0];
  try {
    return fn && (res = (0, fn[__getOwnPropNames(fn)[0]])(fn = 0)), res;
  } catch (e) {
    throw err = [e], e;
  }
};
var __export = (target, all) => {
  for (var name in all)
    __defProp(target, name, { get: all[name], enumerable: true });
};

// test/d1.mjs
var d1_exports = {};
__export(d1_exports, {
  database: () => database
});
import { DatabaseSync } from "node:sqlite";
import { readFileSync } from "node:fs";
function database(file = ":memory:", schemas = ["play", "race", "attempts", "history", "community"]) {
  const sql = new DatabaseSync(file);
  for (const schema of schemas) sql.exec(readFileSync(new URL("../worker/" + schema + ".sql", import.meta.url), "utf8"));
  const run = (query2, args) => ({ success: true, meta: { changes: Number(sql.prepare(query2).run(...args).changes) } });
  const db = {
    // As D1 does, bind gives a new statement: one prepared statement may be
    // bound to different values within a batch.
    prepare(query2, args = []) {
      const statement2 = {
        bind(...values) {
          return db.prepare(query2, values);
        },
        async run() {
          return run(query2, args);
        },
        async all() {
          return { success: true, results: sql.prepare(query2).all(...args) };
        },
        async first() {
          return sql.prepare(query2).get(...args) ?? null;
        },
        // For batch: the statement and its values.
        get sent() {
          return [query2, args];
        }
      };
      return statement2;
    },
    // As D1 runs a batch: in order, in one transaction, all or nothing.
    async batch(statements2) {
      sql.exec("BEGIN");
      try {
        const results = statements2.map((s) => run(...s.sent));
        sql.exec("COMMIT");
        return results;
      } catch (error) {
        sql.exec("ROLLBACK");
        throw error;
      }
    }
  };
  return { db, sql };
}
var init_d1 = __esm({
  "test/d1.mjs"() {
  }
});

// scripts/serve.mjs
import { once } from "node:events";
import { createServer } from "node:http";
import { access, readFile } from "node:fs/promises";
import { extname } from "node:path";
import { parseArgs } from "node:util";

// src/delivery.js
var curve = { name: "ECDH", namedCurve: "P-256" };
var aes = { name: "AES-GCM", length: 256 };
async function identity() {
  const pair = await crypto.subtle.generateKey(curve, false, ["deriveKey"]);
  const bytes = await crypto.subtle.exportKey("raw", pair.publicKey);
  return { bytes, privateKey: pair.privateKey };
}
async function agree(key, other, usage) {
  const peer = await crypto.subtle.importKey("raw", other, curve, false, []);
  return crypto.subtle.deriveKey({ name: "ECDH", public: peer }, key, aes, false, [usage]);
}
function context(path, iv) {
  return { name: "AES-GCM", iv, additionalData: new TextEncoder().encode(path) };
}

// src/player/wardrobe.js
var outfits = [
  { id: "dusk", name: "\u66AE\u8272", jacket: 2171199, lining: 15545635, trousers: 3355481, shoes: 16009256 },
  { id: "tide", name: "\u6F6E\u6C50", jacket: 2057336, lining: 16761998, trousers: 2633802, shoes: 16757370 },
  { id: "moss", name: "\u9752\u82D4", jacket: 5926454, lining: 16740250, trousers: 3814448, shoes: 16743072 },
  { id: "chalk", name: "\u6708\u767D", jacket: 14077384, lining: 10116351, trousers: 2435656, shoes: 10120447 },
  { id: "ember", name: "\u8D64\u7130", jacket: 10768426, lining: 16757304, trousers: 2827315, shoes: 16757304, unlock: "finish" },
  { id: "gold", name: "\u938F\u91D1", jacket: 13075994, lining: 3807288, trousers: 2039864, shoes: 15312170, unlock: "gold" }
];
var dusk = outfits[0];
var filter = [1, 0.31 / 0.57, 0.58 / 0.57];

// src/game/fiber/webs.js
var webs = [
  { id: "white", name: "\u7D20\u767D", tint: [1, 1, 1] },
  { id: "blue", name: "\u5929\u84DD", tint: [0.48, 0.95, 1.6] },
  { id: "gold", name: "\u91D1\u8272", tint: [1.32, 0.98, 0.42] },
  { id: "coral", name: "\u73CA\u745A", tint: [1.5, 0.84, 0.7] },
  { id: "mint", name: "\u8584\u8377", tint: [0.7, 1.22, 0.9] },
  { id: "violet", name: "\u7D2B\u7F57\u5170", tint: [1.18, 0.86, 1.4] }
];
var web = (id) => webs.find((r) => r.id === id);
var white = webs[0];
var plain = web("blue");

// src/game/look.js
var looks = {
  person: ["rook", "tam", "nia", "kai"],
  outfit: outfits.map((set) => set.id),
  rope: webs.map((r) => r.id)
};
var keys = Object.keys(looks);
function lookIn(record) {
  const sent = keys.filter((k) => k in record);
  if (!sent.length) return { person: null, outfit: null, rope: null };
  if (sent.length !== keys.length || !keys.every((k) => looks[k].includes(record[k]))) return null;
  return { person: record.person, outfit: record.outfit, rope: record.rope };
}

// worker/trouble.js
function trouble(where, error) {
  console.error("database", where, String(error?.message ?? error).slice(0, 160));
}

// worker/activity.js
var counts = ["swings", "dives", "jumps", "climbs", "resets", "challenges", "finishes", "shares"];
var clocks = ["swing_ms", "run_ms", "air_ms", "climb_ms", "swim_ms"];
var metrics = ["active_ms", "frames", ...counts, "metres", "peak_cms", ...clocks];
var updates = ["updated_at", "revision", "live", ...metrics, "person", "outfit", "rope"];
var fields = ["session_id", "player_id", "day", "started_at", "input_type", ...updates];
var statement = (skip) => {
  const keep2 = (k) => k !== skip;
  return `INSERT INTO play_sessions (${fields.filter(keep2).join(",")})
  VALUES (${fields.filter(keep2).map(() => "?").join(",")})
  ON CONFLICT(session_id) DO UPDATE SET ${updates.filter(keep2).map((k) => k + "=excluded." + k).join(",")}
  WHERE excluded.player_id=play_sessions.player_id
    AND excluded.revision>play_sessions.revision
    AND excluded.active_ms>=play_sessions.active_ms`;
};
var snapshot = statement();
var legacy = statement("shares");
var uuid = /^[\da-f]{8}-[\da-f]{4}-4[\da-f]{3}-[89ab][\da-f]{3}-[\da-f]{12}$/;
var validID = (id) => typeof id === "string" && uuid.test(id);
var within = (n, max) => Number.isSafeInteger(n) && n >= 0 && n <= max;
var date = (ms) => new Date(ms).toISOString().slice(0, 10);
var day = 864e5;
function valid(p) {
  const look = p && typeof p === "object" && !Array.isArray(p) ? lookIn(p) : null;
  if (!look || p.version !== 1 || !validID(p.session) || !validID(p.player) || p.player === p.session || !["keyboard", "touch", "gamepad"].includes(p.input) || !within(p.revision, 1e5) || !p.revision || !within(p.live, 1) || !within(p.active_ms, day) || !p.active_ms || Object.keys(p).length !== 6 + metrics.length + (look.person ? 3 : 0)) return false;
  const seconds = Math.ceil(p.active_ms / 1e3);
  return counts.every((k) => within(p[k], 60 * seconds)) && p.finishes <= p.challenges && within(p.frames, 400 * seconds) && within(p.metres, 160 * seconds) && within(p.peak_cms, 16e3) && clocks.every((k) => within(p[k], p.active_ms)) && Math.abs(clocks.reduce((s, k) => s + p[k], 0) - p.active_ms) <= 3;
}
async function digest(id) {
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode("2.5D/play/v1/" + id));
  return Array.from(new Uint8Array(bytes), (n) => n.toString(16).padStart(2, "0")).join("");
}
function reply(status) {
  return new Response(null, { status, headers: { "Cache-Control": "no-store" } });
}
async function activity(request, db, now = Date.now(), { send } = {}) {
  const size = Number(request.headers.get("Content-Length"));
  if (!db || request.method !== "POST" || request.headers.get("Origin") !== new URL(request.url).origin || request.headers.get("Content-Type")?.split(";")[0] !== "application/json" || !within(size, 1024) || !size) return reply(404);
  const p = await request.json().catch(() => null);
  if (p && typeof p === "object" && !("shares" in p)) p.shares = 0;
  if (!valid(p)) return reply(400);
  try {
    const [session, player] = await Promise.all([digest(p.session), digest(p.player)]);
    const time = Math.floor(now / 1e3);
    const head = [session, player, date(now), time, p.input, time, p.revision, p.live];
    const { person, outfit, rope } = lookIn(p);
    if (send) {
      send([{ table: "play", row: Object.fromEntries([
        ...fields.map((k, i) => [k, i < head.length ? head[i] : p[k]]),
        ["person", person],
        ["outfit", outfit],
        ["rope", rope]
      ]) }]);
      return reply(204);
    }
    try {
      await db.prepare(snapshot).bind(...head, ...metrics.map((k) => p[k]), person, outfit, rope).run();
    } catch (error) {
      if (!/shares/.test(String(error?.message))) throw error;
      await db.prepare(legacy).bind(...head, ...metrics.filter((k) => k !== "shares").map((k) => p[k]), person, outfit, rope).run();
    }
    return reply(204);
  } catch (error) {
    trouble("play", error);
    return reply(503);
  }
}

// worker/live.js
var span = 75;
var fresh = 10;
var query = "SELECT COUNT(DISTINCT player_id) AS n FROM play_sessions WHERE live=1 AND updated_at>?";
var stores = ["race_stats", "live_stats"];
var stored = (table) => `SELECT value,at FROM ${table} WHERE key='live'`;
var recount = (table) => `INSERT INTO ${table} (key,value,at) SELECT 'live',(${query}),?2 WHERE true
  ON CONFLICT(key) DO UPDATE SET value=excluded.value,at=excluded.at WHERE ${table}.at<=?3 OR ${table}.at>?2
  RETURNING value,at`;
var usable = (row, seconds) => Number.isSafeInteger(row?.value) && Number.isSafeInteger(row?.at) && seconds - row.at < fresh && row.at <= seconds;
async function counted(db, seconds, table) {
  let row = await db.prepare(stored(table)).first().catch(() => void 0);
  if (row === void 0) {
    const n = await db.prepare(query).bind(seconds - span).first();
    return { live: Number(n?.n) || 0, at: seconds };
  }
  if (!usable(row, seconds)) {
    row = await db.prepare(recount(table)).bind(seconds - span, seconds, seconds - fresh).first() ?? await db.prepare(stored(table)).first();
  }
  return { live: Number(row?.value) || 0, at: Math.min(row?.at ?? seconds, seconds) };
}
function json(status, body3, age = 0) {
  return new Response(body3 === void 0 ? null : JSON.stringify(body3), { status, headers: {
    ...body3 === void 0 ? {} : { "Content-Type": "application/json" },
    // A browser may keep an answer only as long as it has left of its ten
    // seconds, so a count is never more than ten seconds old.
    "Cache-Control": age > 0 ? "public, max-age=" + age : "no-store",
    "X-Content-Type-Options": "nosniff"
  } });
}
var memory = /* @__PURE__ */ new WeakMap();
var good = (answer2, seconds) => Number.isSafeInteger(answer2?.live) && Number.isSafeInteger(answer2?.at) && seconds - answer2.at < fresh && answer2.at <= seconds;
async function live(request, db, now = Date.now(), cache = globalThis.caches?.default, { store: store2 = "race_stats" } = {}) {
  if (request.method !== "GET") return json(404);
  if (!db) return json(204);
  const table = stores.includes(store2) ? store2 : "race_stats";
  const seconds = Math.floor(now / 1e3);
  const kept3 = cache ? memory.get(cache) : null;
  let answer2 = kept3?.db === db ? kept3.answer : null;
  if (!good(answer2, seconds)) {
    const key = new Request(new URL("/play/live", request.url));
    answer2 = await cache?.match(key).then((hit) => hit?.json()).catch(() => null);
    if (!good(answer2, seconds)) {
      try {
        answer2 = await counted(db, seconds, table);
      } catch (error) {
        trouble("live", error);
        return json(503, { error: "busy" });
      }
      await cache?.put(key, json(200, answer2, fresh)).catch(() => {
      });
    }
    if (cache) memory.set(cache, { db, answer: answer2 });
  }
  return json(200, answer2, fresh - (seconds - answer2.at));
}

// src/game/routes/course.js
var course_exports = {};
__export(course_exports, {
  facing: () => facing,
  fastest: () => fastest,
  fastestRun: () => fastestRun,
  legs: () => legs,
  length: () => length,
  margin: () => margin,
  north: () => north,
  pace: () => pace,
  physics: () => physics,
  rings: () => rings,
  start: () => start,
  title: () => title,
  topSpeed: () => topSpeed,
  version: () => version,
  windows: () => windows
});
var physics = "2.8";
var version = "loop-15-p2.5";
var title = "Summit Run";
var north = [0, 1];
var start = { x: 94, y: 460, z: 294, r: 16 };
var S = "sphere";
var rings = [
  [53, 220, 240, 13, S],
  [53, 1, -120, 13, S],
  [253, -4, -207, 13, S],
  [463, 1, -120, 13, S],
  [463, 31, 132, 13, S],
  [463, 31, 306, 13, S],
  [299, 51, 405, 13, S],
  [135, -2, 405, 13, S],
  [-29, 51, 331, 13, S],
  [-193, -2, 257, 13, S],
  [-193, 51, 109, 13, S],
  [-193, 31, -42, 13, S],
  [-120, 30, -190, 13, S],
  [43, -7, -329, 13, S],
  [139, -7, -350, 13, S],
  [219, 42, -464, 13, S],
  [444, 15, -685, 13, S]
];
var legs = [["The Drop", 1], ["The Water", 3], ["West Side", 5], ["Downtown", 11], ["The Bridge", rings.length - 1]].map(([name, end]) => ({ name, end }));
var windows = { novice: [60, 90], expert: [40, 50] };
var margin = 3;
var topSpeed = 200;
var pace = 150;
var flat = (a, b) => Math.hypot(b[0] - a[0], b[2] - a[2]);
var from = [start.x, start.y, start.z, start.r];
var before = (i) => i ? rings[i - 1] : from;
function facing(i) {
  const a = before(i), b = rings[i], c = rings[Math.min(rings.length - 1, i + 1)];
  let x = 0, z = 0;
  for (const [p, q] of [[a, b], [b, c]]) {
    const d = flat(p, q);
    if (d) {
      x += (q[0] - p[0]) / d;
      z += (q[2] - p[2]) / d;
    }
  }
  return Math.abs(x) > Math.abs(z) ? [Math.sign(x), 0] : [0, Math.sign(z) || 1];
}
var length = rings.reduce((sum, ring, i) => sum + flat(before(i), ring), 0);
var fastest = rings.map((ring, i) => Math.floor(100 * Math.max(0, flat(before(i), ring) - ring[3] - before(i)[3] - 2 * margin) / topSpeed));
var fastestRun = Math.floor(fastest.reduce((sum, leg) => sum + leg, 0) * topSpeed / pace);

// src/game/routes/manhattan.js
var manhattan_exports = {};
__export(manhattan_exports, {
  facing: () => facing2,
  fastest: () => fastest2,
  fastestRun: () => fastestRun2,
  legs: () => legs2,
  length: () => length2,
  margin: () => margin2,
  north: () => north2,
  pace: () => pace2,
  physics: () => physics2,
  rings: () => rings2,
  start: () => start2,
  title: () => title2,
  topSpeed: () => topSpeed2,
  version: () => version2,
  windows: () => windows2
});
var physics2 = "2.8";
var version2 = "manhattan-4-p2.6";
var title2 = "\u73AF\u5C9B\u7ADE\u901F";
var north2 = [1, 0];
var start2 = { x: 0.85, y: 519.1, z: 4.3, r: 16 };
var S2 = "sphere";
var rings2 = [
  [35, 280, -43, 13, S2],
  [288, 60, -332, 13, S2],
  [627, 64, -431, 13, S2],
  [861, 12, -490, 13, S2],
  [1084, 40, -510, 13, S2],
  [1169, 60, -226, 13, S2],
  [772, 40, -139.6, 13, S2],
  [640, 25, -139.6, 13, S2],
  [575, 15, -220, 13, S2],
  [445, 50, -226, 13, S2],
  [210, 66, -226, 13, S2],
  [16, 64, -226, 13, S2],
  [-194, 38, -143, 13, S2],
  [-352, 37, -84, 13, S2],
  [-509, 50, -24, 13, S2],
  [-645, 55.5, 46, 13, S2],
  [-790, 8, 135, 13, S2]
];
var legs2 = [
  ["\u9AD8\u5854\u98DE\u8DC3", 0],
  ["\u767E\u8001\u6C47", 2],
  ["\u65F6\u4EE3\u5E7F\u573A", 4],
  ["\u7B2C48\u8857", 5],
  ["\u697C\u95F4\u7A7F\u68AD", 7],
  ["\u5E03\u83B1\u6069\u7279\u516C\u56ED", 9],
  ["\u5148\u9A71\u5E7F\u573A", 11],
  ["\u659C\u7A7F\u8857\u533A", 15],
  ["\u9EA6\u8FEA\u900A\u5E7F\u573A", rings2.length - 1]
].map(([name, end]) => ({ name, end }));
var windows2 = { novice: [187, 276], expert: [180, 222], ratio: 0.95 };
var margin2 = 3;
var topSpeed2 = 200;
var pace2 = 150;
var flat2 = (a, b) => Math.hypot(b[0] - a[0], b[2] - a[2]);
var from2 = [start2.x, start2.y, start2.z, start2.r];
var before2 = (i) => i ? rings2[i - 1] : from2;
function facing2(i) {
  const a = before2(i), b = rings2[i], c = rings2[Math.min(rings2.length - 1, i + 1)];
  let x = 0, z = 0;
  for (const [p, q] of [[a, b], [b, c]]) {
    const d = flat2(p, q);
    if (d) {
      x += (q[0] - p[0]) / d;
      z += (q[2] - p[2]) / d;
    }
  }
  return Math.abs(x) > Math.abs(z) ? [Math.sign(x), 0] : [0, Math.sign(z) || 1];
}
var length2 = rings2.reduce((sum, ring, i) => sum + flat2(before2(i), ring), 0);
var fastest2 = rings2.map((ring, i) => Math.floor(100 * Math.max(0, flat2(before2(i), ring) - ring[3] - before2(i)[3] - 2 * margin2) / topSpeed2));
var fastestRun2 = Math.floor(fastest2.reduce((sum, leg) => sum + leg, 0) * topSpeed2 / pace2);

// src/game/courses/code.js
var FORMAT = 1;
var MOST = 30;
var RADIUS = 13;
var SPACING = 2 * RADIUS + 4;
var LONGEST = 600;
var REACH = 2e4;
var LOW = -30;
var HIGH = 600;
var FEET = 1;
var cities = { m: "manhattan", s: "sunset" };
var letters = Object.fromEntries(Object.entries(cities).map(([k, v]) => [v, k]));
var DIGITS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
var VALUE = new Map([...DIGITS].map((c, i) => [c, i]));
function base64(bytes) {
  let out = "";
  for (let i = 0; i < bytes.length; i += 3) {
    const n = bytes[i] << 16 | (bytes[i + 1] ?? 0) << 8 | (bytes[i + 2] ?? 0);
    const count2 = Math.min(3, bytes.length - i) + 1;
    for (let k = 0; k < count2; k++) out += DIGITS[n >> 18 - 6 * k & 63];
  }
  return out;
}
function unbase64(text) {
  if (text.length % 4 === 1) return null;
  const bytes = [];
  for (let i = 0; i < text.length; i += 4) {
    let n = 0, count2 = 0;
    for (let k = 0; k < 4; k++) {
      const c = text[i + k];
      if (c === void 0) {
        n <<= 6;
        continue;
      }
      const v = VALUE.get(c);
      if (v === void 0) return null;
      n = n << 6 | v;
      count2++;
    }
    for (let k = 0; k < count2 - 1; k++) bytes.push(n >> 16 - 8 * k & 255);
  }
  return bytes;
}
function check(bytes) {
  let h = 2166136261;
  for (const b of bytes) h = Math.imul(h ^ b, 16777619) >>> 0;
  return [(h >>> 24 ^ h >>> 8) & 255, (h >>> 16 ^ h) & 255];
}
function put(bytes, n) {
  let z = n < 0 ? -2 * n - 1 : 2 * n;
  while (z >= 128) {
    bytes.push(z % 128 | 128);
    z = Math.floor(z / 128);
  }
  bytes.push(z);
}
function reader(bytes, end) {
  let at = 0;
  return {
    next() {
      let z = 0, scale = 1;
      for (let k = 0; k < 4; k++) {
        if (at >= end) return void 0;
        const b = bytes[at++];
        z += (b & 127) * scale;
        if (b < 128) return z % 2 ? -(z + 1) / 2 : z / 2;
        scale *= 128;
      }
      return void 0;
    },
    get at() {
      return at;
    }
  };
}
var whole = (n) => Math.round(n) || 0;
var within2 = (x, y, z) => Math.abs(x) <= REACH && Math.abs(z) <= REACH && y >= LOW && y <= HIGH;
function encode({ city, start: start3, orbs }) {
  const letter = letters[city];
  if (!letter || !start3 || !orbs?.length || orbs.length > MOST) return null;
  const bytes = [];
  const s = [start3.x, start3.y - FEET, start3.z].map((n) => whole(n * 10));
  if (!within2(s[0] / 10, s[1] / 10, s[2] / 10)) return null;
  for (const n of s) put(bytes, n);
  put(bytes, orbs.length);
  let last = s;
  for (const orb of orbs) {
    const p = [orb.x, orb.y, orb.z].map((n) => whole(n * 10));
    if (!within2(p[0] / 10, p[1] / 10, p[2] / 10)) return null;
    for (let k = 0; k < 3; k++) put(bytes, p[k] - last[k]);
    last = p;
  }
  bytes.push(...check(bytes));
  return FORMAT + letter + "." + base64(bytes);
}
function decode(text) {
  if (typeof text !== "string" || text.length > LONGEST) return null;
  const head = /^(\d)([a-z])\.([A-Za-z0-9_-]+)$/.exec(text);
  if (!head || Number(head[1]) !== FORMAT || !cities[head[2]]) return null;
  const bytes = unbase64(head[3]);
  if (!bytes || bytes.length < 6) return null;
  const end = bytes.length - 2, [a, b] = check(bytes.slice(0, end));
  if (a !== bytes[end] || b !== bytes[end + 1]) return null;
  const read2 = reader(bytes, end);
  const s = [read2.next(), read2.next(), read2.next()];
  if (s.some((n) => n === void 0)) return null;
  if (!within2(s[0] / 10, s[1] / 10, s[2] / 10)) return null;
  const start3 = { x: s[0] / 10, y: (s[1] + 10 * FEET) / 10, z: s[2] / 10 };
  const count2 = read2.next();
  if (!Number.isInteger(count2) || count2 < 1 || count2 > MOST) return null;
  const orbs = [];
  let last = s;
  for (let i = 0; i < count2; i++) {
    const p = [read2.next(), read2.next(), read2.next()];
    if (p.some((n) => n === void 0)) return null;
    for (let k = 0; k < 3; k++) p[k] += last[k];
    if (!within2(p[0] / 10, p[1] / 10, p[2] / 10)) return null;
    orbs.push({ x: p[0] / 10, y: p[1] / 10, z: p[2] / 10 });
    last = p;
  }
  if (read2.at !== end) return null;
  const course = { city: cities[head[2]], start: start3, orbs, code: text };
  return encode(course) === text ? course : null;
}

// src/game/courses/course.js
var MARGIN = 3;
function floors(made) {
  const from3 = [made.start, ...made.orbs].map((o) => ({ ...o, r: RADIUS }));
  const fastest4 = made.orbs.map((o, i) => Math.floor(100 * Math.max(
    0,
    Math.hypot(o.x - from3[i].x, o.z - from3[i].z) - RADIUS - from3[i].r - 2 * MARGIN
  ) / topSpeed));
  return { rings: made.orbs, fastest: fastest4, fastestRun: Math.floor(fastest4.reduce((a, b) => a + b, 0) * topSpeed / pace) };
}

// src/game/courses/net.js
var NAME = 24;
var DAILY = 50;
var SHOWN = 50;
var idOf = (route) => /^c-([0-9a-z]{8})$/.exec(route ?? "")?.[1] ?? null;

// worker/courses.js
var courses = /* @__PURE__ */ new Map([[version, course_exports], [version2, manhattan_exports]]);
var cities2 = /* @__PURE__ */ new Map([["sunset", course_exports], ["manhattan", manhattan_exports]]);
var cityOf = (course) => [...cities2].find(([, c]) => c === course)?.[0];
var family = (route) => String(route).replace(/-\d.*$/, "");
var kin = (route) => [...courses.keys()].find((k) => family(k) === family(route)) ?? version;
var remembered = 3e4;
var found = /* @__PURE__ */ new WeakMap();
async function courseOf(db, route, now) {
  if (courses.has(route)) return courses.get(route);
  const id = idOf(typeof route === "string" ? route : "");
  if (!id || !db) return null;
  const kept3 = Number.isFinite(now) ? found.get(db)?.get(route) : null;
  if (kept3 && now >= kept3.at && now - kept3.at < remembered) return kept3.course;
  const row = await db.prepare("SELECT code,name FROM community_courses WHERE id=? AND hidden=0 AND deleted=0").bind(id).first().catch(() => null);
  const made = row && decode(row.code);
  const course = made ? { version: route, title: row.name, city: made.city, made: id, ...floors(made) } : null;
  if (course && Number.isFinite(now)) {
    if (!found.has(db)) found.set(db, /* @__PURE__ */ new Map());
    const map = found.get(db);
    if (map.size >= 500) map.delete(map.keys().next().value);
    map.delete(route);
    map.set(route, { course, at: now });
  }
  return course;
}

// worker/attempts.js
var uuid2 = /^[\da-f]{8}-[\da-f]{4}-4[\da-f]{3}-[89ab][\da-f]{3}-[\da-f]{12}$/;
var validID2 = (id) => typeof id === "string" && uuid2.test(id);
var within3 = (n, max) => Number.isSafeInteger(n) && n >= 0 && n <= max;
var date2 = (ms) => new Date(ms).toISOString().slice(0, 10);
var longest = 36e4;
var stuck = 6e4;
var ends = ["finish", "restart", "strayed", "timeout", "idle", "hidden", "lost"];
var keys2 = [
  "version",
  "attempt",
  "session",
  "player",
  "revision",
  "course",
  "physics",
  "input",
  "assist",
  "tier",
  "number",
  "veteran",
  "end",
  "splits",
  "elapsed_cs",
  "breaks",
  "missed"
];
function valid2(p, course = courses.get(p?.course)) {
  if (!p || typeof p !== "object" || Array.isArray(p)) return false;
  const look = lookIn(p);
  if (!look || Object.keys(p).length !== keys2.length + (look.person ? 3 : 0) || !keys2.every((k) => k in p)) return false;
  if (p.version !== 1 || ![p.attempt, p.session, p.player].every(validID2) || (/* @__PURE__ */ new Set([p.attempt, p.session, p.player])).size !== 3 || !within3(p.revision, 1e3) || !p.revision || !course || course.version !== p.course || typeof p.physics !== "string" || !/^\d{1,3}(\.\d{1,3}){0,3}$/.test(p.physics) || !["keyboard", "touch", "gamepad"].includes(p.input) || !within3(p.assist, 1) || !["low", "high"].includes(p.tier) || !within3(p.number, 1e4) || !p.number || !within3(p.veteran, 1) || !ends.includes(p.end) || !within3(p.breaks, 1e3) || !within3(p.missed, 1e4) || !within3(p.elapsed_cs, longest) || !Array.isArray(p.splits)) return false;
  const { rings: rings3, fastest: fastest4 } = course;
  if (p.splits.length > rings3.length) return false;
  let last = 0;
  for (let i = 0; i < p.splits.length; i++) {
    const s = p.splits[i];
    if (!within3(s, longest) || s - last < Math.max(1, fastest4[i])) return false;
    last = s;
  }
  const finished = p.splits.length === rings3.length;
  if (finished !== (p.end === "finish")) return false;
  return p.elapsed_cs >= last && p.elapsed_cs - last <= stuck && (!finished || p.elapsed_cs === last);
}
var fields2 = [
  "attempt_id",
  "session_id",
  "player_id",
  "day",
  "received_at",
  "course",
  "physics",
  "input_type",
  "assist",
  "tier",
  "number",
  "veteran",
  "end_reason",
  "rings",
  "splits",
  "time_cs",
  "elapsed_cs",
  "since_ring_cs",
  "breaks",
  "missed",
  "revision",
  "person",
  "outfit",
  "rope"
];
var updates2 = [
  "received_at",
  "end_reason",
  "rings",
  "splits",
  "time_cs",
  "elapsed_cs",
  "since_ring_cs",
  "breaks",
  "missed",
  "revision",
  "person",
  "outfit",
  "rope"
];
var upsert = `INSERT INTO race_attempts (${fields2.join(",")}) VALUES (${fields2.map(() => "?").join(",")})
  ON CONFLICT(attempt_id) DO UPDATE SET ${updates2.map((k) => k + "=excluded." + k).join(",")}
  WHERE excluded.player_id=race_attempts.player_id AND excluded.session_id=race_attempts.session_id
    AND race_attempts.end_reason IN ('idle','hidden')
    AND excluded.revision>race_attempts.revision
    AND excluded.rings>=race_attempts.rings AND excluded.elapsed_cs>=race_attempts.elapsed_cs`;
function reply2(status) {
  return new Response(null, { status, headers: { "Cache-Control": "no-store" } });
}
async function attempts(request, db, now = Date.now(), { send, play = db, remember = false } = {}) {
  const size = Number(request.headers.get("Content-Length"));
  if (!db || request.method !== "POST" || request.headers.get("Origin") !== new URL(request.url).origin || request.headers.get("Content-Type")?.split(";")[0] !== "application/json" || !within3(size, 1024) || !size) return reply2(404);
  const p = await request.json().catch(() => null);
  const course = await courseOf(play, p?.course, remember ? now : void 0).catch(() => null);
  if (!valid2(p, course)) return reply2(400);
  try {
    const [attempt, session, player] = await Promise.all([digest(p.attempt), digest(p.session), digest(p.player)]);
    const last = p.splits.at(-1) || 0, finished = p.end === "finish", look = lookIn(p);
    const values = [
      attempt,
      session,
      player,
      date2(now),
      Math.floor(now / 1e3),
      p.course,
      p.physics,
      p.input,
      p.assist,
      p.tier,
      p.number,
      p.veteran,
      p.end,
      p.splits.length,
      JSON.stringify(p.splits),
      finished ? last : null,
      p.elapsed_cs,
      p.elapsed_cs - last,
      p.breaks,
      p.missed,
      p.revision,
      look.person,
      look.outfit,
      look.rope
    ];
    if (send) {
      send([{ table: "attempt", row: Object.fromEntries(fields2.map((k, i) => [k, values[i]])) }]);
      return reply2(204);
    }
    await db.prepare(upsert).bind(...values).run();
    return reply2(204);
  } catch (error) {
    if (/no such table/i.test(String(error?.message))) return reply2(204);
    trouble("attempt", error);
    return reply2(503);
  }
}

// worker/vitals.js
var devices = ["phone", "tablet", "desktop"];
var families = ["apple", "adreno", "mali", "powervr", "xclipse", "intel", "nvidia", "amd", "software", "other", "none"];
var details = {
  stage: /^(?:page|scene|world|frame|input|failed)$/,
  time: /^(?:5|10|20|40|80|more)$/,
  // While loading or in play, as the player saw it; or lost as it was made and
  // saved by a later try, with which, and again once such a page has drawn or
  // has lost that context too.
  lost: /^(?:load|play|saved (?:[2-9]|drawn|lost))$/,
  // Each lost context again, by what the page was doing, its city and whether
  // it was in sight, once more if the browser gave the context back, and once
  // more if its tab had lost one before; and
  // the pages opened right after a loss that drew the game again. On an
  // iPhone or iPad also the step of the load that failed, and the step after
  // which the card first said it had no memory left. On an Android phone or
  // tablet in Manhattan also, for a loss in play: the seconds into play, what
  // was last done on the card, the seconds since the page's last turn to draw
  // and whether Auto was at its lowest.
  loss: /^(?:open|build|draw|early|play) (?:manhattan|sunset) (?:hidden|back|seen|restored|again)$|^(?:manhattan|sunset) returned$|^at (?:made|sent (?:25|50|75|100)|baked|player|programs|drawn|turned|picture) (?:manhattan|sunset)(?: memory)?$|^in (?:0|5|10|20|30) (?:size|bake|tile|none) (?:0|0\.5|2) (?:bottom|above)$/,
  error: /^[\da-f]{8} [\x20-\x7e]{1,80}$/,
  // A page's average frame rate over its first half minute of play, by city.
  rate: /^(?:manhattan|sunset) (?:0|10|15|20|25|30|35|40|45|50|55)$/,
  // The same rate, for a page whose Auto chose where to start, with how.
  start: /^(?:manhattan|sunset) (?:kept|lower|top) (?:0|10|15|20|25|30|35|40|45|50|55)$/,
  // The same rate in Manhattan, with how it drew its squares, where that
  // was chosen at random.
  split: /^(?:view|reach) (?:0|10|15|20|25|30|35|40|45|50|55)$/,
  // Whether Manhattan started its workers with the page, where that was
  // chosen at random: as chosen, at the city built, and at the first frame
  // with its load-time bucket.
  early: /^(?:on|off) (?:drawn|chosen|world|frame (?:5|10|20|40|80|more))$/,
  view: /^(?:0|8|16|32|64|128) (?:0|20|40|60|80|cut) (?:0|20|40|60|80) (?:0|10|15|20|25|30|35|40|45|50|55)$/,
  floor: /^(?:0|8|16|32|64|128) (?:0|20|40|60|80|cut) (?:0|20|40|60|80) (?:0|10|15|20|25|30|35|40|45|50|55)$/,
  // The same rate, with the main thread's own milliseconds per frame.
  busy: /^(?:manhattan|sunset) (?:0|10|15|20|25|30|35|40|45|50|55) (?:0|5|10|20|30|45)$/,
  // Where a load's time went, at its first frame: by city and the load's
  // time band, each phase's seconds; or only that it was hidden for part
  // of it. And a page hidden or closed while loading: where, after how long.
  took: /^(?:manhattan|sunset) (?:5|10|20|40|80|more) (?:(?:download|stage|city|uploads|draws|rest) (?:0|2|5|15|40)|hidden)$/,
  wait: /^(?:manhattan|sunset) (?:download|stage|city|uploads|draws|rest) (?:5|10|20|40|80|more)$/,
  // What a page held on the graphics card after its first half minute of
  // play, by city: the megabytes of buffers, textures and renderbuffers it
  // had asked for, in bands named by their lower edge.
  held: /^(?:manhattan|sunset) (?:0|200|300|400|500|600|700|800|1000|1500)$/,
  // A page the browser ended while it was in sight, told by the page that
  // followed it in the tab: its city, the last stage it reached, the
  // seconds since, the band of what it held at its last word where it had
  // told (h and the megabytes), whether it was with the crowd, and whether
  // the page before it was ended too.
  died: /^(?:manhattan|sunset) (?:start|page|scene|world|frame|input) (?:0|5|10|15|20|30|60|120|300|600)(?: h(?:0|200|300|400|500|600|700|800|1000|1500))?(?: crowd)?(?: again)?$/
};
var messages = 400;
var count = `INSERT INTO load_counts (day,device,gpu,kind,detail,n)
  SELECT ?1,?2,?3,?4,?5,1
  WHERE ?4!='error'
    OR (SELECT COUNT(*) FROM load_counts WHERE day=?1 AND kind='error')<${messages}
    OR EXISTS(SELECT 1 FROM load_counts WHERE day=?1 AND device=?2 AND gpu=?3 AND kind=?4 AND detail=?5)
  ON CONFLICT(day,device,gpu,kind,detail) DO UPDATE SET n=n+1`;
var date3 = (ms) => new Date(ms).toISOString().slice(0, 10);
var day2 = 864e5;
function valid3(p) {
  return p?.version === 1 && Object.keys(p).length === 4 && devices.includes(p.device) && families.includes(p.gpu) && Array.isArray(p.events) && p.events.length > 0 && p.events.length <= 6 && p.events.every((e) => Array.isArray(e) && e.length === 2 && Object.hasOwn(details, e[0]) && typeof e[1] === "string" && details[e[0]].test(e[1]));
}
function reply3(status) {
  return new Response(null, { status, headers: { "Cache-Control": "no-store" } });
}
async function vitals(request, db, now = Date.now(), { send } = {}) {
  const size = Number(request.headers.get("Content-Length"));
  if (!db || request.method !== "POST" || request.headers.get("Origin") !== new URL(request.url).origin || request.headers.get("Content-Type")?.split(";")[0] !== "application/json" || !(size > 0 && size <= 1024)) return reply3(404);
  const p = await request.json().catch(() => null);
  if (!valid3(p)) return reply3(400);
  try {
    const today = date3(now);
    if (send) {
      send(p.events.map(([kind, detail]) => ({ table: "count", row: { day: today, device: p.device, gpu: p.gpu, kind, detail, n: 1 } })));
      return reply3(204);
    }
    const add = db.prepare(count);
    await db.batch(p.events.map(([kind, detail]) => add.bind(today, p.device, p.gpu, kind, detail)));
    return reply3(204);
  } catch (error) {
    trouble("vitals", error);
    return reply3(503);
  }
}
function sweep(db, now = Date.now()) {
  return db.prepare("DELETE FROM load_counts WHERE day<?").bind(date3(now - 89 * day2)).run();
}

// worker/history.js
var overlap = 300;
var horizon = 7;
var keepDays = 90;
var archiveAfter = 60;
var day3 = 864e5;
var date4 = (ms) => new Date(ms).toISOString().slice(0, 10);
var counters = [
  "active_ms",
  "frames",
  "swings",
  "dives",
  "jumps",
  "climbs",
  "resets",
  "challenges",
  "finishes",
  "metres",
  "swing_ms",
  "run_ms",
  "air_ms",
  "climb_ms",
  "swim_ms"
];
var inputs = ["keyboard", "touch", "gamepad"];
var flags = {
  players: "1",
  repeaters: "sessions>=2",
  engaged: "active_ms>=60000",
  swingers: "swings>0",
  racers: "challenges>0",
  finishers: "finishes>0"
};
var sums = ["sessions", ...counters];
function totals(rows2, input, sign) {
  const add = sign > 0;
  const columns2 = [...Object.keys(flags), ...sums, ...add ? ["peak_cms"] : []];
  const values = [
    ...Object.values(flags).map((f) => `${add ? "" : "-"}SUM(${f})`),
    ...sums.map((k) => `${add ? "" : "-"}SUM(${k})`),
    ...add ? ["MAX(peak_cms)"] : []
  ];
  return `INSERT INTO play_day_totals (day,input_type,${columns2.join(",")})
    SELECT day,${input},${values.join(",")} FROM (${rows2}) WHERE true GROUP BY day${input === "input_type" ? ",input_type" : ""}
    ON CONFLICT(day,input_type) DO UPDATE SET ${columns2.map((c) => c === "peak_cms" ? "peak_cms=MAX(peak_cms,excluded.peak_cms)" : `${c}=${c}+excluded.${c}`).join(",")}`;
}
var columns = ["sessions", "peak_cms", ...counters];
var wholeDays = `SELECT o.day,o.player_id,${columns.map((k) => (k === "peak_cms" ? "MAX" : "SUM") + `(o.${k}) AS ${k}`).join(",")}
  FROM (SELECT DISTINCT day,player_id FROM player_stage) t CROSS JOIN player_days o ON o.day=t.day AND o.player_id=t.player_id
  GROUP BY o.day,o.player_id`;
var lifetime = ["sessions", "active_ms", "challenges", "finishes"];
var perInput = inputs.flatMap((i) => ["sessions", "challenges", "finishes"].map((k) => [i + "_" + k, i, k]));
var playStage = `WITH player_stage (day,player_id,input_type,${columns.join(",")}) AS MATERIALIZED (
    SELECT s.day,s.player_id,s.input_type,COUNT(*),MAX(s.peak_cms),${counters.map((k) => `SUM(s.${k})`).join(",")}
    FROM (SELECT DISTINCT player_id,day,input_type FROM play_sessions INDEXED BY play_recent WHERE updated_at>=?1 AND day>=?2) k
    CROSS JOIN play_sessions s ON s.player_id=k.player_id AND s.day=k.day AND s.input_type=k.input_type
    GROUP BY s.day,s.player_id,s.input_type)
  `;
var playChanged = columns.map((k) => "player_days." + k).join(",");
var staged = (q) => q.includes("player_stage") ? playStage + q : q;
var playFold = [
  // Browsers seen for the first time: on their first day, and in all.
  `INSERT INTO play_day_totals (day,input_type,new_players)
    SELECT first,'all',COUNT(*) FROM (SELECT player_id,MIN(day) AS first FROM player_stage n
      WHERE NOT EXISTS (SELECT 1 FROM play_players p WHERE p.player_id=n.player_id) GROUP BY player_id) WHERE true GROUP BY first
    ON CONFLICT(day,input_type) DO UPDATE SET new_players=new_players+excluded.new_players`,
  `INSERT INTO play_totals (key,value)
    SELECT 'players',COUNT(DISTINCT player_id) FROM player_stage n
    WHERE NOT EXISTS (SELECT 1 FROM play_players p WHERE p.player_id=n.player_id)
    ON CONFLICT(key) DO UPDATE SET value=value+excluded.value`,
  `INSERT INTO play_players (player_id,first_day,last_day)
    SELECT player_id,MIN(day),MAX(day) FROM player_stage WHERE true GROUP BY player_id
    ON CONFLICT(player_id) DO UPDATE SET last_day=excluded.last_day WHERE excluded.last_day>play_players.last_day`,
  // Racers: those among the browsers read that had raced come off, and
  // those that have raced after this pass go back on.
  `INSERT INTO play_totals (key,value)
    SELECT 'racers',-COUNT(*) FROM play_players WHERE challenges>0 AND player_id IN (SELECT player_id FROM player_stage)
    ON CONFLICT(key) DO UPDATE SET value=value+excluded.value`,
  // What the days read held before comes off the day totals...
  totals(`SELECT o.* FROM player_stage n CROSS JOIN player_days o
    ON o.day=n.day AND o.player_id=n.player_id AND o.input_type=n.input_type`, "input_type", -1),
  totals(wholeDays, "'all'", -1),
  // ...and the difference goes onto each browser's lifetime sums...
  `UPDATE play_players SET ${[...lifetime, ...perInput.map(([c]) => c)].map((c) => `${c}=play_players.${c}+d.${c}`).join(",")}
    FROM (SELECT n.player_id,${[
    ...lifetime.map((k) => `SUM(n.${k}-COALESCE(o.${k},0)) AS ${k}`),
    ...perInput.map(([c, i, k]) => `SUM(CASE WHEN n.input_type='${i}' THEN n.${k}-COALESCE(o.${k},0) ELSE 0 END) AS ${c}`)
  ].join(",")}
      FROM player_stage n LEFT JOIN player_days o
        ON o.day=n.day AND o.player_id=n.player_id AND o.input_type=n.input_type GROUP BY n.player_id) d
    WHERE play_players.player_id=d.player_id
      AND (${[...lifetime, ...perInput.map(([c]) => c)].map((c) => "d." + c).join(",")}) IS NOT (${[...lifetime, ...perInput].map(() => "0").join(",")})`,
  // ...the days take their new sums...
  `INSERT INTO player_days SELECT * FROM player_stage WHERE true
    ON CONFLICT(day,player_id,input_type) DO UPDATE SET ${columns.map((k) => `${k}=excluded.${k}`).join(",")}
    WHERE (${playChanged}) IS NOT (${columns.map((k) => "excluded." + k).join(",")})`,
  // ...and what they hold now goes onto the day totals.
  totals("SELECT * FROM player_stage", "input_type", 1),
  totals(wholeDays, "'all'", 1),
  `INSERT INTO play_totals (key,value)
    SELECT 'racers',COUNT(*) FROM play_players WHERE challenges>0 AND player_id IN (SELECT player_id FROM player_stage)
    ON CONFLICT(key) DO UPDATE SET value=value+excluded.value`,
  `INSERT INTO play_totals (key,value) SELECT 'through',COALESCE(MAX(updated_at),0) FROM play_sessions WHERE true
    ON CONFLICT(key) DO UPDATE SET value=MAX(value,excluded.value)`
].map(staged);
var attemptGroup = "day,course,input_type,person";
var folded = ["day", "course", "input_type", "person", "finished", "time_cs", "open", "received_at"];
var attemptStage = `WITH attempt_stage (attempt_id,${folded.join(",")}) AS MATERIALIZED (
    SELECT attempt_id,day,course,input_type,COALESCE(person,''),end_reason='finish',
    CASE WHEN end_reason='finish' THEN time_cs END,end_reason IN ('idle','hidden'),received_at
    FROM race_attempts WHERE received_at>=?1 AND day>=?2)
  `;
var attemptFold = [
  // What each was counted as before comes off, what it is now goes on.
  `INSERT INTO attempt_days (${attemptGroup},attempts,finishes)
    SELECT f.day,f.course,f.input_type,f.person,-COUNT(*),-SUM(f.finished)
    FROM attempt_stage n CROSS JOIN attempt_folds f ON f.attempt_id=n.attempt_id WHERE true GROUP BY f.day,f.course,f.input_type,f.person
    ON CONFLICT(${attemptGroup}) DO UPDATE SET attempts=attempts+excluded.attempts,finishes=finishes+excluded.finishes`,
  `INSERT INTO attempt_days (${attemptGroup},attempts,finishes,best_cs)
    SELECT ${attemptGroup},COUNT(*),SUM(finished),MIN(time_cs) FROM attempt_stage WHERE true GROUP BY ${attemptGroup}
    ON CONFLICT(${attemptGroup}) DO UPDATE SET attempts=attempts+excluded.attempts,finishes=finishes+excluded.finishes,
      best_cs=COALESCE(MIN(best_cs,excluded.best_cs),best_cs,excluded.best_cs)`,
  `INSERT INTO attempt_folds SELECT * FROM attempt_stage WHERE true
    ON CONFLICT(attempt_id) DO UPDATE SET day=excluded.day,course=excluded.course,input_type=excluded.input_type,
      person=excluded.person,finished=excluded.finished,time_cs=excluded.time_cs,open=excluded.open,received_at=excluded.received_at
    WHERE (${folded.map((k) => "attempt_folds." + k).join(",")}) IS NOT (${folded.map((k) => "excluded." + k).join(",")})`,
  // Forget attempts that can no longer change: ended for good and out of
  // the window, or too old to be read.
  "DELETE FROM attempt_folds WHERE open=0 AND received_at<?1",
  "DELETE FROM attempt_folds WHERE open=1 AND received_at<?3",
  `INSERT INTO play_totals (key,value) SELECT 'attempts_through',COALESCE(MAX(received_at),0) FROM race_attempts WHERE true
    ON CONFLICT(key) DO UPDATE SET value=MAX(value,excluded.value)`
].map((q) => q.includes("attempt_stage") ? attemptStage + q : q);
var bound = (db, q, values) => {
  const n = Math.max(0, ...[...q.matchAll(/\?(\d)/g)].map((m) => Number(m[1])));
  return n ? db.prepare(q).bind(...values.slice(0, n)) : db.prepare(q);
};
async function fold(db, now = Date.now()) {
  const marks = await db.prepare("SELECT key,value FROM play_totals WHERE key IN ('through','attempts_through')").all();
  const mark = Object.fromEntries(marks.results.map((r) => [r.key, r.value]));
  if (!Number.isSafeInteger(mark.through)) return false;
  const from3 = date4(now - horizon * day3);
  const since = Math.max(0, mark.through - overlap);
  await db.batch(playFold.map((q) => bound(db, q, [since, from3])));
  const after = Math.max(0, (mark.attempts_through ?? 0) - overlap);
  const oldest = Math.floor(Date.parse(from3) / 1e3);
  await db.batch(attemptFold.map((q) => bound(db, q, [after, from3, oldest])));
  await db.prepare("DELETE FROM player_days WHERE day=(SELECT MIN(day) FROM player_days WHERE day<?)").bind(date4(now - keepDays * day3)).run();
  return true;
}
var archived = [
  { table: "play_sessions", key: "session_id", stamp: "updated_at" },
  { table: "race_attempts", key: "attempt_id", stamp: "received_at" }
];
var page = 2e3;
var most = 5e4;
async function digest2(text) {
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return Array.from(new Uint8Array(bytes), (n) => n.toString(16).padStart(2, "0")).join("");
}
var through = (bytes, stream) => new Response(new Blob([bytes]).stream().pipeThrough(stream)).arrayBuffer();
var gzip = (text) => through(new TextEncoder().encode(text), new CompressionStream("gzip"));
var gunzip = async (bytes) => new TextDecoder().decode(await through(bytes, new DecompressionStream("gzip")));
var archiveKey = (table, day7, part) => `history/${table}/${day7}${part ? "." + part : ""}.ndjson.gz`;
async function archive(db, bucket, now = Date.now()) {
  if (!db || !bucket) return [];
  const marks = await db.prepare("SELECT key,value FROM play_totals WHERE key IN ('through','attempts_through')").all();
  const mark = Object.fromEntries(marks.results.map((r) => [r.key, r.value]));
  if (!Number.isSafeInteger(mark.through)) return [];
  const cutoff = date4(now - archiveAfter * day3);
  const moved2 = [];
  for (const t of archived) {
    const oldest = (await db.prepare(`SELECT MIN(day) AS day FROM ${t.table}`).first())?.day;
    if (typeof oldest !== "string" || oldest >= cutoff) continue;
    const read2 = (t.table === "play_sessions" ? mark.through : mark.attempts_through ?? 0) - overlap;
    const done = await archiveDay(db, bucket, t, oldest, read2);
    if (done) moved2.push(done);
  }
  return moved2;
}
async function archiveDay(db, bucket, { table, key, stamp }, day7, read2) {
  const lines = [];
  let last = "", newest = 0, first = null;
  for (; ; ) {
    const { results } = await db.prepare(`SELECT * FROM ${table} WHERE day=? AND ${key}>? AND ${stamp}<=?
      ORDER BY ${key} LIMIT ${page}`).bind(day7, last, read2).all();
    for (const row of results) {
      lines.push(JSON.stringify(row));
      newest = Math.max(newest, row[stamp]);
      first ??= row[key];
    }
    if (results.length < page || lines.length >= most) break;
    last = results.at(-1)[key];
  }
  if (!lines.length) return null;
  last = JSON.parse(lines.at(-1))[key];
  const text = lines.join("\n") + "\n";
  const sha256 = await digest2(text);
  const part = (await db.prepare("SELECT COALESCE(MAX(part)+1,0) AS part FROM history_archive WHERE tbl=? AND day=?").bind(table, day7).first())?.part ?? 0;
  const name = archiveKey(table, day7, part);
  await bucket.put(name, await gzip(text), {
    httpMetadata: { contentType: "application/gzip" },
    customMetadata: { rows: String(lines.length), sha256 }
  });
  const back = await bucket.get(name);
  if (!back) throw new Error("archive: " + name + " not found after writing");
  const copy = await gunzip(await back.arrayBuffer());
  if (copy.split("\n").length - 1 !== lines.length || await digest2(copy) !== sha256) throw new Error("archive: " + name + " does not match");
  const upto = newest;
  const [, gone] = await db.batch([
    db.prepare("INSERT INTO history_archive (tbl,day,part,key,rows,sha256,at) VALUES (?,?,?,?,?,?,?)").bind(table, day7, part, name, lines.length, sha256, Math.floor(Date.now() / 1e3)),
    db.prepare(`DELETE FROM ${table} WHERE day=? AND ${key} BETWEEN ? AND ? AND ${stamp}<=?`).bind(day7, first, last, upto)
  ]);
  return { table, day: day7, part, rows: lines.length, deleted: gone.meta.changes };
}

// src/game/routes/words.js
var turn = (s) => s.replace(/[a-z]/g, (c) => String.fromCharCode((c.charCodeAt(0) - 84) % 26 + 97));
var list = (s) => turn(s.trim()).split(/\s+/);
var anywhere = list(`
shpx cuhpx spx avtt snttbg jrgonpx gbjryurnq enturnq wvtnobb genaal furznyr ergneq fcnfgvp fynagrlr
anmv uvgyre xxx fjnfgvxn juvgrcbjre fvrturvy qnexvr cvxrl ovgpu ovngpu juber fyhg phag cbea
jnax onfgneq nffubyr nefrubyr fuvgurnq fuvggl qvpxurnq ohyyfuvg qhzonff wnpxnff pbpxfhpx gbffre
chffl gvggl gvggvrf phzfubg oybjwbo unaqwbo evzwbo ohxxnxr tnatonat tbngfr qvyqb wvmm intvan
crqbcuvy cnrqbcuvy zbyrfg vaprfg ahgfnpx onyyfnpx obyybpx uragnv`);
var spared = `
scunthorpe placunt agaporn poorness pornchai pornthip pornthep pornsak pornpan pornpimol swank twank wankel schwank
slutsk slutzk niggard whittler ignazio inazio nazir nazim nazih nazik nazia ashkenazi eskenazi monazi phenazin snazzi`.trim().split(/\s+/);
var whole2 = list(`
nff nffrf nefr nany nahf ohgg phz phzf pbpx pbpxf qvpx qvpxf fuvg fuvgf fug gvg gvgf obbo obbof frk
frkl cvff cravf gjng encr encrq encvfg pyvg ubr ubrf snt sntf ubzb qlxr fcvp puvax puvaxf xvxr pbba
tbbx cnxv arteb wnc jbc ornare zvys cevpx fgsh shx shd gubg xlf vfvf nmm chfl snc cbbs fzhg crqb`);

// src/game/routes/names.js
var shortest = 3;
var longest2 = 12;
var fold2 = (raw) => String(raw ?? "").normalize("NFKD").replace(/\p{M}+/gu, "").replace(/\s+/g, " ");
var stretch = (word) => word.replace(/(.)(?=(.?))/g, (m, c, next) => c === next ? c : c + "+");
var inside = new RegExp(anywhere.map(stretch).join("|"));
var exact = new RegExp("^(?:" + whole2.map(stretch).join("|") + ")$");
var spare = new RegExp("^(?:" + spared.join("|") + ")");
var links = /https?|^www|dotcom|dotgg|dotnet|dotorg|discord|telegram|onlyfans|whatsapp/;
var linkEnd = /^www[ _-]|[ _-](?:dot[ _-]?)?(?:com|net|org|gg|io|xyz|ly|tv)$/;
var reserved = /^(?:admin|administrator|mod|moderator|official|owner|staff|system|support|earthtojake)$/;
var leet = { 0: "o", 1: "i", 2: "z", 3: "e", 4: "a", 5: "s", 6: "g", 7: "t", 8: "b", 9: "g", "@": "a", "$": "s" };
var squash = (s) => s.replace(/[ _-]+/g, "");
var plain2 = (name) => squash(String(name).toLowerCase());
function foul(raw) {
  const humps = fold2(raw).replace(/([A-Z]+)([A-Z][a-z])/g, "$1 $2").replace(/([a-z])([A-Z])/g, "$1 $2").toLowerCase();
  const ends2 = humps.replace(/(?<![a-z\d@$])\d+|\d+(?![a-z\d@$])/g, " ");
  const read2 = (text, one) => text.replace(/[\d@$]/g, (c) => c === "1" ? one : leet[c]);
  const texts = [humps, ends2].flatMap((text) => ["i", "l"].map((one) => read2(text, one))).concat(humps);
  for (const text of texts.concat(texts.map((text2) => text2.replace(/v/g, "u")))) {
    const words = text.split(/[^a-z]+/).filter(Boolean), joined = words.join("");
    if (inside.test(words.map((word) => word.replace(spare, " ")).join("")) || exact.test(joined) || words.some((word) => exact.test(word)))
      return true;
  }
  return false;
}
function check2(raw, most2 = longest2) {
  const name = fold2(raw).trim();
  if (foul(name)) return { error: "blocked" };
  if (/[^A-Za-z0-9 _-]/.test(name)) return { error: "letters" };
  if (name.length < shortest) return { error: "short" };
  if (name.length > most2) return { error: "long" };
  if ((name.match(/[A-Za-z0-9]/g) || []).length < 2) return { error: "letters" };
  const lower = name.toLowerCase(), joined = squash(lower);
  if (links.test(joined) || linkEnd.test(lower)) return { error: "link" };
  if (reserved.test(joined)) return { name, reserved: true };
  return { name };
}
var reasons = {
  short: "\u81F3\u5C11\u8F93\u5165 " + shortest + " \u4E2A\u5B57\u7B26\u3002",
  long: "\u6700\u591A\u8F93\u5165 " + longest2 + " \u4E2A\u5B57\u7B26\u3002",
  letters: "\u4EC5\u652F\u6301\u82F1\u6587\u5B57\u6BCD\u3001\u6570\u5B57\u3001\u7A7A\u683C\u3001\u4E0B\u5212\u7EBF\u548C\u77ED\u6A2A\u7EBF\u3002",
  link: "\u8BF7\u52FF\u4F7F\u7528\u94FE\u63A5\u6216\u8D26\u53F7\uFF0C\u8BF7\u66F4\u6362\u6635\u79F0\u3002",
  blocked: "\u8BF7\u66F4\u6362\u6635\u79F0\u3002"
};

// src/world/street/map.js
var crossings = [-120, -42, 35, 109, 183, 257, 331, 405, 479, 553];
var avenue = (k) => 82 * k - 29;
var expanded = {
  avenues: Array.from({ length: 24 }, (_, i) => avenue(i - 11)),
  crossings: [...crossings, ...Array.from({ length: 9 }, (_, i) => 627 + 74 * i)],
  left: -992,
  right: 1016,
  bottom: 1280
};
var west = -6;
var east = 10;
var annex = {
  west,
  east,
  north: 17,
  south: 22,
  heights: { west, east: -1 },
  downtown: { west: 0, east },
  park: { west: 4, east: 6, north: 18, south: 21 },
  avenues: Array.from({ length: east - west + 2 }, (_, i) => avenue(west + i)),
  crossings: Array.from({ length: 6 }, (_, i) => 1293 + 74 * i),
  left: avenue(west - 1),
  right: avenue(east + 2),
  top: 1280,
  bottom: 1724
};
var mills = {
  west: -11,
  east: annex.west - 1,
  north: annex.north,
  south: annex.south,
  avenues: Array.from({ length: annex.west + 11 }, (_, i) => avenue(-11 + i)),
  crossings: annex.crossings,
  left: expanded.left,
  top: annex.top,
  bottom: annex.bottom
};
var inland = { west: mills.west, east: annex.east, north: annex.north, south: annex.south, bottom: annex.bottom };

// src/game/courses/place.js
var STREET = -19.2;
var INSET = 20;
var CEILING = 550;
var LIFT = 0.9;
function edgesOf({ expanded: expanded2, borough, crossing, edges: own }) {
  const east2 = crossing || borough ? 953 : expanded2 ? 380 : 219;
  const north3 = crossing || borough ? 1218 : expanded2 ? 553 : 260;
  const base = own ?? [["x", 24 - east2, 1], ["x", east2, -1], ["z", crossing ? -1272 : -134, 1], ["z", north3, -1]];
  const inland2 = borough && !own ? [
    ["x", mills.avenues[0] + 1, 1],
    ["x", annex.avenues.at(-1) - 1, -1],
    ["z", north3 - 1, 1],
    ["z", annex.crossings.at(-1) - 1, -1]
  ] : null;
  const inside2 = (box, x, z, inset) => box.every(([axis, limit, sign]) => ((axis === "x" ? x : z) - limit) * sign >= inset);
  return (x, z, inset = 0) => inside2(base, x, z, inset) || !!inland2 && inside2(inland2, x, z, inset);
}
function admit(made, within4, { spacing, clear }) {
  const points = [made.start, ...made.orbs];
  for (const p of points) if (!within4(p.x, p.z, INSET)) return "edge";
  for (const o of made.orbs) if (o.y > CEILING || o.y < STREET + LIFT) return "height";
  if (made.start.y > CEILING + FEET || made.start.y < STREET - 1 + FEET) return "height";
  for (let i = 0; i < made.orbs.length; i++) {
    const a = made.orbs[i];
    if (Math.hypot(a.x - made.start.x, a.y - made.start.y, a.z - made.start.z) < clear) return "start";
    for (let j = i + 1; j < made.orbs.length; j++) {
      const b = made.orbs[j];
      if (Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z) < spacing) return "near";
    }
  }
  return null;
}

// src/game/courses/layout.js
var CLEAR = RADIUS + MARGIN;

// src/game/courses/fit.js
var stages = {
  sunset: { expanded: true, borough: true, crossing: true },
  manhattan: { crossing: true, edges: [["x", -6378, 1], ["x", 15662, -1], ["z", -3364, 1], ["z", 3350, -1]] }
};
function refuse(course, city, within4 = stages[city] && edgesOf(stages[city])) {
  if (!course) return "broken";
  if (course.city !== city || !within4) return "city";
  return admit(course, within4, { spacing: SPACING, clear: CLEAR });
}

// worker/race.js
var { version: version3 } = course_exports;
var uuid3 = /^[\da-f]{8}-[\da-f]{4}-4[\da-f]{3}-[89ab][\da-f]{3}-[\da-f]{12}$/;
var day4 = 864e5;
var date5 = (ms) => new Date(ms).toISOString().slice(0, 10);
var rows = 50;
var deep = 1e3;
var physicsOf = (p) => typeof p.physics === "string" && /^\d{1,3}(\.\d{1,3}){0,3}$/.test(p.physics) ? p.physics : null;
var store = (withPhysics) => {
  const fields3 = [
    "route",
    "board",
    "player_id",
    "name",
    "time_cs",
    "splits",
    "input_type",
    "run",
    "hidden",
    "set_at",
    "changed_at",
    ...withPhysics ? ["physics"] : []
  ];
  const marks = "(" + fields3.map(() => "?").join(",") + ")";
  const best = (field) => `${field}=CASE WHEN excluded.time_cs<race_times.time_cs THEN excluded.${field} ELSE race_times.${field} END`;
  return `INSERT INTO race_times (${fields3.join(",")}) VALUES ${marks},${marks}
    ON CONFLICT(route,board,player_id) DO UPDATE SET
      name=excluded.name,run=excluded.run,changed_at=excluded.changed_at,hidden=MAX(race_times.hidden,excluded.hidden),
      ${["splits", "input_type", "set_at", ...withPhysics ? ["physics"] : []].map(best).join(",\n      ")},
      time_cs=MIN(race_times.time_cs,excluded.time_cs)`;
};
var insert = store(true);
var legacy2 = store(false);
var tokenLife = 72e5;
var slowest = 36e4;
var pause = 8;
var keep = 35;
var encoder = new TextEncoder();
var hex = (bytes) => Array.from(new Uint8Array(bytes), (n) => n.toString(16).padStart(2, "0")).join("");
function json2(status, body3, cache = "no-store") {
  return new Response(body3 === void 0 ? null : JSON.stringify(body3), { status, headers: {
    ...body3 === void 0 ? {} : { "Content-Type": "application/json" },
    "Cache-Control": cache,
    "X-Content-Type-Options": "nosniff"
  } });
}
async function digest3(id) {
  return hex(await crypto.subtle.digest("SHA-256", encoder.encode("2.5D/race/v1/" + id)));
}
var keys3 = /* @__PURE__ */ new WeakMap();
async function signer(db) {
  let key = keys3.get(db);
  if (!key) {
    const find = () => db.prepare("SELECT value FROM race_keys WHERE name=?").bind("start").first();
    let stored2 = await find();
    if (!stored2) {
      const fresh3 = hex(crypto.getRandomValues(new Uint8Array(32)));
      await db.prepare("INSERT OR IGNORE INTO race_keys (name,value) VALUES (?,?)").bind("start", fresh3).run();
      stored2 = await find();
    }
    key = await crypto.subtle.importKey("raw", encoder.encode(stored2.value), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
    keys3.set(db, key);
  }
  return async (text) => hex(await crypto.subtle.sign("HMAC", key, encoder.encode(text))).slice(0, 32);
}
async function issue(db, now, route = version3) {
  const sign = await signer(db);
  const nonce = hex(crypto.getRandomValues(new Uint8Array(8)));
  const body3 = now.toString(36) + "." + nonce;
  return body3 + "." + await sign(route + "|" + body3);
}
async function begun(db, token, route = version3) {
  if (typeof token !== "string" || token.length > 80) return;
  const [time, nonce, mark] = token.split(".");
  if (!/^[\da-z]{8,9}$/.test(time || "") || !/^[\da-f]{16}$/.test(nonce || "") || !/^[\da-f]{32}$/.test(mark || "")) return;
  const sign = await signer(db);
  const expected = await sign(route + "|" + time + "." + nonce);
  let wrong = 0;
  for (let i = 0; i < 32; i++) wrong |= expected.charCodeAt(i) ^ mark.charCodeAt(i);
  if (!wrong) return { at: parseInt(time, 36), run: nonce };
}
function plausible(splits, { rings: rings3, fastest: fastest4, fastestRun: fastestRun3 } = course_exports) {
  if (!Array.isArray(splits) || splits.length !== rings3.length) return false;
  let last = 0;
  for (let i = 0; i < splits.length; i++) {
    const t = splits[i];
    if (!Number.isSafeInteger(t) || t - last < Math.max(1, fastest4[i])) return false;
    last = t;
  }
  return last >= fastestRun3 && last <= slowest;
}
var board = (db, route, name, limit = rows) => db.prepare(`SELECT name,time_cs AS time,set_at AS at,
  (SELECT names FROM race_boards WHERE route=?1 AND board=?2) AS total
  FROM race_names WHERE route=?1 AND board=?2 ORDER BY time_cs,set_at,who LIMIT ?3`).bind(route, name, limit).all();
var ahead = (db, route, name, time) => db.prepare(`SELECT COUNT(*) AS n FROM (SELECT 1 FROM race_names
  WHERE route=? AND board=? AND time_cs<? LIMIT ?)`).bind(route, name, time, deep).first();
var stands = (db, route, name, player, key) => db.prepare(`WITH best AS (SELECT t,s FROM
  (SELECT time_cs AS t,set_at AS s FROM race_times WHERE route=?1 AND board=?2 AND player_id=?3
   UNION ALL SELECT time_cs,set_at FROM race_names WHERE route=?1 AND board=?2 AND who=?4) ORDER BY t,s LIMIT 1)
  SELECT t AS time,(SELECT COUNT(*) FROM (SELECT 1 FROM race_names WHERE route=?1 AND board=?2
    AND (time_cs,set_at,who)<(t,s,?4) LIMIT ?5)) AS n
  FROM best`).bind(route, name, player, key, deep).first();
var place = (n) => n >= deep ? null : n + 1;
var whole3 = (n) => Number.isSafeInteger(n) ? n : null;
var counts2 = (db) => db.prepare(`SELECT (SELECT value FROM race_stats WHERE key='racers') AS racers,
  (SELECT value FROM race_stats WHERE key='players') AS players`).first().then((row) => ({ racers: whole3(row?.racers), players: whole3(row?.players) }), () => ({ racers: null, players: null }));
async function recount2(db, now = Date.now(), stats = db) {
  if (!db) return null;
  if (stats && await fold(stats, now)) {
    const at = Math.floor(now / 1e3);
    if (stats === db) {
      await db.prepare(`INSERT INTO race_stats (key,value,at)
        SELECT t.key,MAX(t.value,COALESCE(r.value,0)),?1 FROM play_totals t LEFT JOIN race_stats r ON r.key=t.key
        WHERE t.key IN ('players','racers')
        ON CONFLICT(key) DO UPDATE SET value=excluded.value,at=excluded.at`).bind(at).run();
    } else {
      const { results } = await stats.prepare("SELECT key,value FROM play_totals WHERE key IN ('players','racers')").all();
      const store2 = db.prepare(`INSERT INTO race_stats (key,value,at) VALUES (?1,?2,?3)
        ON CONFLICT(key) DO UPDATE SET value=MAX(race_stats.value,excluded.value),at=excluded.at`);
      const rows2 = results.filter((r) => Number.isSafeInteger(r.value));
      if (rows2.length) await db.batch(rows2.map((r) => store2.bind(r.key, r.value, at)));
    }
  }
  return counts2(db);
}
async function read(request, db, now, cache) {
  const url = new URL(request.url);
  const named = url.searchParams.has("city") ? cities2.get(url.searchParams.get("city")) : null;
  const route = named ? named.version : url.searchParams.get("route");
  const edge = cache ? now : void 0;
  if (!named && !await courseOf(db, route, edge)) return json2(400, { error: "version", route: kin(route) });
  const mine = (url.searchParams.get("mine") || "").split(",").map(Number);
  const asked = url.searchParams.has("mine");
  if (asked && (mine.length !== 2 || !mine.every((n) => Number.isSafeInteger(n) && n >= 0 && n <= slowest))) return json2(400);
  const today = date5(now);
  const key = new Request(url.origin + url.pathname + "?route=" + route + "&day=" + today);
  let lists = await cache?.match(key).then((hit) => hit?.json()).catch(() => null);
  if (!lists?.day || !lists?.all || !lists?.totals) {
    const [daily, all, stored2] = await Promise.all([board(db, route, today), board(db, route, "all"), counts2(db)]);
    const list3 = (r) => r.results.map(({ name, time, at }) => ({ name, time, date: date5(at * 1e3) }));
    lists = { day: list3(daily), all: list3(all), totals: { day: daily.results[0]?.total ?? 0, all: all.results[0]?.total ?? 0 }, ...stored2 };
    await cache?.put(key, json2(200, lists, "public, max-age=10")).catch(() => {
    });
  }
  const standing = async (list3, name, time) => {
    if (!time) return null;
    if (list3.length < rows || time <= list3.at(-1).time) return list3.filter((r) => r.time < time).length + 1;
    return place((await ahead(db, route, name, time)).n);
  };
  const [dayRank, allRank] = asked ? await Promise.all([standing(lists.day, today, mine[0]), standing(lists.all, "all", mine[1])]) : [null, null];
  return json2(
    200,
    {
      route,
      ...named ? { city: cityOf(named), title: named.title } : {},
      day: today,
      deep,
      ...Number.isSafeInteger(lists.racers) ? { racers: lists.racers } : {},
      ...Number.isSafeInteger(lists.players) ? { players: lists.players } : {},
      boards: { day: { rows: lists.day, rank: dayRank, total: lists.totals.day }, all: { rows: lists.all, rank: allRank, total: lists.totals.all } }
    },
    asked ? "no-store" : "public, max-age=10"
  );
}
async function body2(request, limit = 1024) {
  const size = Number(request.headers.get("Content-Length"));
  if (request.headers.get("Origin") !== new URL(request.url).origin || request.headers.get("Content-Type")?.split(";")[0] !== "application/json" || !Number.isSafeInteger(size) || size < 2 || size > limit) return null;
  const text = await request.text().catch(() => "");
  if (text.length > limit) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}
var banned = (db, ...entries) => db.prepare(`SELECT entry FROM race_bans WHERE entry IN (${entries.map(() => "?").join(",")})`).bind(...entries).all();
async function owns(db, player, name) {
  try {
    const { results } = await db.prepare("SELECT name FROM race_owners WHERE player_id=?").bind(player).all();
    return results.some((r) => plain2(r.name) === plain2(name));
  } catch {
    return false;
  }
}
var forms = (name) => [plain2(name), ...["i", "l"].map((one) => plain2(name).replace(/\d/g, (d) => d === "1" ? one : "o_zeasgtbg"[d]))];
var finishedKey = (route) => "finished:" + route;
function counted2(db, course, seconds) {
  const write = course.made ? db.prepare("UPDATE community_courses SET finishers=finishers+1 WHERE id=?").bind(course.made) : db.prepare(`INSERT INTO race_stats (key,value,at) VALUES (?,1,?)
      ON CONFLICT(key) DO UPDATE SET value=value+1,at=excluded.at`).bind(finishedKey(course.version), seconds);
  return write.run().catch(() => {
  });
}
async function save(db, [day7, all], physics3, old) {
  try {
    await db.prepare(insert).bind(...day7, physics3, ...all, physics3).run();
  } catch (error) {
    if (!/physics/.test(String(error?.message))) throw error;
    await db.prepare(legacy2).bind(...day7, ...all).run();
  }
  return !old.all;
}
async function submit(p, db, now, limiter) {
  const route = p?.route, course = await courseOf(db, route);
  if (!course) return json2(400, { error: "version", route: kin(route) });
  if (p?.v !== 1 || typeof p.id !== "string" || !uuid3.test(p.id) || !["keyboard", "touch", "gamepad"].includes(p.input) || Object.keys(p).length !== 7 + ("physics" in p)) return json2(400, { error: "run" });
  const named = check2(p.name);
  if (named.error) return json2(422, { error: "name", reason: named.error });
  if (!plausible(p.splits, course)) return json2(400, { error: "run" });
  const start3 = await begun(db, p.token, route);
  if (!start3 || now < start3.at || now - start3.at > tokenLife) return json2(400, { error: "token" });
  const player = await digest3(p.id);
  if (limiter && !(await limiter.limit({ key: player })).success) return json2(429, { error: "busy" });
  const today = date5(now), time = p.splits.at(-1), seconds = Math.floor(now / 1e3);
  const [bans, mine, allowed2] = await Promise.all([
    banned(db, player, ...forms(named.name)),
    db.prepare(`SELECT board,time_cs,run,hidden,changed_at FROM race_times WHERE route=? AND player_id=? AND board IN (?,'all')`).bind(route, player, today).all(),
    !named.reserved || owns(db, player, named.name)
  ]);
  const shut2 = bans.results.some((b) => b.entry === player);
  if (!allowed2 || bans.results.some((b) => b.entry !== player)) return json2(422, { error: "name", reason: "blocked" });
  const old = Object.fromEntries(mine.results.map((r) => [r.board, r]));
  if (mine.results.some((r) => r.run === start3.run)) return json2(409, { error: "sent" });
  if (mine.results.some((r) => seconds - r.changed_at < pause)) return json2(429, { error: "busy" });
  const hidden = +(shut2 || mine.results.some((r) => r.hidden));
  const row = (name) => [route, name, player, named.name, time, JSON.stringify(p.splits), p.input, start3.run, hidden, seconds, seconds];
  const first = await save(db, [row(today), row("all")], physicsOf(p), old);
  if (first && !hidden) await counted2(db, course, seconds);
  if (!old[today]) await db.prepare(`DELETE FROM race_times WHERE rowid IN
    (SELECT rowid FROM race_times WHERE board<? LIMIT 200)`).bind(date5(now - keep * day4)).run().catch(() => {
  });
  const key = plain2(named.name);
  const [daily, ever] = await Promise.all([stands(db, route, today, player, key), stands(db, route, "all", player, key)]);
  const best = { day: daily?.time ?? Math.min(time, old[today]?.time_cs ?? Infinity), all: ever?.time ?? Math.min(time, old.all?.time_cs ?? Infinity) };
  return json2(200, { name: named.name, day: today, best, rank: { day: place(daily?.n ?? 0), all: place(ever?.n ?? 0) } });
}
async function rename(p, db, now, limiter) {
  if (p?.v !== 1 || typeof p.id !== "string" || !uuid3.test(p.id) || Object.keys(p).length !== 3) return json2(400, { error: "name" });
  const named = check2(p.name);
  if (named.error) return json2(422, { error: "name", reason: named.error });
  const player = await digest3(p.id);
  if (limiter && !(await limiter.limit({ key: player })).success) return json2(429, { error: "busy" });
  const [bans, allowed2] = await Promise.all([banned(db, ...forms(named.name)), !named.reserved || owns(db, player, named.name)]);
  if (!allowed2 || bans.results.length) return json2(422, { error: "name", reason: "blocked" });
  const seconds = Math.floor(now / 1e3);
  const { results: renamed } = await db.prepare("UPDATE race_times SET name=?,changed_at=? WHERE player_id=? AND changed_at<=? RETURNING 1").bind(named.name, seconds, player, seconds - pause).all();
  if (!renamed.length && await db.prepare("SELECT 1 FROM race_times WHERE player_id=? LIMIT 1").bind(player).first())
    return json2(429, { error: "busy" });
  await db.prepare("UPDATE community_courses SET author_name=? WHERE player_id=?").bind(named.name, player).run().catch(() => {
  });
  return json2(200, { name: named.name, rows: renamed.length });
}
async function race(request, env, now = Date.now(), cache = globalThis.caches?.default) {
  const db = env.PLAY, { pathname } = new URL(request.url);
  const get = request.method === "GET";
  if (pathname === "/race/board" ? !get : request.method !== "POST") return json2(404);
  if (!db) return json2(204);
  try {
    if (pathname === "/race/board") return await read(request, db, now, cache);
    const p = await body2(request);
    if (!p) return json2(400, { error: "run" });
    if (pathname === "/race/start" && "code" in p) {
      const made = typeof p.code === "string" && decode(p.code);
      if (!made || refuse(made, made.city)) return json2(400, { error: "course" });
      if (p.v !== 1 || Object.keys(p).length !== 2) return json2(400, { error: "run" });
      return json2(200, { token: await issue(db, now, made.code) });
    }
    if (pathname === "/race/start") {
      if (!await courseOf(db, p.route, cache ? now : void 0)) return json2(400, { error: "version", route: kin(p.route) });
      if (p.v !== 1 || Object.keys(p).length !== 2) return json2(400, { error: "run" });
      return json2(200, { token: await issue(db, now, p.route) });
    }
    if (pathname === "/race/submit") return await submit(p, db, now, env.RACE_LIMIT);
    if (pathname === "/race/name") return await rename(p, db, now, env.RACE_LIMIT);
    return json2(404);
  } catch (error) {
    trouble("race", error);
    return json2(503, { error: "busy" });
  }
}

// worker/community.js
var uuid4 = /^[\da-f]{8}-[\da-f]{4}-4[\da-f]{3}-[89ab][\da-f]{3}-[\da-f]{12}$/;
var day5 = 86400;
var pause2 = 8;
var shown = "id,name,author_name AS author,city,orbs,finishers AS finished,code,created_at AS at";
var shape = (row) => ({ id: row.id, name: row.name, author: row.author, city: row.city, orbs: row.orbs, finished: row.finished, code: row.code, at: row.at });
var fastest3 = (route, as = "best") => `(SELECT MIN(time_cs) FROM race_names WHERE route=${route} AND board='all') AS ${as}`;
var letters2 = "0123456789abcdefghijklmnopqrstuvwxyz";
var fresh2 = () => Array.from(crypto.getRandomValues(new Uint8Array(8)), (b) => letters2[b % 36]).join("");
async function list2(request, db, cache) {
  const url = new URL(request.url);
  const key = new Request(url.origin + url.pathname);
  let lists = await cache?.match(key).then((hit) => hit?.json()).catch(() => null);
  if (!lists?.mains) {
    const own = [...cities2.values()];
    const [rows2, counts3, bests] = await Promise.all([
      db.prepare(`SELECT ${shown},${fastest3("'c-'||community_courses.id")} FROM community_courses WHERE hidden=0 AND deleted=0
        ORDER BY finishers DESC,created_at DESC,id DESC LIMIT ?`).bind(SHOWN).all().catch(() => ({ results: [] })),
      db.prepare(`SELECT key,value FROM race_stats WHERE key IN (${own.map(() => "?").join(",")})`).bind(...own.map((c) => finishedKey(c.version))).all().catch(() => ({ results: [] })),
      db.prepare("SELECT " + own.map((c, i) => fastest3("?", "b" + i)).join(",")).bind(...own.map((c) => c.version)).first().catch(() => null)
    ]);
    const count2 = Object.fromEntries(counts3.results.map((r) => [r.key, r.value]));
    lists = {
      mains: [...cities2].map(([city, c], i) => ({
        city,
        route: c.version,
        title: c.title,
        finished: Number.isSafeInteger(count2[finishedKey(c.version)]) ? count2[finishedKey(c.version)] : 0,
        best: bests?.["b" + i] ?? null
      })),
      courses: rows2.results.map((r) => ({ ...shape(r), best: r.best ?? null }))
    };
    await cache?.put(key, json2(200, lists, "public, max-age=10")).catch(() => {
    });
  }
  return json2(200, lists, "public, max-age=10");
}
var allowed = (db, player, n) => !n.reserved || owns(db, player, n.name);
async function publish(p, db, now, limiter) {
  if (p?.v !== 1 || typeof p.id !== "string" || !uuid4.test(p.id) || typeof p.code !== "string" || Object.keys(p).length !== 6)
    return json2(400, { error: "course" });
  const named = check2(p.name, NAME), author = check2(p.author);
  if (named.error) return json2(422, { error: "name", reason: named.error });
  if (author.error) return json2(422, { error: "author", reason: author.error });
  const made = decode(p.code), why = refuse(made, made?.city);
  if (why) return json2(400, { error: "course", reason: why });
  const run = p.run;
  if (!run || typeof run !== "object" || !["keyboard", "touch", "gamepad"].includes(run.input) || Object.keys(run).length !== 3 + ("physics" in run) || !plausible(run.splits, floors(made))) return json2(422, { error: "run", reason: "run" });
  const start3 = await begun(db, run.token, made.code);
  if (!start3 || now < start3.at || now - start3.at > tokenLife) return json2(422, { error: "run", reason: "token" });
  const player = await digest3(p.id);
  if (limiter && !(await limiter.limit({ key: player })).success) return json2(429, { error: "busy" });
  const same = () => db.prepare(`SELECT ${shown},player_id=? AS mine FROM community_courses WHERE code=? AND deleted=0`).bind(player, made.code).first();
  const existing = (row) => json2(200, { course: shape(row), existing: true, mine: !!row.mine });
  const known = await same();
  if (known) return existing(known);
  const now_ = Math.floor(now / 1e3), today = now_ - now_ % day5;
  const [bans, mayName, mayAuthor, mine, shut2] = await Promise.all([
    banned(db, player, ...forms(named.name), ...forms(author.name)),
    allowed(db, player, named),
    allowed(db, player, author),
    db.prepare(`SELECT COALESCE(SUM(created_at>=?),0) AS today,MAX(created_at) AS last,
      COALESCE(MAX(hidden),0) AS hidden FROM community_courses WHERE player_id=?`).bind(today, player).first(),
    db.prepare("SELECT 1 AS hidden FROM race_times WHERE player_id=? AND hidden=1 LIMIT 1").bind(player).first()
  ]);
  const turned = (n) => bans.results.some((b) => forms(n.name).includes(b.entry));
  if (!mayName || turned(named)) return json2(422, { error: "name", reason: "blocked" });
  if (!mayAuthor || turned(author)) return json2(422, { error: "author", reason: "blocked" });
  if (mine.today >= DAILY) return json2(429, { error: "limit", reason: "day" });
  if (mine.last && now_ - mine.last < pause2) return json2(429, { error: "busy" });
  const hidden = +(bans.results.some((b) => b.entry === player) || !!shut2 || mine.hidden > 0);
  const time = run.splits.at(-1), physics3 = physicsOf(run);
  for (let tries = 0; tries < 2; tries++) {
    const id = fresh2();
    const row = (board2) => ["c-" + id, board2, player, author.name, time, JSON.stringify(run.splits), run.input, start3.run, hidden, now_, now_];
    const course = db.prepare(`INSERT INTO community_courses (id,code,city,name,player_id,author_name,orbs,finishers,hidden,created_at)
      VALUES (?,?,?,?,?,?,?,?,?,?)`).bind(id, made.code, made.city, named.name, player, author.name, made.orbs.length, 1 - hidden, hidden, now_);
    try {
      try {
        await db.batch([course, db.prepare(insert).bind(...row(date5(now)), physics3, ...row("all"), physics3)]);
      } catch (error) {
        if (!/physics/.test(String(error?.message))) throw error;
        await db.batch([course, db.prepare(legacy2).bind(...row(date5(now)), ...row("all"))]);
      }
      return json2(200, { course: {
        id,
        name: named.name,
        author: author.name,
        city: made.city,
        orbs: made.orbs.length,
        finished: 1,
        code: made.code,
        at: now_
      }, time });
    } catch (error) {
      const other = await same().catch(() => null);
      if (other) return existing(other);
      if (!/constraint/i.test(String(error?.message))) throw error;
    }
  }
  return json2(503, { error: "busy" });
}
async function community(request, env, now = Date.now(), cache = globalThis.caches?.default) {
  const db = env.PLAY, { pathname } = new URL(request.url);
  const get = request.method === "GET";
  if (pathname === "/courses/list" ? !get : pathname !== "/courses/publish" || request.method !== "POST") return json2(404);
  if (!db) return json2(204);
  try {
    if (get) return await list2(request, db, cache);
    const p = await body2(request, 2048);
    if (!p) return json2(400, { error: "course" });
    return await publish(p, db, now, env.RACE_LIMIT);
  } catch (error) {
    trouble("courses", error);
    return json2(503, { error: "busy" });
  }
}

// worker/buffer.js
var playInsert = ["session_id", "player_id", "day", "started_at", "input_type"];
var playUpdate = [
  "updated_at",
  "revision",
  "live",
  "active_ms",
  "frames",
  "swings",
  "dives",
  "jumps",
  "climbs",
  "resets",
  "challenges",
  "finishes",
  "shares",
  "metres",
  "peak_cms",
  "swing_ms",
  "run_ms",
  "air_ms",
  "climb_ms",
  "swim_ms",
  "person",
  "outfit",
  "rope"
];
var attemptInsert = [
  "attempt_id",
  "session_id",
  "player_id",
  "day",
  "course",
  "physics",
  "input_type",
  "assist",
  "tier",
  "number",
  "veteran"
];
var attemptUpdate = [
  "received_at",
  "end_reason",
  "rings",
  "splits",
  "time_cs",
  "elapsed_cs",
  "since_ring_cs",
  "breaks",
  "missed",
  "revision",
  "person",
  "outfit",
  "rope"
];
var countFields = ["day", "device", "gpu", "kind", "detail", "n"];
var keyOf = {
  play: (r) => r.session_id,
  attempt: (r) => r.attempt_id,
  count: (r) => JSON.stringify([r.day, r.device, r.gpu, r.kind, r.detail])
};
var tables = Object.keys(keyOf);

// worker/tally.js
var shards = 4;
function many(table, columns2, conflict, set, where) {
  const values = columns2.map((c, i) => `json_extract(value,'$[${i}]')`).join(",");
  return `INSERT INTO ${table} (${columns2.join(",")}) SELECT ${values} FROM json_each(?1) WHERE true
    ON CONFLICT(${conflict}) DO UPDATE SET ${set}${where ? " WHERE " + where : ""}`;
}
var playStatement = (skip) => {
  const update = playUpdate.filter((k) => k !== skip);
  return many(
    "play_sessions",
    [...playInsert, ...update],
    "session_id",
    update.map((k) => k + "=excluded." + k).join(","),
    `excluded.player_id=play_sessions.player_id AND excluded.revision>play_sessions.revision
    AND excluded.active_ms>=play_sessions.active_ms`
  );
};
var statements = {
  play: { columns: [...playInsert, ...playUpdate], sql: playStatement() },
  // A database made before shares were counted (activity.js).
  legacy: { columns: [...playInsert, ...playUpdate.filter((k) => k !== "shares")], sql: playStatement("shares") },
  attempt: { columns: [...attemptInsert, ...attemptUpdate], sql: many(
    "race_attempts",
    [...attemptInsert, ...attemptUpdate],
    "attempt_id",
    attemptUpdate.map((k) => k + "=excluded." + k).join(","),
    `excluded.player_id=race_attempts.player_id AND excluded.session_id=race_attempts.session_id
    AND race_attempts.end_reason IN ('idle','hidden') AND excluded.revision>race_attempts.revision
    AND excluded.rings>=race_attempts.rings AND excluded.elapsed_cs>=race_attempts.elapsed_cs`
  ) },
  count: { columns: countFields, sql: many("load_counts", countFields, "day,device,gpu,kind,detail", "n=n+excluded.n") }
};
function shardOf(records, count2 = shards) {
  const first = records[0];
  if (first?.table === "count") {
    if (records.some((r) => r.row.kind === "error")) return 0;
    let hash = 2166136261;
    for (const c of `${first.row.device}/${first.row.gpu}`) hash = Math.imul(hash ^ c.charCodeAt(0), 16777619);
    return (hash >>> 0) % count2;
  }
  return Number.parseInt(String(first?.row?.session_id).slice(0, 8), 16) % count2 || 0;
}
function sender(env, ctx) {
  if (!env?.TALLY || env.BUFFER === "off") return null;
  const count2 = Number.isSafeInteger(Number(env.TALLY_SHARDS)) && Number(env.TALLY_SHARDS) > 0 ? Number(env.TALLY_SHARDS) : shards;
  return (records) => {
    const shard = shardOf(records, count2);
    const stub = env.TALLY.get(env.TALLY.idFromName("tally-" + shard));
    const sent = Promise.resolve().then(() => stub.fetch("https://tally/add", { method: "POST", body: JSON.stringify(records) })).then((r) => {
      if (!r.ok) trouble("tally", "object answered " + r.status);
    }, (error) => trouble("tally", error));
    ctx?.waitUntil?.(sent);
    return sent;
  };
}

// src/crowd/wire.js
var OFF = 4e3;
var AGES = 60;
var LONG = 255 / AGES;

// src/crowd/room.js
var CAP = 200;
var cities3 = {
  manhattan: { x: [-12e3, 12e3], y: [-60, 1400], z: [-12e3, 12e3] },
  sunset: { x: [-6e3, 6e3], y: [-60, 1400], z: [-6e3, 6e3] }
};

// src/crowd/rooms.js
var ROOMS = 8;
function requested(params, cities4) {
  const city = params.get("city"), room2 = params.get("room");
  if (room2 === null) return { city, room: null };
  if (!cities4.includes(city) || !/^\d$/.test(room2) || Number(room2) >= ROOMS) return null;
  return { city, room: Number(room2) };
}
async function tally(cities4, count2) {
  const counts3 = await Promise.all(cities4.map(async (city) => {
    const list3 = [];
    for (let i = 0; i < ROOMS; i++) {
      const n = await count2(city, i);
      if (!(n > 0)) break;
      list3.push(n);
    }
    return list3;
  }));
  return Object.fromEntries(cities4.map((city, i) => [city, counts3[i]]));
}

// worker/crowd.js
var off = (env) => !env.CROWD_ROOM || env.CROWD === "off";
var room = (env, city, i) => env.CROWD_ROOM.get(env.CROWD_ROOM.idFromName(city + "-" + i));
async function crowd(request, env, url) {
  if (url.pathname === "/crowd/rooms") return rooms(request, env, url);
  if (request.headers.get("Upgrade") !== "websocket") {
    return new Response(off(env) ? "off" : "on", { headers: { "Content-Type": "text/plain", "Cache-Control": "no-store" } });
  }
  if (request.headers.get("Origin") !== url.origin) return new Response(null, { status: 403 });
  if (off(env)) return shut(OFF, "off");
  const pick = requested(url.searchParams, Object.keys(cities3));
  if (!pick) return shut(1008, "room");
  const city = Object.hasOwn(cities3, pick.city) ? pick.city : "manhattan";
  if (pick.room !== null) {
    const response = await room(env, city, pick.room).fetch(new Request("https://room/" + city + "/" + pick.room + "?asked", { headers: { Upgrade: "websocket" } }));
    if (response.status === 503) return shut(1013, "full");
    if (response.status !== 409) return response;
  }
  for (let i = 0; i < ROOMS; i++) {
    const response = await room(env, city, i).fetch(new Request("https://room/" + city + "/" + i, { headers: { Upgrade: "websocket" } }));
    if (response.status !== 503) return response;
  }
  return shut(1013, "full");
}
var FRESH = 1e4;
var kept = null;
var counting = null;
var answer = (body3) => new Response(JSON.stringify(body3), { headers: {
  "Content-Type": "application/json",
  "Cache-Control": "no-store",
  "X-Content-Type-Options": "nosniff"
} });
var usable2 = (body3, now) => Number.isSafeInteger(body3?.at) && body3.at <= now && now - body3.at < FRESH;
async function rooms(request, env, url, now = Date.now(), cache = globalThis.caches?.default) {
  if (request.method !== "GET") return new Response(null, { status: 405 });
  if (off(env)) return new Response("off", { headers: { "Content-Type": "text/plain", "Cache-Control": "no-store" } });
  if (usable2(kept, now)) return answer(kept);
  counting ??= (async () => {
    const key = new Request(url.origin + "/crowd/rooms");
    let body3 = await cache?.match(key).then((hit) => hit?.json()).catch(() => null);
    if (usable2(body3, now)) return { body: body3, whole: true };
    let cap = CAP, whole4 = true;
    const counts3 = await tally(Object.keys(cities3), async (city, i) => {
      try {
        const response = await room(env, city, i).fetch(new Request("https://room/count"));
        if (!response.ok) return 0;
        const answer2 = await response.json();
        if (Number.isSafeInteger(answer2.cap) && answer2.cap > 0) cap = answer2.cap;
        return answer2.n;
      } catch {
        whole4 = false;
        return 0;
      }
    });
    body3 = { cap, at: now, cities: counts3 };
    if (whole4) await cache?.put(key, new Response(JSON.stringify(body3), { headers: {
      "Content-Type": "application/json",
      "Cache-Control": "public, max-age=" + FRESH / 1e3
    } })).catch(() => {
    });
    return { body: body3, whole: whole4 };
  })();
  let counted3;
  try {
    counted3 = await counting;
  } catch {
    return new Response(null, { status: 503, headers: { "Cache-Control": "no-store" } });
  } finally {
    counting = null;
  }
  if (counted3.whole) kept = counted3.body;
  return answer(counted3.body);
}
function shut(code, reason) {
  const [client, server] = Object.values(new WebSocketPair());
  server.accept();
  server.close(code, reason);
  return new Response(null, { status: 101, webSocket: client });
}

// worker/files.js
var kept2 = "public,max-age=31536000,immutable";
var day6 = "public,max-age=86400";
var fixed = {
  "/favicon.ico": ["/favicon.ico", "image/x-icon", day6],
  "/apple-touch-icon.png": ["/apple-touch-icon.png", "image/png", day6],
  "/apple-touch-icon-precomposed.png": ["/apple-touch-icon.png", "image/png", day6],
  "/icon-192.png": ["/icon-192.png", "image/png", day6],
  "/icon-512.png": ["/icon-512.png", "image/png", day6],
  "/manifest.webmanifest": ["/manifest.webmanifest", "application/manifest+json", day6],
  "/share.jpg": ["/share.jpg", "image/jpeg", "public,max-age=2592000"]
};
var assetTypes = {
  js: "text/javascript",
  css: "text/css",
  woff2: "font/woff2",
  woff: "font/woff",
  mp3: "audio/mpeg",
  webp: "image/webp",
  gif: "image/gif",
  glb: "model/gltf-binary"
};
var islandFiles = /* @__PURE__ */ new Set(["/island/index.json", "/island/plan.json"]);
var guarded = {
  "X-Content-Type-Options": "nosniff",
  "Referrer-Policy": "strict-origin-when-cross-origin",
  "Content-Security-Policy": "frame-ancestors 'none'",
  "X-Frame-Options": "DENY"
};
function fileOf(path) {
  const kind = /^\/assets\/[\w-]+\.(\w+)$/.exec(path)?.[1];
  if (Object.hasOwn(assetTypes, kind ?? "")) return { source: path, type: assetTypes[kind], cache: kept2 };
  if (/^\/island\/[\w-]+\.bin$/.test(path)) return { source: path, type: "application/octet-stream", cache: kept2 };
  if (islandFiles.has(path)) return { source: path, type: "application/json", cache: "no-cache" };
  if (Object.hasOwn(fixed, path)) {
    const [source, type, cache] = fixed[path];
    return { source, type, cache };
  }
  return null;
}

// worker/index.js
async function scene(request, env, url) {
  if (request.method !== "POST" || request.headers.get("origin") !== url.origin || Number(request.headers.get("content-length")) !== 65) return new Response(null, { status: 404 });
  const peer = await request.arrayBuffer();
  const server = await identity();
  let key;
  try {
    key = await agree(server.privateKey, peer, "encrypt");
  } catch {
    return new Response(null, { status: 400 });
  }
  const block = await env.ASSETS.fetch(new URL(url.pathname, url.origin));
  if (!block.ok) return new Response(null, { status: 404 });
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const body3 = await crypto.subtle.encrypt(context(url.pathname, iv), key, await block.arrayBuffer());
  const response = new Uint8Array(77 + body3.byteLength);
  response.set(new Uint8Array(server.bytes));
  response.set(iv, 65);
  response.set(new Uint8Array(body3), 77);
  return new Response(response, { headers: {
    "Content-Type": "application/octet-stream",
    "Cache-Control": "private, no-store",
    "Cross-Origin-Resource-Policy": "same-origin"
  } });
}
var embedders = "'self' https://x.com https://twitter.com https://*.x.com https://*.twitter.com";
async function serve(request, env, url, path) {
  const entry = path === "/" || path === "/index.html";
  if (/^\/scene\/[0-9a-f]{16}-\d+$/.test(path)) return scene(request, env, url);
  const file = fileOf(path);
  if (!(entry || file) || !["GET", "HEAD"].includes(request.method)) return new Response(null, { status: 404 });
  const source = await env.ASSETS.fetch(file && file.source !== path ? new Request(new URL(file.source, url), request) : request);
  if (source.status === 404) return new Response(null, { status: 404 });
  const response = new Response(source.body, source);
  if (source.ok) {
    response.headers.set("Cache-Control", file ? file.cache : "no-cache");
    if (file) response.headers.set("Content-Type", file.type);
  }
  return response;
}
function moved(request, home) {
  if (!home || !["GET", "HEAD"].includes(request.method)) return null;
  const url = new URL(request.url), target = new URL(home);
  if (url.host === target.host) return null;
  return new Response(null, { status: 301, headers: {
    "Location": target.origin + url.pathname + url.search,
    // Browsers keep a permanent redirect without one; a day leaves room to undo it.
    "Cache-Control": "public,max-age=86400"
  } });
}
var statsOf = (env) => env.STATS ?? env.PLAY;
async function telemetry(request, env, ctx, path) {
  const stats = statsOf(env), send = sender(env, ctx);
  if (path === "/play") return activity(request, stats, Date.now(), { send });
  if (path === "/play/attempt") return attempts(request, stats, Date.now(), { send, play: env.PLAY, remember: true });
  if (path === "/vitals") return vitals(request, stats, Date.now(), { send });
  return everyone(await live(request, stats, void 0, void 0, { store: env.STATS ? "live_stats" : "race_stats" }), request, env);
}
async function everyone(response, request, env, list3 = rooms) {
  if (response.status !== 200) return response;
  const body3 = await response.json();
  const answer2 = (extra) => new Response(JSON.stringify({ ...body3, ...extra }), { status: 200, headers: response.headers });
  try {
    const url = new URL("/crowd/rooms", request.url);
    const listed = await list3(new Request(url), env, url);
    if (listed.status !== 200 || !listed.headers.get("Content-Type")?.includes("json")) return answer2();
    const { cities: cities4 } = await listed.json();
    const inRooms = Object.values(cities4 ?? {}).flat().reduce((n, k) => n + (Number.isSafeInteger(k) && k > 0 ? k : 0), 0);
    return answer2(inRooms > body3.live ? { live: inRooms } : {});
  } catch {
    return answer2();
  }
}
var telemetryPaths = /* @__PURE__ */ new Set(["/play", "/play/live", "/play/attempt", "/vitals"]);
async function tend(env, now = Date.now()) {
  const stats = statsOf(env);
  const counts3 = await recount2(env.PLAY, now, stats);
  if (counts3) await archive(stats, env.ARCHIVE, now);
  if (stats) await sweep(stats, now).catch((error) => trouble("sweep", error));
  return counts3;
}
function country(request, url) {
  const code = String((request.cf ? request.cf.country : url.searchParams.get("country")) ?? "").toUpperCase();
  return /^[A-Z0-9]{2}$/.test(code) ? code : null;
}
var worker_default = {
  async fetch(request, env, ctx) {
    const url = new URL(request.url), path = url.pathname;
    if (telemetryPaths.has(path)) return telemetry(request, env, ctx, path);
    if (path.startsWith("/race/")) return race(request, env);
    if (path.startsWith("/courses/")) return community(request, env);
    if (path === "/crowd" || path === "/crowd/rooms") return crowd(request, env, url);
    const move = moved(request, env.HOME);
    if (move) return move;
    const response = await serve(request, env, url, path);
    response.headers.set("X-Content-Type-Options", "nosniff");
    response.headers.set("Referrer-Policy", "strict-origin-when-cross-origin");
    if (path === "/" || path === "/index.html") {
      response.headers.set("Content-Security-Policy", "frame-ancestors " + embedders);
      const place2 = country(request, url);
      if (place2) response.headers.append("Server-Timing", "country;desc=" + place2);
    } else {
      for (const [name, value] of Object.entries(guarded)) response.headers.set(name, value);
    }
    return response;
  },
  // On the schedule in the Worker config (triggers.crons): tend, above.
  async scheduled(controller, env, ctx) {
    ctx.waitUntil(tend(env));
  }
};

// scripts/serve.mjs
var types = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript",
  ".css": "text/css",
  ".woff2": "font/woff2",
  ".woff": "font/woff",
  ".mp3": "audio/mpeg",
  ".ico": "image/x-icon",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".webp": "image/webp",
  ".webmanifest": "application/manifest+json"
};
async function serve2(build, port, host = "127.0.0.1", bindings = {}, route = null) {
  const home = new URL("../out/" + build + "/", import.meta.url);
  await access(new URL("index.html", home));
  const ASSETS = {
    async fetch(input) {
      const { pathname } = new URL(input.url || input);
      const name = pathname === "/" ? "index.html" : "." + pathname + (/^\/[\w-]+$/.test(pathname) ? ".html" : "");
      const file = new URL(name, home);
      if (!file.href.startsWith(home.href)) return new Response(null, { status: 404 });
      try {
        const data = await readFile(file);
        const type = types[extname(file.pathname)] || "application/octet-stream";
        return new Response(data, { headers: { "Content-Type": type } });
      } catch {
        return new Response(null, { status: 404 });
      }
    }
  };
  const server = createServer(async (req, res) => {
    try {
      const host2 = req.headers.host;
      const protocol = /^(localhost|127\.0\.0\.1)(:|$)/.test(host2) ? "http" : "https";
      const headers = {};
      for (const key of ["origin", "content-length", "content-type"]) if (req.headers[key]) headers[key] = req.headers[key];
      const init = { method: req.method, headers };
      if (req.method === "POST" && Number(headers["content-length"]) <= 4096) {
        const chunks = [];
        for await (const part of req) chunks.push(part);
        init.body = Buffer.concat(chunks);
      }
      const request = new Request(protocol + "://" + host2 + req.url, init);
      const result = await route?.(request) ?? await worker_default.fetch(request, { ASSETS, ...bindings });
      res.writeHead(result.status, Object.fromEntries(result.headers));
      res.end(req.method === "HEAD" ? void 0 : Buffer.from(await result.arrayBuffer()));
    } catch {
      if (!res.headersSent) res.writeHead(400);
      res.end();
    }
  });
  server.listen(port, host);
  await once(server, "listening");
  return server;
}
if (import.meta.main) {
  const { values: { build, port, board: board2 } } = parseArgs({ options: {
    build: { type: "string", default: "build" },
    port: { type: "string" },
    board: { type: "boolean" }
  } });
  const host = process.env.HOST || "127.0.0.1";
  const bindings = board2 ? { PLAY: (await Promise.resolve().then(() => (init_d1(), d1_exports))).database().db } : {};
  const server = await serve2(build, Number(port || process.env.PORT || 4173), host, bindings);
  if (board2) {
    const recount3 = () => worker_default.scheduled({}, bindings, { waitUntil: (work) => work.catch(() => {
    }) });
    recount3();
    setInterval(recount3, 6e5).unref();
  }
  console.log("Serving out/" + build + " on http://" + host + ":" + server.address().port + "/");
}
export {
  serve2 as serve
};
