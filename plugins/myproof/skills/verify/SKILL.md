---
name: verify
description: Runs a MyProof age or ID check from start to result, and explains what a result really means. Load this before calling any MyProof tool to start or read a check, even for a quick question. Use when someone wants to check or verify a real person's age or ID, for example "check that my customer is over 21", even if they do not say MyProof, asks whether a customer passed or how a MyProof request (pr_...) ended, wants to try a check or see which ones are available, asks what an MP- code means, or when MyProof will not connect or sign in. Not for "use the 30 and older rule that I saved in our shop app": choosing the rule that a shop or app uses is the policy skill.
argument-hint: "[what to check, or a request ID]"
---

# Run a MyProof check

What the person asked for: $ARGUMENTS

Take the person from "I need this checked" to a clear answer with as few questions as possible. Never show raw JSON unless they ask for it.

**If they want their shop or app to use a rule,** such as "use the 30 and older rule that I saved in our shop app", this is the wrong skill: a check would check a person. Before you call any tool, load the policy skill, `/myproof:policy`, and follow that instead. The checks listed here are not all their saved rules, so never say from them that a rule is not saved.

## 1. See what is connected

Call `mcp__plugin_myproof_myproof__get_connection_status` with `{}` before anything else.

If the tool is missing, MyProof is not connected in this session. Go by what the person already told you about the connection:

