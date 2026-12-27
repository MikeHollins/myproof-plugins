# Server patterns

These patterns are for Node. They work with plain HTTPS, or with the MyProof Node SDK 0.2.0 if the person has it from MyProof. Fit them to the project's own framework, session, database and validation code. `db`, `auth` and `HttpError` stand for what the project already has.

## Configuration

Setup saves these to `.env.local`, all but the last. Next.js loads that file by itself. Start another Node server with `node --env-file=.env.local server.js`.

| Variable | Meaning |
| --- | --- |
| `MYPROOF_API_KEY` | The key, server only |
| `MYPROOF_API_BASE_URL` | API address ending in `/v1` |
| `MYPROOF_POLICY_ID` | The check to ask for |
| `MYPROOF_RETURN_URL` | Where people come back to |
| `MYPROOF_HOSTED_LAUNCH_ORIGIN` | The site that every `launchUrl` must be on |
| `MYPROOF_ALLOW_TEST_RESULTS` | `true` lets test results pass. Development only; never set it in production |
| `MYPROOF_WEBHOOK_SIGNING_SECRET` | Only when results arrive by webhook |

Stop at startup when one is missing. This client needs no package:

```ts
function setting(name: string): string {
  const value = process.env[name];
  if (!value) throw new Error(`${name} is not set.`);
  return value;
}
const apiKey = setting('MYPROOF_API_KEY');
const baseUrl = setting('MYPROOF_API_BASE_URL');
const launchOrigin = setting('MYPROOF_HOSTED_LAUNCH_ORIGIN');

async function call(path: string, method = 'GET', headers: Record<string, string> = {}, body?: unknown) {
  const send = () => fetch(`${baseUrl}${path}`, {
    method,
    redirect: 'error',
    signal: AbortSignal.timeout(10_000),
    headers: { Authorization: `ApiKey ${apiKey}`, Accept: 'application/json', 'Content-Type': 'application/json', ...headers },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
  // One retry. A start repeats the same Idempotency-Key, so it cannot create two checks.
  let response = await send().catch(() => null);
  if (!response || response.status >= 500) response = await send();
  if (!response.ok) throw new Error(`MyProof answered ${response.status}.`);
  return response.json();
}

export const myproof = {
  createVerification: async (
    input: { policyId: string; redirectUrl: string; returnState: string },
    options: { idempotencyKey: string },
  ) => {
    const launch = await call('/verification-requests', 'POST', { 'Idempotency-Key': options.idempotencyKey }, input);
    if (new URL(launch.launchUrl).origin !== launchOrigin) throw new Error('Unexpected launch address.');
    return launch;
  },
  getVerification: (id: string) => call(`/verification-requests/${encodeURIComponent(id)}`),
};
```

With the SDK, use this instead. The method names are the same:

```ts
import { MyProofClient } from '@myproof/node-sdk';

const { MYPROOF_API_KEY, MYPROOF_API_BASE_URL, MYPROOF_HOSTED_LAUNCH_ORIGIN } = process.env;
if (!MYPROOF_API_KEY || !MYPROOF_API_BASE_URL || !MYPROOF_HOSTED_LAUNCH_ORIGIN) {
  throw new Error('The MyProof settings are not set.');
}

export const myproof = new MyProofClient({
  apiKey: MYPROOF_API_KEY,
  baseUrl: MYPROOF_API_BASE_URL,
  allowCustomBaseUrl: new URL(MYPROOF_API_BASE_URL).origin !== 'https://api.myproof.ai',
  allowedLaunchOrigins: [MYPROOF_HOSTED_LAUNCH_ORIGIN],
});
```

Install the SDK only from a `.tgz` file that MyProof gave the person, after checking its SHA-256 value against the release manifest.

The return address must exactly match one approved for the workspace. It uses HTTPS and has no fragment. The same key from a server on localhost works, but people always return to the public address.

## Start route

The button posts an empty body and an `Idempotency-Key`. Take the task from the signed-in session, never from the request, and reuse an open intent so that a reload does not create a second request.

