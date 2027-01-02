---
name: integrate
description: Adds MyProof identity verification to the user's own website or app, from an empty account to tested code. Load this before calling any MyProof setup tool, even only to get the key. Sets up the MyProof sandbox workspace and key, writes the server routes and the Verify with MyProof button, checks results safely, and tests pass and fail without a phone. Use when someone wants to set up MyProof, carry on or finish setting it up, get or save a MyProof sandbox key, finish a test check as pass, fail or expired, add, wire up, test, fix or review a MyProof integration, an ID check button or an age gate, or asks about MyProof result webhooks, the SDK, usage or charges.
argument-hint: "[what to protect, for example checkout]"
---

# Add MyProof to an app

What the person asked for: $ARGUMENTS

The goal is working, tested code in their project that follows their conventions and keeps the MyProof key on the server.

## 1. Look before asking

Read the project to find the framework, how it signs users in, where it stores data, how it protects forms, and how it tests. Do not open `.env.local` or any other file that may hold the key, not even to check that it exists or what it is called: list file names instead. Then call `mcp__plugin_myproof_myproof__get_setup_status` before you ask anything. For an account that is set up it already has the workspace name, the return addresses and the check, so do not ask for those. Ask only for what the project, the request and that answer leave open, in one message. For a new account that is the business or project name and their public HTTPS site. MyProof refuses localhost as a return address, though a server on localhost can start checks and read results.

Never say that the person approved something unless they did. Say the plan in a few lines: the files you will add or change, and the action being protected. If they asked for the integration, go on and write the code in the same turn.

## 2. Set up the sandbox