- **It failed, or failed to connect:** do not ask them to look again. Tell them to choose MyProof in `/mcp` and reconnect. If it fails again, they send the error it shows to support at https://myproof.ai/contact.
- **It needs authentication or a sign-in:** say this, word for word: "You're not signed in to MyProof yet. Choose MyProof in `/mcp` and sign in with your browser. Then tell me, and I'll go on."
- **Anything else about it:** follow [connection problems](references/outcomes.md#connection-problems).
- **Nothing yet:** ask "Please type `/mcp` and tell me what it shows next to MyProof."

Then end your turn. Do not guess the reason, do not say that MyProof was never set up, and do not offer `/myproof:integrate`: it needs the same connection. If the tool is there but the call fails, follow [connection problems](references/outcomes.md#connection-problems) too.

Act on `nextStep`:

- `ready`: remember `workspace.name` and `environment`, then go on. If they ask which account it is, name the workspace and say that you cannot see the email address.
- `setup`, and `otherWorkspaces` is empty: they are signed in, but have no MyProof workspace yet. Say so and offer to set one up. After a yes, follow `/myproof:integrate` from its setup step.
- `workspace_paused`: this sign-in was linked to the workspace in `pausedWorkspace`, and its owner paused it. Your first sentence says exactly that: "Your sign-in was linked to Corner Cafe, and that workspace is paused, so no check can run right now." Then say that its owner can resume it at `portalUrl`. Then use the first that fits:
  - They already named a workspace that is in `otherWorkspaces`: that is the yes. Do not ask. [Link it](#link-a-workspace) now, then start the check, all in this turn.
  - `otherWorkspaces` has another name: offer to link that one instead, and end your turn. After a yes, [link it](#link-a-workspace).

  Never offer to link the paused one or to set up a new one.
- `setup`, and `otherWorkspaces` has names: they have workspaces, but this sign-in is not linked to any of them right now, so no check can run. Say that first, name them and ask which one to link, unless they have already said. Do not offer a new one. Then [link it](#link-a-workspace).
- `link_workspace`: they are signed in, but this sign-in is not linked to a workspace. A workspace owner links it at `portalUrl`. Give them that address and end your turn.

For `setup`, `workspace_paused` and `link_workspace`, never suggest signing in again. The sign-in worked, and repeating it changes nothing.

If `nextStep` is `ready` but `permissions.checks` is false, the sign-in was approved without permission to run checks. Ask them to sign in once more through `/mcp` and approve everything listed. If it is still false, send them to support.

If they gave a request ID, go to step 5.

### Link a workspace

Do these steps yourself. The owner needs no portal step for them.

1. Call `mcp__plugin_myproof_myproof__get_setup_status`. If it shows another workspace, take the right `workspaceId` from `otherWorkspaces` and call it again with that. If the workspace is paused, stop: only its owner can resume it, at `portalUrl`.
2. If `key.state` is `saved`, call `mcp__plugin_myproof_myproof__issue_sandbox_key` with `{"workspaceId": "<the workspaceId of the workspace to link>"}`. Always give the `workspaceId`, even when the answer already shows that workspace, and never `replace`. It answers `already_saved`, links this sign-in and leaves the key as it is. With any other `key.state`, follow [linking a workspace](../integrate/references/setup.md#link-this-sign-in-to-a-workspace).
3. Call `mcp__plugin_myproof_myproof__get_connection_status` again. When it says `ready`, say which workspace is linked now and, if `pausedWorkspace` was there, that the paused one is not linked any more. Then go on with the check. If the tools for checks are not listed yet, ask them to choose MyProof in `/mcp` and reconnect.

## 2. Choose the check

Call `mcp__plugin_myproof_myproof__list_verification_options` with `{"catalogVersion": 3}`.

- One option fits: say which one and go straight to step 3 without asking. It fits when it checks the age or fact they asked for and accepts the ID they named. If they named no ID, any ID that the check accepts fits: when only one check has the age they asked for, start that one and say which ID the person needs. Do not ask first whether they have that ID. Every MyProof check needs an unexpired ID, so "and valid document expiry" in a name is not a difference: never call it stricter and never ask about it.
- Several fit: when they differ only in the ID, and the person named none, start the one that accepts both IDs. Otherwise show them as a short list in plain words and ask which one.
- None fits: say so, and offer `/myproof:policy` to see whether MyProof can express the rule.
- The list is empty: the workspace has no assigned check. An owner assigns one at `portalUrl`.

Do not swap in a weaker or stricter check than the one they asked for without saying so. A check that accepts both kinds of ID also fits someone who will use one of them: say that it accepts both, and start it. Only when they want that one kind and no other, name the difference first and ask one yes-or-no question before you start it.

Do not call a listed check live, public or qualified from its name or from general MyProof text. Say it only when that check's own answer says so. `not_asserted` means that MyProof makes no claim about it, so say nothing about it. A sandbox check scans a real person's ID, so never call it synthetic, simulated or not real unless its own answer says `synthetic: true` or `simulated: true`. MyProof's label `synthetic_only` is about public claims, not about the check.

## 3. Start it

Starting creates a real request. If the person asked for the check, that is the go-ahead: start it now and do not ask again. If they were only exploring, ask first.

Before the call, write one line that names the check, the workspace and the environment, for example: "Starting the 21 or older check for Corner Cafe, in the sandbox." In production, call it a live check: one that passes uses a free check or costs money. This connection acts only for the workspace it names, so do not ask which workspace to use. If they named a different one, say that this connection cannot use it and that an owner changes the link at `portalUrl`.

Call `mcp__plugin_myproof_myproof__start_verification` with the exact `policyId` and a new random `requestKey` of 32 letters and digits. Write the key yourself, without running a command. Mix the characters freely: no words, no sequence such as a1b2c3, and never a key from an example or an earlier check. Keep it: if the call fails partway, retry with the same key so that no second request is created.

If the answer is `RATE_LIMITED`, no check was started. When `retryAfterSeconds` is 30 or less, wait that long and try once more with the same key. Otherwise end your turn with this, word for word, with the time in words: "MyProof got too many requests in a short time, so this check was not started. Ask me again in [15 minutes] and I'll start it." Never say that you will wait or try again by yourself.

If the response says `synthetic: true` or `simulated: true`, no person is being checked. Say that it is a test result, report it and stop. A test result that you started here does not show that their own app works.

## 4. Hand over to the phone

Write this message as soon as the check has started, and call no other tool first: no timer, no background wait, no result check. The person sees only what you write, never a tool result, so without this message they cannot do the check.

Show the whole consent disclosure from the response. Write "you" or "your customer" and "the link" for "the human" and `launchUrl`. You may name the workspace for "the requesting service". Change and leave out nothing else. Then show the full link and this:

> 1. Open this link. On a computer it shows a QR code to scan with your iPhone camera; on your iPhone, tap **Verify with MyProof**.
> 2. Have your physical ID with you. You will scan it, then do a short live face check in good light.
> 3. Keep the App Clip open until it says it has finished, then come back here. It will not bring you back by itself.

Also say how long the link stays open, for example "This link stays open for about 10 minutes." Take the number from `expiresInMinutes`. If that is missing, say about 10 minutes. Do not work it out from `expiresAt`, and never show a UTC time. The link is private and works for whoever holds it, so show it only to the person being checked. Never open it yourself.

Then do one of these:

- **They already asked you to keep checking, or to wait for the result:** write the message, do not end your turn, and go straight to [step 5](#5-get-the-result).
- **Otherwise:** end the message by asking them to tell you when the phone has finished, and end your turn.

It needs an iPhone. Android phones and iPads cannot finish the check.

## 5. Get the result

Do this when the person says the phone has finished, asks how a check is going, or asked you to keep checking. Call `mcp__plugin_myproof_myproof__get_verification_result` with the `requestId`.

If it is still pending, wait `nextPollAfterSeconds` and check again, up to three times. If they asked you to keep checking, check up to ten times, because a scan takes a few minutes; if you can wait in the foreground, wait about 20 seconds between checks. If you cannot wait, check once more and ask them to come back in a few minutes. Never say that you waited, or how long, unless you did. If it is still pending after that, say so, give the link again if you have it, remind them how long it was open for from the start, and end your turn. Do not keep a timer running in the background.

If the response has an `attempt`, read the outcome from the attempt. A failed attempt can be followed by another while `launchStatus` is `OPEN`, using the same link.

## 6. Explain it

First look for `simulated: true`. Then begin with this sentence, word for word, and never with "Yes", "No" or "passed", even when they ask whether their customer passed: "This is a test result, so nobody was checked." Then say how the test was set to end: "The test was set to pass.", "to fail" or "to expire". Do not check again. You may offer a real check. When `environment` is `sandbox`, call it "a real check in the sandbox", never a live one.

Otherwise lead with the answer in one sentence, then what it means, then the next step. When the next step is a new check, offer to start it: "Shall I start a new check?" A plain pass is `VERIFIED` with `validity.status` `CURRENT` and `assurance.currentValidity` `CURRENT`. For anything else read [outcomes](references/outcomes.md), and never report it as a plain pass, even if the tool's own sentence says it passed.

For `FAILED` with `REQUIREMENTS_NOT_MET`, begin with this sentence, with their requirement at the end: "The check finished, and the requirement was not met: 21 or older." Then say this, word for word: "MyProof reports only that. It doesn't tell me anything else about the ID or the person." Add nothing good or bad about the ID, the scan, the face or the identity. Do not offer or suggest a new check here.

For `EXPIRED` with `SESSION_EXPIRED`, say this, word for word: "The time for the link ran out before the check was finished. This says nothing about the person." When `environment` is `sandbox`, the next sentence is "This check was started in the sandbox.", never that it was a real check, because nobody finished it. End with "Shall I start a new check?" You cannot see whether anyone opened the link, so never say that nobody did or that it ran out "before anyone opened it".

If there are several results, list each as met or not met. Use the person's own wording for each requirement. Give only the answer: never mention this skill, its rules or how you decided.

The result does not name the environment: it comes from `get_connection_status`, so call that first if you have not, and never remark on it being missing. When `environment` is `sandbox` and there is no `simulated: true`, name the environment with one of these sentences, word for word:

- Someone finished the check: "This was a real check in the sandbox."
- Nobody finished it: "This check was started in the sandbox."

Never call such a check a test, a test run or a test result, whether it passed, failed or expired. Those words are only for `simulated: true`. A real check does not have to be live: a sandbox check with a real ID and an iPhone is real too.

Say only what the result says: met or not met, and whether it still counts. The result does not tell you how the scan or the face match went, whether the document is real, or what the check cost, so say nothing about them. Never show a code, status word or field name from the answer, such as `VERIFIED`, `CURRENT`, `currentValidity` or `REQUIREMENTS_NOT_MET`: say "passed", "still valid", "not confirmed yet" or "not met" instead. It is the result that is still valid: never say that the document or the ID is, or that the ID confirmed an age. Call a check live only when `environment` is `production`.

**Before you send, take these out of your reply:** every code, status word and field name, also ones like `simulated: true` or "no `simulated` flag"; and any word about this skill or your instructions. When someone finished the check, use the sentence "This was a real check in the sandbox.", also for a result that has since been revoked. Never use that sentence for an expired check.

## Always

- Never open or print `.env.local`: it holds the MyProof key, and no check needs it. If they ask which rule their app uses, use `/myproof:policy`.
- You cannot contact support for the person. Give them https://myproof.ai/contact.
- Never ask for or accept an ID photo, document number, birth date or face image in chat. Capture happens only on the phone. If someone pastes one, do not repeat it.
- A result is information. The service that asked decides what to do with it, so do not say that a purchase, login or other action is approved.
- If the person wants to stop an open check, call `mcp__plugin_myproof_myproof__cancel_verification_request` when it is listed. When it is not, say this, word for word: "I can't cancel this check here. It ends by itself when the time for its link runs out." You cannot see whether anyone opened the link, so say nothing about that.
- Do not promise how long the phone will take.
- You cannot write to them after your turn has ended. Never say that you will check again later, keep watching or let them know. Say what they should ask you, and when: "Ask me again in a minute or two and I'll check."
- If any other call fails, use the [error table](references/outcomes.md#when-a-tool-answers-with-an-error).
