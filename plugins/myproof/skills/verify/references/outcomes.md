# What each outcome means

## Results

Read the rows from the top and use the first that fits.

| What the tool returned | Say | Next step |
| --- | --- | --- |
| `simulated: true`, with any status | This is a test result. No person or ID was checked, so it proves nothing. | None. Do not check again: it will not change. |
| `VERIFIED`, validity `CURRENT`, `assurance.currentValidity` `CURRENT` | The check passed. | None. |
| `VERIFIED`, validity `CURRENT`, `assurance.currentValidity` `NOT_CHECKED` or `UNAVAILABLE` | The requirement was met, but MyProof has not confirmed that the record is still current. | Check once more. If it still does not say `CURRENT`, end your turn with "Ask me again in a minute or two and I'll check." Do not rely on it until it says `CURRENT`. |
| `VERIFIED`, `assurance.currentValidity` `EXPIRED`, `REVOKED` or `SUSPENDED` | The requirement was met at the time, but the record is no longer valid. Name the status. | Start a new check. |
| `VERIFIED`, validity `EXPIRED` | It passed, but the result is out of date. | Start a new check. |
| `VERIFIED`, validity `POLICY_CHANGED` | It passed, but the rule has changed since. | Start a new check. |
| `FAILED`, `REQUIREMENTS_NOT_MET` | "The check finished, and the requirement was not met: 21 or older." Use their requirement, and add nothing about the ID, the face or the identity. | Do not suggest retrying as a way round the rule. |
| `FAILED`, `VERIFICATION_FAILED` | The check could not be completed. This says nothing about the person. | Start a new check. |
| `EXPIRED`, `SESSION_EXPIRED` | "The time for the link ran out before the check was finished. This says nothing about the person." Do not say that nobody opened it. | Start a new check with a new `requestKey`. |
| `SYNTHETIC` | A test result. No person was verified. | None. |

Then add these when they apply:

- `failureCode` `ASSET_DELIVERY_FAILED`: only the delivery of the proof record failed. It does not change the result, so do not repeat the scan for it.
- `evaluation.composed` is true: "Sandbox only. Not a public verification claim."

`assurance` values of `NOT_CHECKED`, `UNSUPPORTED` or `UNAVAILABLE` mean that a check was not made. Never present them as passes or as failures. `overallVerifiedEligible: null` means that evidence is missing, not that the person failed.

`assuranceDecision: PASS` means that the check met MyProof's own rules for a complete check. It does not say that the document is genuine or who held it, so leave it out unless the person asks.

A driver's license check compares the barcode with the printed front and the live face. It is not confirmation from the issuing authority, so do not say that the issuer confirmed it. A failed check says nothing about whether the document is genuine: do not say that it was, or was not, authenticated.

## Codes shown on the iPhone

| Code | Meaning | Advice |
| --- | --- | --- |
| MP-100 | The ID was checked and does not meet the requirement. | No retry will change it. |
| MP-101 | The face did not match the ID photo. | New check, good light. |
| MP-102 | The face view was not clear enough. | New check, face the camera. |
| MP-103 | The ID could not be read. | New check, ID flat and fully in view. |
| MP-104 | Face checking is unavailable on that phone. | Try later or contact support. |
| MP-105 | The camera check did not finish. | New check. |
| MP-110 | The result could not be confirmed with the server. | Check the result here first, then start a new check. If it repeats, contact support. |
| MP-120 | Secure verification is not available for this request. | Contact support. |
| MP-121 | The check could not be prepared. | New check. |
| MP-122 | The camera check is not available in that app version. | Contact support. |
| MP-123 | The receipt could not be shown. | Check the result here. |
| MP-199 | Something else went wrong. | New check. Contact support if it repeats. |

"Try Again" on the phone works only while the session is still open. Otherwise start a new check here.

## Connection problems

You cannot see an HTTP status, and the MyProof tools are missing in every case below. What tells them apart is what Claude Code reports about the server, or what the person sees when they run `/mcp`. If you have not been told, ask them to run `/mcp` and say what it shows next to MyProof. Do not guess that they need to sign in.

| What `/mcp` shows for MyProof | What it means | Say and do |
| --- | --- | --- |
| Failed, or failed to connect | The server did not answer at its address, or refused the connection. | Signing in or reinstalling will not help. Ask them to choose MyProof in `/mcp` and reconnect. If it fails again, give them the error it shows and send them to support. |
| Needs authentication | They are not signed in yet, or the sign-in ended. | Ask them to choose MyProof in `/mcp` and sign in with their browser. You cannot approve it for them. If it asks again straight after a successful sign-in, stop and send them to support. |
| Connected, but with no tools | The sign-in worked, but gives no MyProof tools. | Do not ask them to sign in again. Ask them to reconnect MyProof in `/mcp`. If there are still no tools, send them to support. |
| MyProof is not listed | The plugin is off or not installed. | Ask them to open `/plugin`, check that MyProof is enabled, and restart Claude Code. |

Once the tools are back, start again with `get_connection_status`.

## When a tool answers with an error

| Error | Say and do |
| --- | --- |
| `ACCOUNT_NOT_LINKED` | The sign-in worked, but it has no workspace with a working key: none is linked, or the key was revoked. Call `get_connection_status` and follow its `nextStep` as in the first step of `/myproof:verify`. Do not ask them to sign in again. |
| `AUTHORIZATION_REQUIRED` | This sign-in lacks the permission. Ask the person to sign in again through `/mcp` and approve everything listed, once. If the same error comes back, stop and send them to support. |
| `PILOT_ACCESS_DENIED` | The workspace no longer allows this connection. An owner checks it at the portal. |
| `POLICY_UNSUPPORTED` | That check is not assigned any more. List the checks again. |
| `UNSUPPORTED_TOOL` | This server does not offer that tool. Do not retry it. |
| `INVALID_TOOL_INPUT` | Correct the field it names and try once more. For `requestKey`, that key was used for another check: write a new one. |
| `RATE_LIMITED` | Too many requests in a short time. Nothing was done by this call. When `retryAfterSeconds` is 30 or less, wait that long and try once more. Otherwise ask the person to ask you again after that time, given in words, and end your turn. Never say that you will wait or try again by yourself. |
| `VERIFICATION_UNAVAILABLE` or `AUTHENTICATION_UNAVAILABLE` | A temporary fault. Retry once, reusing the same `requestKey` for a start. If it fails again, say that MyProof could not do it just now and nothing was checked, and give the support address. Do not guess the cause or say whose fault it is. |
| `RESOURCE_NOT_FOUND` | The linked workspace has no such request: the request ID is wrong, or the request belongs to another workspace. Say which workspace is linked, and do not retry it. |

Support: https://myproof.ai/contact