```ts
import { randomBytes } from 'node:crypto';

export async function startCheck(req: AppRequest) {
  const user = await auth.requireUser(req); // 401 without a session
  auth.requireCsrf(req); // 403
  await auth.rateLimit(user.id, 'myproof-start'); // 429
  const clientKey = req.header('idempotency-key') ?? '';
  if (!/^[A-Za-z0-9][A-Za-z0-9_.:-]{7,127}$/.test(clientKey)) throw new HttpError(400);
  const task = await db.currentTask(user.id);
  if (!task || task.completed) throw new HttpError(409);

  const policyId = process.env.MYPROOF_POLICY_ID;
  if (!policyId) throw new HttpError(503);

  // In one transaction: return this task's open intent if it has one with the
  // same policy, otherwise save this one. An intent is open only while its check
  // is PENDING, or while its pass still satisfies isAccepted or is still being
  // confirmed. One that failed, expired, was used, or passed and is now out of
  // date is closed: save a new one, or the person can never try again. Allow one
  // open intent per task with a unique constraint.
  const intent = await db.reserveIntent({
    userId: user.id,
    taskId: task.id,
    clientKey,
    policyId,
    returnState: randomBytes(32).toString('base64url'),
    // Never the browser's key: after a failed check the page sends the same one
    // again, and MyProof answers 409 because returnState has changed.
    idempotencyKey: `intent-${randomBytes(24).toString('base64url')}`,
  });
  if (intent.launch) return intent.launch;

  const launch = await myproof.createVerification(
    { policyId: intent.policyId, redirectUrl: process.env.MYPROOF_RETURN_URL!, returnState: intent.returnState },
    { idempotencyKey: intent.idempotencyKey },
  );
  // Keep the exact policy this check started with, so a later change to it cannot pass.
  const { policy } = await myproof.getVerification(launch.id);
  if (policy.id !== intent.policyId || !policy.digest) throw new HttpError(503);
  await db.saveLaunch(intent.id, launch, { policyVersion: policy.version, policyDigest: policy.digest });
  // For the test without a phone. The ID is safe to print, launchUrl is not.
  if (process.env.MYPROOF_ALLOW_TEST_RESULTS === 'true') console.log(`MyProof request ${launch.id}`);
  return launch;
}
```

`launchUrl` works for whoever holds it. Encrypt it at rest if the project can, and delete it when the check ends.

## Status route

```ts
export async function checkStatus(req: AppRequest, requestId: string) {
  const user = await auth.requireUser(req);
  const intent = await db.intentByRequest(requestId, user.id);
  if (!intent) throw new HttpError(404); // also for another user's request
  const result = await myproof.getVerification(intent.launch.id);
  return { id: result.id, verificationStatus: result.verificationStatus };
}

/** For a page with its own script: what to show. It unlocks nothing. */
export function pageState(result: PilotResult, intent: Intent) {
  if (isAccepted(result, intent)) return 'accepted';
  if (result.verificationStatus === 'PENDING') return 'waiting';
  if (result.verificationStatus === 'EXPIRED') return 'expired';
  if (result.verificationStatus !== 'VERIFIED') {
    return result.failureCode === 'REQUIREMENTS_NOT_MET' ? 'not_met' : 'failed';
  }
  if (result.simulated === true) return 'failed'; // test results are off here
  const { assurance } = result;
  if ([assurance.record, assurance.predicate, assurance.return, assurance.stark].includes('FAILED')) return 'failed';
  const outOfDate = result.validity.status !== 'CURRENT' || Date.parse(result.validity.notAfter) <= Date.now()
    || ['EXPIRED', 'REVOKED', 'SUSPENDED'].includes(assurance.currentValidity);
  return outOfDate ? 'expired' : 'confirming';
}
```

For the page's own script, add `state: pageState(result, intent)` to the answer. Leave it out for the MyProof button package, which refuses fields that it does not know.

Send `Cache-Control: no-store`. To let the button tell "requirements not met" from "could not be completed", also return `failureCode` and `verificationCompleted` when the result has them.

## Protected action

Fetch the result again at the moment of the action. A status the browser reports is never enough, and neither is a request ID it sends: load the intent by the signed-in user and their task.

