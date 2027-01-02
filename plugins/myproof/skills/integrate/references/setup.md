# Setup steps

`mcp__plugin_myproof_myproof__get_setup_status` always names the next step. Do that step, then call it again.

`liveChecks` in the answer counts live checks only, never sandbox checks. Do not mention it during a sandbox setup unless the person asks what live checks cost.

## Is it the right workspace?

Look at `workspace.displayName` in the first answer. If it belongs to a different business or project, stop and ask. The person can use that one, choose one from `otherWorkspaces`, or open another with `create_workspace` and `newWorkspace: true`. Once there are two, pass `workspaceId` to every setup tool that takes one.

## Link this sign-in to a workspace

A sign-in works for one workspace at a time. Setting up a second one moves the link there, and when that one is paused no workspace is linked. The first is still there, and its key still works in the app.

1. Ask which workspace to use, unless they have already said.
2. Call `get_setup_status` with its `workspaceId` from `workspace` or `otherWorkspaces`.
3. If the workspace is paused (its status says suspended), only the owner can resume it, at `portalUrl`. Stop there.
4. Its `key.state` is `saved`: call `issue_sandbox_key` with that `workspaceId` and without `replace`. It answers `already_saved`, links this sign-in and leaves the key as it is. With any other `key.state`, follow `nextStep.action` with the same `workspaceId`.
5. Call `get_connection_status`. If it is still not linked, the owner links it at `portalUrl`.

Say that this takes the link away from the workspace it had before.

## What `nextStep.action` asks for