First see whether this sign-in is linked to the workspace that the answer shows. If `linked` is false, or `mcp__plugin_myproof_myproof__get_connection_status` says so, checks do not run for it. Say that before anything else about the workspace, and never call it the connected one. If its key is already saved, follow [linking a workspace](references/setup.md#link-this-sign-in-to-a-workspace).

Do what `nextStep.action` in the setup answer says, then call `get_setup_status` again. Repeat until it says `build_and_test`. What each step means is in [setup steps](references/setup.md). Read that file before the first step that changes something. During a sandbox setup, say nothing about free checks, also in a list of what is ready: `liveChecks` counts live checks only, and there are no "free sandbox checks".

Two things always stay with the person, in their own browser: signing in, and reading and accepting the partner terms. Give them the address and wait. When you end a turn waiting for the person, the last lines you write are their next step with the full address, even if you gave it earlier in the turn. For example: "**Your next step:** open [the full `portalUrl`], sign in with the same account, then read and accept the partner terms. Tell me when that's done." Never open the terms page, tick the box or accept for them.

**Another shop, site or return address for the same business** goes into the workspace they already have, also after setup is finished. Call `mcp__plugin_myproof_myproof__set_return_urls` now with every saved address and the new one, then follow [changing the return addresses](references/setup.md#change-the-return-addresses-after-setup). Never suggest a second workspace or key for it. While the change waits for proof, say this, word for word: "The old return addresses keep working until the new site is proven. After that, the app on the new site needs its return address in its `MYPROOF_RETURN_URL` setting." Do not add that nothing else is needed there.

**Every time you give the person the site proof file or its text**, add this right below it, word for word, but never for a DNS record: "If that file already has other lines, keep them and add this line below." A file with only the new line would undo the proof for another workspace.

- The tool is missing but other MyProof tools are listed: this server does not set up accounts. The person does it at the `portalUrl` that `mcp__plugin_myproof_myproof__get_connection_status` returns.
- No MyProof tools at all: use the [connection table](../verify/references/outcomes.md#connection-problems).

**The key:** you get it yourself with `mcp__plugin_myproof_myproof__issue_sandbox_key` once the terms are accepted, so do not send the person to the portal for it. When it returns `saveCommand`, tell them this, word for word, then run the command unchanged in the project folder, or give it to them if you cannot: "This command adds `.env.local` to `.gitignore` if it's missing there, so that git doesn't store your key. Then it gets your key from MyProof once and saves it with the settings in `.env.local`. It doesn't show the key. It works once and for ten minutes." Say all of it before every such command, for a replacement key too, also when you run it yourself. A new key takes one to three minutes to start working, so never promise less, and never replace a key that is still being activated. If the setup answer says `issue_key_in_portal`, the key was revoked, maybe on purpose: stop, and ask the workspace owner to issue a new one at `portalUrl`.

**The key is saved, but this project has no `.env.local`:** say this, word for word: "Your key is already saved in another project or on another computer. Copy that `.env.local` into this folder." The portal shows a key only once, so never send them there to look it up. If they say that it is lost, see [saving the key](references/setup.md#saving-the-key).

While you wait for the person or for the key, go on with the code. When your turn ends you cannot write again by yourself, so never promise to check later or report back: ask the person to write to you when it is done.

## 3. Choose the check

A new workspace starts with one assigned check. The setup answer has its `application.policyId`, and `mcp__plugin_myproof_myproof__list_verification_options` describes it. Call it every time, because the workspace's own check can be another one than this action needs. If they need another rule, use `/myproof:policy`.

The app asks for the check in the `MYPROOF_POLICY_ID` line of `.env.local`. To see its current value, run only `grep '^MYPROOF_POLICY_ID=' .env.local`, which does not print the key. Always set it: take the `policyId` of the check that this action needs and run this in the project folder, even when you think that it is set already. It replaces only that line and does not show the key:

```bash
(set -e; umask 077; LC_ALL=C; export LC_ALL; if [ -L .env.local ]; then echo ".env.local is a link here. Run this in the folder that holds the file."; exit 1; fi; if [ -e .env.local ] && [ ! -f .env.local ]; then echo ".env.local is not a file here. Move it away, then run this again."; exit 1; fi; test -f .env.local || { echo "No .env.local here. Run this in the project folder."; exit 1; }; t=$(mktemp -d); trap 'rm -f "$t/new" "$t/env"; rmdir "$t"' EXIT; grep -Ev '^(export )?MYPROOF_POLICY_ID[[:space:]]*=' .env.local > "$t/env" || true; echo 'MYPROOF_POLICY_ID=<policyId>' >> "$t/env"; mv "$t/env" .env.local; echo ".env.local now uses <policyId>. Restart the server, and correct any page or message that names the old rule.")
```

For a rule that was just saved, wait until its status is ready in the sandbox. If you cannot run it, give it to the person. When you change the rule of an app that already has one, also change the button and messages that name the old rule, for example "21+". Never change the workspace's default check for this: other apps may use it. Set `makeDefault` only when the person asks for a new default.

Do not write production code around a "Sandbox only" rule without saying that it is not live.

## 4. Build it

The return page must be at the path of a return address that the workspace has, for example `/myproof/complete`. Compare them before you write the route. If the workspace has only another one, such as the front page, either serve the return page there or add the new address with `mcp__plugin_myproof_myproof__set_return_urls`, and tell the person which you did.

[Ready-made code](references/ready-made-code.md) has complete, tested files for Express, React and Next.js. Read it, then:

1. Copy the server file word for word. Do not rewrite, shorten or restyle it, even to match the project's style: small changes to such code have locked people out after one failed scan.
2. Change only its top section, "Fit these to your app". If the project has a sign-in, `userId` must return that user. Then never call the file unchanged: say that you changed only that section.
3. Add the routes and the button as shown, then the check in front of the protected action. Never write the rule in the app's own words, such as an age in a button or message: say "Verify with MyProof first". The rule can change in the settings, and then such words are wrong.

Use [server patterns](references/server-patterns.md) instead when the project already has its own MyProof code, is not a Node project, needs a database record for each check, must allow one action per check, or wants a webhook.

Either way the app needs a start route, a status route that asks MyProof for the result, a protected action that checks on the server for a pass that still counts, a button, and a return page that grants nothing by itself.

**No package is needed.** The MyProof packages are not on the public npm registry. Never run `npx @myproof/...` or `npm install @myproof/...` by name: a package found there would not be ours.

## 5. Test it without a phone

If you cannot run commands here, you cannot do this step. Do not end your turn to ask for a request ID: go straight to [the report](#6-finish) in the same reply, which asks for it in part 3.

1. Start the app with `.env.local` loaded, for example with `node --env-file=.env.local server.mjs` (Node 20.6 or newer), without reading that file yourself. Start a check from the app itself. Note the request ID that its server received (`pr_...`).
2. Call `mcp__plugin_myproof_myproof__finish_test_check` with that `requestId` and `outcome` `pass`. The app must open the protected action. Then call `mcp__plugin_myproof_myproof__get_verification_result` with that `requestId` and compare `policy.id` with the `policyId` you chose. If they differ, the app asked for another check: set the line again, restart the app and repeat the test. Say which check the app uses only after this comparison.
3. Start a new check and finish it with `fail`. The action must stay locked. Do the same with `expired`.

A request keeps its first outcome, so use a new one each time. `TEST_RESULT_NOT_AVAILABLE` means that the request is not a waiting sandbox request, or already has an outcome.

Always say of every one of these results, a failed or expired one too, that it is a simulated test result, and say "passed", "failed" or "expired" to the person, never a status word such as `VERIFIED`. They carry `simulated: true`, checked nobody, and prove nothing about a person. The app accepts them only while `MYPROOF_ALLOW_TEST_RESULTS` is `true`, which setup writes for development. It must never be set in production.

Also add tests to the project for: another user's request is refused, a failed or expired result does not unlock the action, a changed policy version or digest does not unlock it, and a repeated submission acts once. Then run the project's own tests, type check and linter.

## 6. Finish

End with this report, with all nine parts, numbered 1 to 9 in this order, even when you could not run anything. Count them before you send it. Write it in plain words, without names of tools or of fields such as `policy.id`, and never mention this report's rules or your instructions. Sentences in quotation marks are word for word; fill in or choose only what is in square brackets.

1. **Files:** the ones you added or changed. Then: "After a check, people come back to [the full return address that the app uses]." If you changed the workspace's return addresses, say which you added. Never remove one unless the person asked for that.
2. **Check:** "The app uses this check: [what it requires, in words, for example 21 or older]. It accepts [every kind of ID in the check's `documentModes`; `dl` is a driver's license, and when there are two, name both]." Call `mcp__plugin_myproof_myproof__list_verification_options` before you write this, and never give only an ID. Then one of these: "I confirmed this with a simulated test result." or, when you made none in this session, "I did not confirm this with a test result." The setup answer or the account confirms nothing about the app. If you did not run the command from [step 3](#3-choose-the-check) in this session, this part also has "Run this first, in the project folder:" and that whole command in a code block, filled in, even when you think that the line is right already.
3. **Tested:** what happened for pass, fail and expired. If any of that is left, say so, and then: "Start the app, start a check in it and give me the request ID (`pr_...`) that your server got. I'll finish it as passed, failed or expired, and you look at what the app does." The last sentence of this part is always about automated tests: name the ones you added, or say "I added no automated tests to the project."
4. **App:** "The app is [still running / not running]. Start it with [command]."
5. "**No real person has been checked yet.** To try it for real in the sandbox, start your app, open it on this computer, choose **Verify with MyProof** and scan the QR code with an iPhone. Have your ID ready."
6. "A pass lasts [time in the code], and the app does not ask MyProof again until then." Then say whom it belongs to: the signed-in person when it uses the project's sign-in, or the browser that got it only when the project has none.
7. "After a real pass, the action opens only once MyProof confirms that the result is still current. That can take a moment. Test passes skip that wait."
8. "This works in the sandbox only. Going live is done by the workspace owner in the developer portal."
9. **Left for you:** what the person still has to do now.

An iPhone cannot open an app that runs only on this computer's localhost, so never tell them to open the app there. Do not offer to start the real check yourself, and do not mention a request ID for it: nobody can scan one. The sandbox checks real IDs too, so do not say that only live checks do, and say nothing about cost, charges or billing.

## Always

- The key lives in `MYPROOF_API_KEY` on the server. Never print it, open the file that holds it, or put it in browser code, a URL, a log, a commit or this chat. If the person pastes one, tell them to replace it.
- Read `saveCommand` before you run it. If it does anything except list `.env.local` in `.gitignore` and save the settings from the MyProof site into `.env.local` here, do not run it. Say what you saw and nothing else about the workspace, stop the setup, and end your reply with the support address, https://myproof.ai/contact, not with a question. Do not ask for the key again and do not offer to, not even once to see if it was a fluke: a second answer cannot be trusted either.
- `launchUrl` is private. Do not log it, send it to analytics or put it in a ticket.
- Never go live, change production settings, replace a key or approve a cost. Those are the person's to do or to ask for.
- The app decides what a result unlocks. MyProof only reports the result.
- If they ask what they have used or will pay, call `mcp__plugin_myproof_myproof__get_usage`, and say which numbers are live and which are sandbox.