```ts
export async function completeTask(req: AppRequest) {
  const user = await auth.requireUser(req);
  auth.requireCsrf(req);
  await auth.rateLimit(user.id, 'myproof-complete');
  const task = await db.currentTask(user.id);
  if (!task || task.completed) throw new HttpError(409);
  const intent = await db.launchedIntent(user.id, task.id);
  if (!intent) throw new HttpError(409);

  const result = await myproof.getVerification(intent.launch.id);
  if (!isAccepted(result, intent)) throw new HttpError(409);

  // One transaction: mark the intent used and the task complete, and do nothing
  // if either already was. One result can never unlock two actions.
  await db.completeOnce(task.id, intent.id);
}

export function isAccepted(result: PilotResult, intent: Intent, now = Date.now()): boolean {
  const notBefore = Date.parse(result.validity.notBefore);
  const notAfter = Date.parse(result.validity.notAfter);
  const passedThisCheck = result.id === intent.launch.id
    && result.verificationStatus === 'VERIFIED'
    && result.completedAt !== null
    && result.policy.id === intent.policyId
    && result.policy.version === intent.policyVersion
    && result.policy.digest !== null
    && result.policy.digest === intent.policyDigest
    && result.validity.status === 'CURRENT'
    && notBefore <= now && now < notAfter
    && Date.parse(result.expiresAt) === notAfter;
  if (!passedThisCheck) return false;
  // A test result checked nobody. It counts only where you turned it on.
  if (result.simulated === true) return process.env.MYPROOF_ALLOW_TEST_RESULTS === 'true';
  return result.assurance.predicate === 'VERIFIED'
    && result.assurance.currentValidity === 'CURRENT'
    && (result.assurance.record === 'VERIFIED' || result.assurance.record === 'UNSUPPORTED')
    && result.assurance.return !== 'FAILED'
    && result.assurance.stark !== 'FAILED';
}
```

Keep every line of both functions: removing one weakens the check. With no database, keep the intents in one server-side store. Look for an open intent and save the new one without an `await` in between, so that two tabs cannot create two checks, and mark an intent used in the same step that allows the action, so that one pass still allows one action. If the project should allow more, for example a pass that lasts an hour, say so to the person.

Right after a pass, `assurance` can still say `NOT_CHECKED` for a short time. Tell the person that the result is being confirmed and try again, instead of treating it as a failure.

Whoever holds the link can complete the check, so a pass shows that someone with a valid ID completed this request. It does not show that they are the signed-in user. Say this to the person if the difference matters for their use.

## Page

Without a package, use this script. On a computer the link opens a page with a QR code. Three things matter if you change it: the link has its own element, so that a status message never replaces it; the button comes back after every ending, also when the start itself failed; and each click makes a new `Idempotency-Key`.

```html
<button id="myproof-start" type="button">Verify with MyProof</button>
<p><a id="myproof-link" target="_blank" rel="noopener" hidden>Open your check</a></p>
<p id="myproof-status" role="status"></p>
<script type="module">
  const [button, link, status] = ['start', 'link', 'status'].map((name) => document.getElementById(`myproof-${name}`));
  const csrfToken = document.querySelector('meta[name="csrf-token"]').content;
  const ENDINGS = {
    not_met: 'The check finished, but the requirements were not met.',
    failed: 'The check could not be completed. You can start a new one.',
    expired: 'The check ran out of time or is out of date. You can start a new one.',
  };
  let current = null;

  function end(message) {
    current = null;
    link.hidden = true;
    button.hidden = false;
    status.textContent = message;
  }

  button.addEventListener('click', async () => {
    button.hidden = true;
    status.textContent = 'Starting the check.';
    const launch = await fetch('/api/verifications', {
      method: 'POST',
      headers: { 'X-CSRF-Token': csrfToken, 'Idempotency-Key': crypto.randomUUID() },
    }).then((response) => (response.ok ? response.json() : null)).catch(() => null);
    if (!launch) return end('We could not start the check. Please try again in a minute.');
    current = launch.id;
    link.href = launch.launchUrl;
    link.hidden = false;
    status.textContent = 'Open your check and finish it on your iPhone. This page updates by itself.';
    setTimeout(look, 5000, launch.id);
  });

  async function look(id) {
    const result = await fetch(`/api/verifications/${encodeURIComponent(id)}`, { cache: 'no-store' })
      .then((response) => (response.ok ? response.json() : null)).catch(() => null);
    if (id !== current) return;
    if (result?.state in ENDINGS) return end(ENDINGS[result.state]);
    if (result?.state === 'accepted') {
      link.hidden = true;
      status.textContent = 'You are verified.';
      return; // Go on to the protected action, which checks again on the server.
    }
    if (result?.state === 'confirming') {
      link.hidden = true;
      status.textContent = 'Your check is done. We are confirming the result.';
    }
    setTimeout(look, 5000, id);
  }
</script>
```