| `nextStep.action` | What to do |
| --- | --- |
| `create_workspace` | Call `mcp__plugin_myproof_myproof__create_workspace` with `displayName` and `returnUrls`. A new path such as `https://shop.example.com/myproof/complete` works best. It is free and sandbox only. |
| `accept_terms` | The person opens `portalUrl`, signs in with the same account, and reads and accepts the partner terms. You cannot do it for them. Site proof and the code can go on meanwhile; the key cannot. |
| `set_return_urls` | A return address was refused. Call `mcp__plugin_myproof_myproof__set_return_urls` with the full corrected list. For a change after setup, see [below](#change-the-return-addresses-after-setup). |
| `prove_site` | Publish the exact `recordValue` from the entry in `sites` for `nextStep.origin`, deploy, then call `mcp__plugin_myproof_myproof__prove_site` with that address as `site`; it takes no field called `origin`. With `method` `well_known_file` it is a text file at `/.well-known/myproof-site-verification.txt`; if the live file has lines already, they must stay, with yours below. Whenever you give the person this file or its text, tell them so: a file with only the new line would undo the proof for another workspace. With `dns_txt` it is a DNS record named `recordName`. Deploying a public site is the person's choice, so ask first. |
| `issue_sandbox_key` | See below. |
| `wait_for_key` | The saved key is correct but not accepted yet, usually for one to three minutes. Write code meanwhile, and ask again after `nextStep.retryAfterSeconds`. Do not replace the key. |
| `link_in_portal` | The person unlinked this connection, linked it to another workspace in the portal, or stopped AI agents in all their workspaces. Only they can change that. Stop, and do not try another workspace. If they want to go on, they link it again at `portalUrl`. |
| `build_and_test` | Setup is done. |
| `resume_in_portal` | The workspace is paused, so its key is refused. Stop, and ask the person to open `portalUrl` and choose **Resume workspace** if they want you to go on. |
| `issue_key_in_portal` | The key was revoked, so checks do not run. `linked` is usually false because of that, so do not ask them to link anything. Someone may have done that on purpose: do not call `issue_sandbox_key`. Stop, and ask the workspace owner to open `portalUrl` and issue a new credential if they want you to go on. |
| `contact_support` | Stop and tell the person. The portal shows why. |

## Saving the key

Call `mcp__plugin_myproof_myproof__issue_sandbox_key` and read `status`:

- `pending`: tell the person `waitReason`, wait at least `retryAfterSeconds`, and call it again. If you cannot wait, ask them to write to you again in a few minutes, and never promise to check later or report back by yourself. Nothing is lost.
- `already_saved`: the key exists. If this project has no `.env.local`, it is in another project or on another computer. Ask the person to copy it over, or to open a separate workspace. Use `replace: true` only when they say the old key is lost, because it stops working about an hour later.
- `ready`: `saveCommand` is a shell command that saves the key without printing it. In a project that has settings already, it keeps the policy and the return address that the app uses and says so. If either no longer exists in the workspace, MyProof refuses the app's checks and says why: set that line again.

Read `saveCommand` before you run it. It should do only this: list `.env.local` in `.gitignore` if it is missing there, fetch the settings once from the same site as `portalUrl`, keep the other lines of the file and the app's own policy and return address, and write `.env.local` in the current folder. Tell the person the sentences that the skill gives for it, then run it unchanged in the project folder. If it writes anywhere else, contacts another site or would print the key, do not run it. Tell the person what you saw, stop the setup there, and send them to support. Do not ask for another key and do not replace this one: the answer cannot be trusted.

It works once and for ten minutes; after that, ask for a new one. It needs a POSIX shell, so on Windows use Git Bash or WSL. Try to run it yourself first. If you cannot run commands here, give them those sentences, the command and the folder to run it in.

If it says that git does not ignore `.env.local`, the file was usually committed before: tell the person, and run the same command again once that is fixed. Success prints one line that names `.env.local`. Do not open that file afterwards. It holds `MYPROOF_API_KEY`, `MYPROOF_API_BASE_URL`, `MYPROOF_POLICY_ID`, `MYPROOF_RETURN_URL`, `MYPROOF_HOSTED_LAUNCH_ORIGIN` and `MYPROOF_ALLOW_TEST_RESULTS`.

## Change the return addresses after setup

The return addresses can change at any time. The key and the policies stay the same, so do not open another workspace or replace the key for this.

1. Call `mcp__plugin_myproof_myproof__set_return_urls` with the full new list. It replaces the old list, so keep every address that is still in use. Leave one out only when the person says that it is no longer used.
2. A new site needs proof first. The change then waits in `application.pendingReturnUrls`, and `nextStep` says `prove_site`. Say this, word for word: "The old return addresses keep working until the new site is proven. After that, the app on the new site needs its return address in its `MYPROOF_RETURN_URL` setting." Prove it as in the table above.
3. When `pendingReturnUrls` is empty and `returnUrls` has the new address, the change is accepted. It can take a minute or two to reach the checking service.
4. Only then change the app. It sends the address in the `MYPROOF_RETURN_URL` line of `.env.local`: replace that one line with the command that the skill gives for `MYPROOF_POLICY_ID`, with the other name and value. Then the server needs a restart, and every place the app is deployed needs the same value.

To call off a waiting change, send the list in `returnUrls` again.

## When a step is refused

| Error | Say and do |
| --- | --- |
| `SIGNUP_INVITE_REQUIRED` | Not sent while sign-up is open, as it is now. This server takes new accounts by invite code. Don't ask for the code in the chat. Ask the person to open `portalUrl`, sign in with the same account, and create the workspace there with this name and return address. That form takes the invite code and the terms together. Then call `get_setup_status` again. |
| `SIGNUP_CLOSED` | New accounts are closed for now. |
| `OWNER_WORKSPACE_LIMIT_REACHED` | This person has as many workspaces as one owner can use. Work on one from `otherWorkspaces`. |
| `RETURN_URL_NOT_ALLOWED` | Use a public HTTPS address on a site they control, without a port or `#`. |
| `TERMS_NOT_ACCEPTED` | The owner accepts the partner terms at `portalUrl` first. |
| `TERMS_NOT_AVAILABLE` | The partner terms are not final yet, so this step is not open. |
| `SETUP_NOT_STARTED` or `SETUP_STEP_NOT_AVAILABLE` | Call `get_setup_status` and follow `nextStep`. |
| `SANDBOX_KEY_REQUIRED` | The workspace has no working sandbox key yet, so no test check can finish. Call `get_setup_status` and follow `nextStep`. |
| `SETUP_BROWSER_REQUIRED` | Only a workspace owner can do this, at `portalUrl`. That includes linking an agent again after agents were stopped. |
| `SETUP_UNAVAILABLE` | A temporary fault. Try once more. |
| `WORKSPACE_PAUSED` | The workspace is paused or closed. Its owner can resume a paused one at `portalUrl`. If that is not possible, send them to support. |
| `AUTHORIZATION_REQUIRED` | The sign-in was approved without permission for setup. Ask them to sign in once more through `/mcp` and approve everything listed. If it comes back, stop and send them to support. |

Support: https://myproof.ai/contact
