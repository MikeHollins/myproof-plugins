# Ready-made code

Complete files that MyProof tests. They contact only MyProof and the project's
own address, need no package and run no command.

- [The server file](#the-server-file): every project
- [Express](#express): routes, button and protection for Express or another Node server
- [React](#react): the button, with the Express routes
- [Next.js](#nextjs): route files, button and protection
- [TypeScript projects](#typescript-projects)
- [What the code does](#what-the-code-does)

Copy them word for word. Change only the part of the server file under "Fit these
to your app":

- `userId`: return the id of the signed-in user, or a pass follows the browser
  and not the person. With Express, `request.node` is the original request.
- `AFTER_PASS`: the page with the protected action.
- `PASS_LASTS_MS`: how long one pass keeps the action open.

The return route below is `/myproof/complete`. Use the path of the project's own
`MYPROOF_RETURN_URL` instead if it is different.

## The server file

Save this as `myproof.mjs` next to your server, or as `lib/myproof.mjs` in a
Next.js project. The top section is yours to change.
Keep server files out of the folder your host serves to the public. After you
deploy, check that opening their names on your site, such as `/server.js`, gives
a 404.

```js
// MyProof check for this app. Server only: it uses your API key.
// Needs Node 20 or newer and no packages. Settings come from the environment:
//   MYPROOF_API_KEY, MYPROOF_API_BASE_URL, MYPROOF_POLICY_ID, MYPROOF_RETURN_URL,
//   MYPROOF_HOSTED_LAUNCH_ORIGIN and, in development only, MYPROOF_ALLOW_TEST_RESULTS.
// MYPROOF_POLICY_ID alone decides the rule, such as the age. Words on a page can be out
// of date. To see it, run: grep '^MYPROOF_POLICY_ID=' .env.local
// Never open or print that whole file, because it holds the API key.
import { createHmac, randomBytes, timingSafeEqual } from "node:crypto";

// ---- Fit these to your app ----

/**
 * Your signed-in user's id, so one person's check cannot be used by another.
 * Return "" if your app has no sign-in. With Express, request.node is the
 * original request, for example: return request.node.user?.id ?? "";
 */
async function userId(request) {
  return "";
}
/** Where people go after they pass. */
const AFTER_PASS = "/";
/** How long a pass lasts in this browser. */
const PASS_LASTS_MS = 60 * 60 * 1000;

// ---- MyProof ----

const MESSAGES = {
  waiting: "Finish the check on your iPhone. This page updates by itself.",
  confirming: "Your check is done. We are confirming the result.",
  passed: "You are verified.",
  not_met: "The check finished, but the requirements were not met.",
  failed: "The check could not be completed. You can try again.",
  expired: "We could not confirm the check in time. You can start a new one.",
  none: "You are done here. Go back to the browser or device where you started. That page updates by itself.",
  unavailable: "We cannot read the result right now. We will keep trying.",
};

function setting(name) {
  const value = process.env[name];
  if (!value) throw new Error("Missing setting " + name);
  return value;
}

async function myproof(path, init = {}) {
  const send = () => fetch(setting("MYPROOF_API_BASE_URL") + path, {
    ...init,
    redirect: "error",
    signal: AbortSignal.timeout(10_000),
    headers: { Authorization: "ApiKey " + setting("MYPROOF_API_KEY"), Accept: "application/json", ...init.headers },
  });
  // One retry. A create repeats the same Idempotency-Key, so it cannot start two checks.
  let response = await send().catch(() => null);
  if (!response || response.status >= 500) response = await send();
  const body = await response.json().catch(() => ({}));
  if (!response.ok) {
    const code = typeof body.error === "string" ? body.error : body.error?.code ?? body.code ?? "UNKNOWN";
    throw new Error("MyProof answered " + response.status + " " + code
      + " (request " + (response.headers.get("x-request-id") ?? "unknown") + ")");
  }
  return { body, headers: response.headers };
}

function same(left, right) {
  const a = Buffer.from(String(left));
  const b = Buffer.from(String(right));
  return a.length === b.length && timingSafeEqual(a, b);
}

// The browser holds the pending check and the pass in signed, HttpOnly cookies,
// so this works on one server or many. Nobody can change them without your key,
// and a pass stops counting when you change MYPROOF_POLICY_ID.
function sign(kind, payload) {
  return createHmac("sha256", setting("MYPROOF_API_KEY")).update("myproof-" + kind + ":" + setting("MYPROOF_POLICY_ID") + ":" + payload).digest("base64url");
}
function cookie(request, kind, value, lifetimeMs) {
  const payload = value === null ? "" : Buffer.from(JSON.stringify(value)).toString("base64url");
  const local = ["localhost", "127.0.0.1", "[::1]"].includes(new URL(request.url).hostname);
  return "myproof_" + kind + "=" + (payload ? payload + "." + sign(kind, payload) : "")
    + "; Path=/; HttpOnly; SameSite=Lax; Max-Age=" + (payload ? Math.floor(lifetimeMs / 1000) : 0) + (local ? "" : "; Secure");
}
async function readCookie(request, kind) {
  const found = (request.headers.get("cookie") ?? "").split(";").map((part) => part.trim())
    .find((part) => part.startsWith("myproof_" + kind + "="));
  const [payload, signature] = (found ?? "").slice(kind.length + 9).split(".");
  if (!payload || !signature || !same(signature, sign(kind, payload))) return null;
  const value = JSON.parse(Buffer.from(payload, "base64url").toString("utf8"));
  return value.until > Date.now() && value.user === await userId(request) ? value : null;
}

/** Turns a MyProof result into one state. Only "passed" may unlock anything. */
export function judge(result, check, now = Date.now()) {
  if (result.id !== check.id) return "failed";
  if (result.verificationStatus === "PENDING") return "waiting";
  if (result.verificationStatus === "EXPIRED") return "expired";
  if (result.verificationStatus !== "VERIFIED") {
    return result.failureCode === "REQUIREMENTS_NOT_MET" ? "not_met" : "failed";
  }
  const { policy, validity, assurance } = result;
  if (policy.id !== check.policy.id || policy.version !== check.policy.version || policy.digest !== check.policy.digest) return "failed";
  if (validity.status !== "CURRENT" || validity.notAfter !== result.expiresAt
    || Date.parse(validity.notBefore) > now || !(Date.parse(validity.notAfter) > now)) return "expired";
  // A sandbox test result checked nobody. It passes only where you allow it.
  if (result.simulated === true) return process.env.MYPROOF_ALLOW_TEST_RESULTS === "true" ? "passed" : "failed";
  if ([assurance.record, assurance.predicate, assurance.return, assurance.stark].includes("FAILED")
    || ["EXPIRED", "REVOKED", "SUSPENDED"].includes(assurance.currentValidity)) return "failed";
  const confirmed = result.completedAt !== null && assurance.predicate === "VERIFIED"
    && assurance.currentValidity === "CURRENT" && ["VERIFIED", "UNSUPPORTED"].includes(assurance.record);
  // Right after a pass the last checks can still be running. That is not an error.
  return confirmed ? "passed" : "confirming";
}

/** POST /myproof/start: starts one check and sends the browser to it. */
export async function startCheck(request) {
  const site = request.headers.get("sec-fetch-site");
  const origin = request.headers.get("origin");
  if (site ? site !== "same-origin" : origin && origin.replace(/^https?:\/\//, "") !== request.headers.get("host")) {
    return page("This check has to start from our own page.", 403);
  }
  // Someone who has already passed keeps that pass until it runs out, and needs no new check.
  // To ask again sooner, shorten PASS_LASTS_MS.
  if (await hasPassed(request)) return new Response(null, { status: 303, headers: { Location: AFTER_PASS, "Cache-Control": "no-store" } });
  try {
    const returnState = randomBytes(32).toString("base64url");
    const { body: launch } = await myproof("/verification-requests", {
      method: "POST",
      headers: { "Content-Type": "application/json", "Idempotency-Key": randomBytes(24).toString("base64url") },
      body: JSON.stringify({ policyId: setting("MYPROOF_POLICY_ID"), redirectUrl: setting("MYPROOF_RETURN_URL"), returnState }),
    });
    if (new URL(launch.launchUrl).origin !== setting("MYPROOF_HOSTED_LAUNCH_ORIGIN")) throw new Error("Unexpected launch address");
    // In development this id is what finish_test_check needs. Never log launchUrl: it works for anyone who has it.
    if (process.env.MYPROOF_ALLOW_TEST_RESULTS === "true") console.log("MyProof request " + launch.id);
    // Keep the exact policy this check started with, so a later change to it cannot pass.
    const { body: started } = await myproof("/verification-requests/" + launch.id);
    if (started.policy.id !== setting("MYPROOF_POLICY_ID")) throw new Error("Unexpected policy");
    const { id, version, digest } = started.policy;
    const check = { id: launch.id, returnState, policy: { id, version, digest } };
    // Someone who presses the button twice may finish either check, so keep the last three.
    const earlier = (await readCookie(request, "check"))?.checks ?? [];
    const pending = {
      user: await userId(request), checks: [check, ...earlier].slice(0, 3), until: Date.parse(launch.expiresAt) + 60_000,
    };
    const headers = new Headers({ Location: launch.launchUrl, "Cache-Control": "no-store", "Referrer-Policy": "no-referrer" });
    headers.append("Set-Cookie", cookie(request, "check", pending, pending.until - Date.now()));
    return new Response(null, { status: 303, headers });
  } catch (error) {
    console.error("Could not start a MyProof check:", error.message);
    return page("We could not start the check. Please close this tab and try again.", 502);
  }
}

/** GET /myproof/status: tells this browser how its own check is going. */
export async function checkStatus(request) {
  const headers = new Headers({ "Cache-Control": "no-store" });
  // "again" tells the page to keep asking.
  const reply = (state, again = false) => Response.json({ state, message: MESSAGES[state], again, next: state === "passed" ? AFTER_PASS : null }, { headers });
  if (await hasPassed(request)) return reply("passed");
  const pending = await readCookie(request, "check");
  if (!pending?.checks) return reply("none");
  try {
    // The newest check comes first. It decides what the page says, unless an earlier one got further.
    const states = await Promise.all(pending.checks.map(async (check) => judge((await myproof("/verification-requests/" + check.id)).body, check)));
    const state = ["passed", "confirming"].find((name) => states.includes(name)) ?? states[0];
    if (state === "passed") {
      // If a pass must count only once, store the id of the check that passed,
      // pending.checks[states.indexOf("passed")].id, in your database here under
      // a unique index and refuse an id that is already there.
      headers.append("Set-Cookie", cookie(request, "pass", { user: pending.user, until: Date.now() + PASS_LASTS_MS }, PASS_LASTS_MS));
      headers.append("Set-Cookie", cookie(request, "check", null));
    }
    // When the newest check failed, an earlier one may still pass.
    return reply(state, state !== "passed" && states.some((name) => ["waiting", "confirming"].includes(name)));
  } catch (error) {
    console.error("Could not read a MyProof result:", error.message);
    return reply("unavailable", true);
  }
}

/** GET on your return URL. Coming back proves nothing: the page asks this server for the result. */
export async function returnPage(request) {
  const pending = await readCookie(request, "check");
  const state = new URL(request.url).searchParams.get("myproof_state");
  if (pending?.checks && (!state || !pending.checks.some((check) => same(state, check.returnState)))) return page("This link does not match your check. Please start again.", 400);
  return page("Checking your result. This page updates by itself.", 200, true);
}

/** Use this on every page or action that needs a pass. */
export async function hasPassed(request) {
  return await readCookie(request, "pass") !== null;
}

function page(message, status, watch = false) {
  const nonce = randomBytes(16).toString("base64");
  const script = watch ? "<script nonce=\"" + nonce + "\">" + WATCH + "</script>" : "";
  return new Response("<!doctype html><html lang=\"en\"><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
    + "<title>Verification</title><main style=\"font:18px/1.6 system-ui;max-width:32rem;margin:15vh auto;padding:1.5rem\">"
    + "<p id=\"message\" role=\"status\">" + message + "</p><p><a href=\"" + AFTER_PASS + "\">Back to the site</a></p></main>" + script + "</html>",
  { status, headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; connect-src 'self'; script-src 'nonce-" + nonce + "'; frame-ancestors 'none'" } });
}
const WATCH = "(async function look() {"
  + "const r = await fetch('/myproof/status', { cache: 'no-store' }).then((r) => r.json()).catch(() => null);"
  + "if (r) document.getElementById('message').textContent = r.message;"
  + "if (r && r.state === 'passed') { location.replace(r.next); return; }"
  + "if (!r || r.again) setTimeout(look, 5000);"
  + "})();";

// Throws when the address, Host header or method is not valid.
function readNodeRequest(req) {
  const host = req.headers.host ?? "localhost";
  const scheme = /^(localhost|127\.0\.0\.1|\[::1\])(:|$)/.test(host) ? "http://" : "https://";
  const headers = new Headers();
  for (const [name, value] of Object.entries(req.headers)) {
    if (!name.startsWith(":")) headers.set(name, Array.isArray(value) ? value.join(", ") : value);
  }
  return Object.assign(new Request(new URL(req.originalUrl ?? req.url, scheme + host), { method: req.method, headers }), { node: req });
}

/** Turns an Express or plain Node request into the kind the functions above take. */
export function nodeRequest(req) {
  try { return readNodeRequest(req); } catch {
    // Anyone can send a request nobody can read. It carries no pass, and must not stop your server.
    return new Request("http://unreadable.invalid/");
  }
}

/** Adapts a handler above to Express or a plain Node server. */
export function nodeRoute(handler) {
  return async (req, res) => {
    let request;
    try { request = readNodeRequest(req); } catch {
      res.statusCode = 400;
      res.end();
      return;
    }
    const response = await handler(request).catch((error) => {
      console.error("MyProof route failed:", error.message);
      return page("Something went wrong. Please try again in a minute.", 500);
    });
    res.statusCode = response.status;
    response.headers.forEach((value, name) => { if (name !== "set-cookie") res.setHeader(name, value); });
    const cookies = response.headers.getSetCookie();
    if (cookies.length) res.setHeader("Set-Cookie", cookies);
    res.end(await response.text());
  };
}
```

## Express

Add the routes to your server:

```js
import { checkStatus, hasPassed, nodeRequest, nodeRoute, returnPage, startCheck } from "./myproof.mjs";
// In a CommonJS file, use this line instead (Node 20.19, 22.12 or newer):
// const { checkStatus, hasPassed, nodeRequest, nodeRoute, returnPage, startCheck } = require("./myproof.mjs");

// Express shown. On another Node server, call nodeRoute(...)(req, res) for the same paths.
app.post("/myproof/start", nodeRoute(startCheck));
app.get("/myproof/status", nodeRoute(checkStatus));
// Leave this one out if your site already has a page at /myproof/complete.
app.get("/myproof/complete", nodeRoute(returnPage));
```

Put the button on your page:

```html
<!-- Opens the check in a new tab and updates this page when it finishes. -->
<form id="myproof" method="post" action="/myproof/start" target="_blank">
  <button>Verify with MyProof</button>
  <p role="status"></p>
  <a hidden>Continue</a>
</form>
<script>
  const form = document.getElementById("myproof");
  let timer;
  let started = 0;
  let waited = false; // Go on only after a check that this page waited for.
  async function look() {
    const before = started;
    const result = await fetch("/myproof/status", { cache: "no-store" }).then((r) => r.json()).catch(() => null);
    if (before !== started) return; // A new check began meanwhile, so this answer is about an old one.
    if (result && result.state !== "none") form.querySelector("p").textContent = result.message;
    if (result?.state === "passed") {
      if (waited) { location.assign(result.next); return; }
      const link = form.querySelector("a");
      link.href = result.next;
      link.hidden = false;
      return;
    }
    waited ||= Boolean(result?.again);
    clearTimeout(timer);
    if (!result || result.again || (started && result.state === "none")) timer = setTimeout(look, 5000);
  }
  form.addEventListener("submit", (event) => {
    // A fast second click would start a second check and could lose the first.
    if (Date.now() - started < 5000) { event.preventDefault(); return; }
    started = Date.now();
    waited = true;
    form.querySelector("a").hidden = true;
    form.querySelector("p").textContent = "Your check opens in a new tab. If it does not, try again in a few seconds.";
    clearTimeout(timer);
    timer = setTimeout(look, 5000);
  });
  // Browsers slow down hidden pages, so look at once when someone comes back to this tab.
  document.addEventListener("visibilitychange", () => { if (!document.hidden && timer) look(); });
  look(); // Someone may have reloaded this page during a check.
</script>
```

Protect a page or action:

```js
// Inside an async route. /verify is your page with the button.
if (!await hasPassed(nodeRequest(req))) return res.redirect("/verify");
```

## React

### `src/verify-with-myproof.jsx`

```js
import { useEffect, useRef, useState } from "react";

/** Opens the check in a new tab and updates this page when it finishes. */
export function VerifyWithMyProof() {
  const [started, setStarted] = useState(0);
  const [message, setMessage] = useState("");
  const [next, setNext] = useState(null);
  const lastStart = useRef(0);
  useEffect(() => {
    // Look at once when the page opens: someone may have reloaded it during a check.
    let timer = setTimeout(look, started ? 5000 : 0);
    let waited = started > 0; // Go on only after a check that this page waited for.
    async function look() {
      const result = await fetch("/myproof/status", { cache: "no-store" }).then((r) => r.json()).catch(() => null);
      if (timer === null) return;
      if (result && result.state !== "none") setMessage(result.message);
      if (result?.state === "passed") {
        if (waited) window.location.assign(result.next); else setNext(result.next);
        return;
      }
      waited ||= Boolean(result?.again);
      clearTimeout(timer);
      if (!result || result.again || (started && result.state === "none")) timer = setTimeout(look, 5000);
    }
    // Browsers slow down hidden pages, so look at once when someone comes back to this tab.
    const back = () => { if (!document.hidden && waited) look(); };
    document.addEventListener("visibilitychange", back);
    return () => { document.removeEventListener("visibilitychange", back); clearTimeout(timer); timer = null; };
  }, [started]);
  function start(event) {
    // A fast second click would start a second check and could lose the first.
    if (Date.now() - lastStart.current < 5000) { event.preventDefault(); return; }
    lastStart.current = Date.now();
    setNext(null);
    setMessage("Your check opens in a new tab. If it does not, try again in a few seconds.");
    setStarted((count) => count + 1);
  }
  return (
    <form method="post" action="/myproof/start" target="_blank" onSubmit={start}>
      <button>Verify with MyProof</button>
      <p role="status">{message}</p>
      {next && <a href={next}>Continue</a>}
    </form>
  );
}
```

Use `<VerifyWithMyProof />` on your page.

## Next.js

If your project has `src/app`, put every file below under `src/`, for example
`src/app/myproof/start/route.js` and `src/lib/myproof.mjs`. A second `app` folder
at the top of the project would hide your own pages.

### `app/myproof/start/route.js`

```js
import { startCheck } from "../../../lib/myproof.mjs";

export const dynamic = "force-dynamic";
export const POST = (request) => startCheck(request);
```

### `app/myproof/status/route.js`

```js
import { checkStatus } from "../../../lib/myproof.mjs";

export const dynamic = "force-dynamic";
export const GET = (request) => checkStatus(request);
```

### `app/myproof/complete/route.js`

```js
import { returnPage } from "../../../lib/myproof.mjs";

export const dynamic = "force-dynamic";
export const GET = (request) => returnPage(request);
```

### `components/verify-with-myproof.jsx`

```js
"use client";

import { useEffect, useRef, useState } from "react";

/** Opens the check in a new tab and updates this page when it finishes. */
export function VerifyWithMyProof() {
  const [started, setStarted] = useState(0);
  const [message, setMessage] = useState("");
  const [next, setNext] = useState(null);
  const lastStart = useRef(0);
  useEffect(() => {
    // Look at once when the page opens: someone may have reloaded it during a check.
    let timer = setTimeout(look, started ? 5000 : 0);
    let waited = started > 0; // Go on only after a check that this page waited for.
    async function look() {
      const result = await fetch("/myproof/status", { cache: "no-store" }).then((r) => r.json()).catch(() => null);
      if (timer === null) return;
      if (result && result.state !== "none") setMessage(result.message);
      if (result?.state === "passed") {
        if (waited) window.location.assign(result.next); else setNext(result.next);
        return;
      }
      waited ||= Boolean(result?.again);
      clearTimeout(timer);
      if (!result || result.again || (started && result.state === "none")) timer = setTimeout(look, 5000);
    }
    // Browsers slow down hidden pages, so look at once when someone comes back to this tab.
    const back = () => { if (!document.hidden && waited) look(); };
    document.addEventListener("visibilitychange", back);
    return () => { document.removeEventListener("visibilitychange", back); clearTimeout(timer); timer = null; };
  }, [started]);
  function start(event) {
    // A fast second click would start a second check and could lose the first.
    if (Date.now() - lastStart.current < 5000) { event.preventDefault(); return; }
    lastStart.current = Date.now();
    setNext(null);
    setMessage("Your check opens in a new tab. If it does not, try again in a few seconds.");
    setStarted((count) => count + 1);
  }
  return (
    <form method="post" action="/myproof/start" target="_blank" onSubmit={start}>
      <button>Verify with MyProof</button>
      <p role="status">{message}</p>
      {next && <a href={next}>Continue</a>}
    </form>
  );
}
```

Use `<VerifyWithMyProof />` on your page.

### Protect a page or action

```js
import { headers } from "next/headers";
import { hasPassed } from "../lib/myproof.mjs";

if (!await hasPassed({ headers: await headers() })) {
  // Show <VerifyWithMyProof /> instead of the protected content.
}
```

## TypeScript projects

The files are JavaScript. Set `"allowJs": true` in `tsconfig.json` so TypeScript
accepts the imports. Next.js projects have it already.

## What the code does

1. The button opens the check in a new tab. The page asks your server for the
   result every five seconds and moves on when it passes.
2. The start route creates a new request with a new return state and a new
   idempotency key, then sends the browser to MyProof.
3. The status route reads the result with your key and applies the full
   acceptance rule. `confirming` means the check is done and the last checks are
   still running; it turns into `passed`.
4. If someone presses the button twice, either check counts.
5. The pending check and the pass are kept in signed, HttpOnly cookies. No
   database is needed. A pass is not asked about again until it runs out.
6. A test result passes only while `MYPROOF_ALLOW_TEST_RESULTS` is `true`.