With the MyProof button package, serve its `dist/` folder from the app's own origin.

```js
import { mountMyProofButton } from '/vendor/myproof/index.js';

const target = document.getElementById('myproof');
if (target) mountMyProofButton(target, {
  createEndpoint: '/api/verifications',
  statusEndpoint: (id) => `/api/verifications/${encodeURIComponent(id)}`,
  csrfToken,
  allowedLaunchOrigins, // [MYPROOF_HOSTED_LAUNCH_ORIGIN], passed from the server
  onStateChange(state) {
    // Display only. The server decides.
  },
});
```

The button sends `X-CSRF-Token` and `Idempotency-Key` to the start route, which answers `201` with `{ id, launchUrl, expiresAt }` as JSON. In a component framework, mount it once on the client and call `destroy()` when the component is removed.

## Return page

MyProof adds `myproof_state` to the return address. Compare it with the saved `returnState` in constant time and check that the same user is signed in. Then send them to their task, where the protected action runs its own check. People often come back in a different browser, so keep the original page polling as well.

## Webhooks

Polling is simpler and is enough for most apps. Use a webhook to be told when a check ends. Checking its signature needs the SDK.

```ts
import { verifyWebhook } from '@myproof/node-sdk';

export async function receiveWebhook(headers: Headers, rawBody: Uint8Array) {
  const secret = process.env.MYPROOF_WEBHOOK_SIGNING_SECRET;
  if (!secret) throw new Error('MYPROOF_WEBHOOK_SIGNING_SECRET is not set.');
  const event = await verifyWebhook({
    secrets: secret,
    headers,
    body: rawBody, // the exact bytes, before any JSON parsing
    expectedEnvironment: 'production', // 'sandbox' on a sandbox receiver
  });
  if (event.event !== 'verification.result') return;
  await db.recordDeliveryOnce(event.payload.deliveryId); // unique constraint
}
```

Answer `2xx` for a valid or repeated delivery and `4xx` when `verifyWebhook` throws. The event's `requestId` is a session ID starting `vs_`, not the `pr_` ID saved from the start route, so do not match on it. Treat the event as a signal to fetch the results of your open requests with `getVerification`, then apply `isAccepted`.

## HTTP requests

| Step | Request |
| --- | --- |
| Start | `POST /v1/verification-requests` with header `Idempotency-Key` |
| Read | `GET /v1/verification-requests/{id}` |

Send `Authorization: ApiKey <key>` from the server only. The start body is `policyId`, `redirectUrl`, `returnState` and an optional `reference`. Retry only with the same body and the same key.

## Errors

| Error | What to do |
| --- | --- |
| `429` | Wait for `Retry-After` |
| `408` or `5xx` | The clients above already retry. Then show "try again" |
| `409 IDEMPOTENCY_CONFLICT` | The key was reused with a different body, which is a bug in the app |
| `401 CREDENTIAL_NOT_READY` | The key is new and not active yet. Wait for `Retry-After`. Do not replace it |
| `402 PAID_PLAN_REQUIRED` | The free live checks are used up. The workspace owner decides in the portal. Do not retry |
| Other `401` or `403` | Key, policy or return address is not approved. Do not retry |
| `FAILED` or `EXPIRED` | Not accepted. Offer a new check with a new intent |

Show people a plain message. Do not pass MyProof error details to the browser.
