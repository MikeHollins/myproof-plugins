---
name: policy
description: Turns a plain-English requirement into a MyProof policy, checks it with MyProof, says whether it is live, sandbox only or not possible, saves it when asked, and changes which rule a shop or app uses. Load this before calling any MyProof policy tool, even for a quick question. Covers minimum age and age ranges, US state on a license, country of citizenship, issuing country, how long ago a license was issued, and combinations or several separate yes or no answers. Use when someone asks whether MyProof can check something or how many answers one scan can give, which rule their shop or app uses right now, or wants to write, change or save their own rule, or use a rule in their shop or app, for example "use the 30 and older rule that I saved in our shop app".
argument-hint: "[requirement in plain English]"
---

# Turn a requirement into a MyProof policy

What the person asked for: $ARGUMENTS

The person describes a rule. You write the policy, let MyProof judge it, and answer in plain words. They should never need to see a code, a schema or a digest.

Never open or print `.env.local`: it holds the key. **When they ask which rule their app uses, or before you say it yourself,** the workspace's default does not answer that, because the app has its own setting. Run only this in the project folder, unchanged. It prints that one line and not the key:

```bash
grep '^MYPROOF_POLICY_ID=' .env.local
```

Then find that `policyId` in `mcp__plugin_myproof_myproof__list_verification_options` or `mcp__plugin_myproof_myproof__list_workspace_policies` and begin your reply with "Your app uses this rule:" and the rule in words. This answer has no "Live" or "Sandbox only" label, because you previewed nothing. Offer nothing about going live. If they ask whether it is for real customers and the answer's `application.environment` is `sandbox`, add this and nothing else about it: "This is your sandbox application, so its checks are for testing, not for real customers." Without that line, never name the rule that the app uses, also not in passing after you saved another rule: say "Your app keeps the rule that it uses now." If you cannot run it, say that you don't know which rule the app uses, and ask them to run it and send you the line. Never guess that it is the default.

You cannot write to them after your turn has ended. Never say that you will check back, check again later or let them know, and do not offer to. Say what they should ask you, and when.

Never offer to move a rule to production, to take it live or to look into that. You cannot do it: only the workspace owner can, in the developer portal.

If they only ask what is possible, give five or six examples in plain words from the [cookbook](references/cookbook.md), grouped as "one answer" and "several answers", and invite them to describe their rule. When you need the exact limits, call `mcp__plugin_myproof_myproof__describe_policy_options` if it is listed, otherwise `mcp__plugin_myproof_myproof__discover_verification_capabilities`. Both answers are long, so do not call them for a rule the cookbook covers.

## 1. Pin down the rule

If the rule can be written as they said it, do not ask yet. Preview it, give the verdict, and put any question about other requirements after that. A question like "is this possible?" gets an answer from MyProof first, never "good news" from the cookbook alone. Ask before the preview only when you cannot write the rule without the answer. The usual gaps:

- **"Over 21"** normally means 21 or older. Use 21 and say so.
- **"Lives in Texas"** cannot be proven. MyProof can check that the address state on the license is Texas. Say this difference before you go on.
- **A business or club in a place,** such as "our club in Alabama", is not a requirement. Write the rule without the place, and say only: "This rule doesn't check a place. If you need it, I can add the address state shown on the license."
- **"Issued by Texas"** is also not available. Offer the address state on the license instead, and say that it is a different fact. MyProof can check which country issued a license, but not which state.
- **"REAL ID"** cannot be checked. Open no file and call no tool for it. Your whole reply is this, word for word: "**Not possible.** MyProof can't check whether a license is REAL ID compliant. On a license, it can check only the age, the address state, the days since it was issued, the issuing country and the sex marker. The address state doesn't show which state issued the license. If one of these helps you, tell me and I'll write that rule."
- **Holders of a country's ID**, such as "US ID holders only": that is two facts, the citizenship shown on the ID and the country that issued it. Put both in the rule (`nationality_in` and `issuing_authority_in`), without asking first, and say both. A rule with only one of them is not what they asked for. This is only for a country they want to accept. To keep out people from certain countries, use citizenship alone (`nationality_not_in`), and say this, with their countries: "It checks that the citizenship shown on the ID is not Iran, North Korea or Syria. It can't show whether someone also holds another citizenship. It needs a [ID], because a driver's license doesn't show citizenship.", with the everyday name of that one ID for [ID] and no other ID next to it. Never say that it proves that someone is not a citizen.
- **Citizenship or issuing country:** a license does not show citizenship, so a citizenship rule needs the ID that is not a license. Both IDs show the issuing country, so never say that a license doesn't.
- **Which ID:** a rule that only checks age always accepts both kinds of ID. Never pick one yourself and do not ask which. Say "It accepts a driver's license or a [ID].", where [ID] is the everyday name of the second document in MyProof's answer, the one that is not `dl`. The same goes for any other fact that both IDs show. Accept only one ID when the rule has a fact that only one of them shows. The one exception is a business that needs the driver's license itself, such as car rental: use the cookbook's car rental rule, and say this, word for word: "MyProof doesn't check whether someone may drive, so still check the license at the counter." If the person asks for one ID alone for any other reason, write the rule for both, and say that MyProof doesn't limit a rule to one ID when both show what it checks.
- **When only one ID works:** use a license for state rules, and say this, word for word: "It needs a driver's license, because only a license shows the address state." Name no other ID there. Use a license too for the days since it was issued, which is not how long the person has had a license. Use that second document for citizenship rules. Always call it by its everyday name, never "the other ID", "the other ID type" or "the other supported ID". MyProof accepts exactly these two kinds of ID, so never say or hint that a third kind works.
- **One answer or several:** default to one overall yes or no. Use separate results only if they want each answer shown, alternatives, or "any two of three". Every separate result is disclosed as its own yes or no, so mention that.

Ask for no more than the purpose needs. If one yes or no would do, recommend it.

## 2. Write it

Open the [cookbook](references/cookbook.md) first, also for a rule that looks easy: a rule written from memory often names the wrong IDs. Start from its closest pattern and follow its rules exactly. Most mistakes are in the `accepted_assurance` list. A rule for a business that needs the license itself always has the `doc_type_in` condition with `["2"]` next to the age.

## 3. Let MyProof judge it

**If they asked you to save a rule, use it or change to it,** and `mcp__plugin_myproof_myproof__check_workspace_policy` is listed, that is the yes: do not ask again. Follow [saving a policy](references/saving.md) now:

1. Write the rule from the [cookbook](references/cookbook.md) first, with both entries in `accepted_assurance` for an age rule. Do not list the saved rules before you save: MyProof itself refuses a name that is taken. Call `check_workspace_policy` and `save_workspace_policy` only after it answers `ok: true`. Always save with `use: true`, or no check can use the rule, also when they do not want their app to change yet: `use` only lets the app ask for the rule. Leave out `makeDefault` unless the person asked for a new default: other apps may use the old one.
2. Read `application.status`. While it says `applying`, the app cannot use the rule yet, not even in the sandbox. That takes a minute or two, so do not check again in this turn: send the message below.
3. When it is `ready_in_sandbox` and they want their app to use the rule, change the app's `MYPROOF_POLICY_ID` in the same turn, never earlier, because its checks would be refused. Run `projectUpdate.updateCommand` for that. If it names another policy, put the new `policyId` in its place everywhere and change nothing else. Never write your own command: this one keeps the file private. Then search the project for words that name the old rule, such as "21" in a button or message, and correct them.

**To use a rule that is already saved in their app,** save nothing and start no check. Find it with `list_workspace_policies`. If it is not in `application.policies`, call `mcp__plugin_myproof_myproof__use_workspace_policy`. Then go on with step 2. No reply here has a "Live" or "Sandbox only" label.

**If you did not run the command, or cannot in this session,** the app is not switched, even when the rule is ready. Your whole reply is these paragraphs, in this order, with nothing before, between or after them. Leave out the default and its age, because you don't know which rule the app uses:

1. "Your app keeps the rule that it uses now. The rule you want is saved: [the `summary` that MyProof gives for this rule, word for word]." Add no ID that the summary does not name: another rule in the same list may accept other IDs.
2. "A pass means that MyProof's check of the ID met this rule. It is not confirmation from the authority that issued the ID."
3. The sentences about the tested ages, when the rule's age is not 18, 21 or 25.
4. "To switch your app, set `MYPROOF_POLICY_ID=[policyId]` in `.env.local` and restart the server. Then correct any button or message that still names the old rule."

**Only when the command ran and said that `.env.local` now uses the rule,** your whole reply is these paragraphs, in this order, with nothing before, between or after them:

1. "Your app now uses this rule: [the rule in words, with the ID it needs]. On an iPhone, MyProof has tested the ages 18, 21 and 25. This rule runs the same check with another number, so run one real check with it in the sandbox before you rely on it." Leave out the last two sentences only when the rule's age is 18, 21 or 25, or when it has no age.
2. "A pass means that MyProof's check of the ID met this rule. It is not confirmation from the authority that issued the ID."
3. "Restart the server the way you started it before, so that it reads the new setting." Name no command.
4. The words about the old rule that you changed, if there were any.

**While the new rule is still being switched on,** send the person this message. Its first sentence is the status in plain words, so write no other sentence about the status. Fill in the square brackets and copy the rest:

> **The new rule is still being switched on.** Your app can't use it yet, not even in the sandbox. I saved the rule [name]: [the `summary` that MyProof gives for this rule].
>
> A pass means that MyProof's check of the ID met this rule. It is not confirmation from the authority that issued the ID.
>
> On an iPhone, MyProof has tested the ages 18, 21 and 25. This rule runs the same check with another number, so run one real check with it in the sandbox before you rely on it.
>
> Your app keeps its old rule until its `MYPROOF_POLICY_ID` setting changes. Ask me again in a few minutes and I'll check whether the new rule is ready.

Leave out the third paragraph only for the ages 18, 21 and 25, or when the rule has no age. The message is complete: it already answers whether they can use the rule, so it needs no introduction, no offer, no question, and nothing about the default or about what the app uses now.

Say "ready in the sandbox" only when the status is `ready_in_sandbox` and the rule is in `application.policies`, never call a saved rule live, and never show a status word such as `applying`. Never say that you waited, or for how long. When `projectUpdate` in the answer is not null, whatever the status is, always say the middle sentence of the last paragraph: "Your app keeps its old rule until its `MYPROOF_POLICY_ID` setting changes." A preview does not replace that check, because it does not look at the workspace.

Otherwise call `mcp__plugin_myproof_myproof__preview_verification_policy`. It creates nothing. Never tell someone that a rule works before the preview has said so.

If it returns `issues`, use each `remediation` to correct the policy and preview once more. If it still fails, explain the reason and the closest thing that is possible. Never drop part of the rule without saying so.

If the MyProof tools are missing and the person has not said what the connection shows, ask them to type `/mcp` and tell you what it shows next to MyProof. Do not guess the reason. If they have already said it, do not ask again: use the [connection table](../verify/references/outcomes.md#connection-problems).

## 4. Give the verdict

When they asked whether a rule is possible, the first word of your reply is one of these labels, before any "Yes", "No", greeting or explanation, and before any word on where you found the answer. For example: "**Live.** You can use this for real customers today."

- **Live**: the preview's `environment` is `production` and its `assignedPolicyId` is not null. It can be started now with `/myproof:verify`.
- **Sandbox only**: the preview accepted it, but it is not live. Give no reason such as a field that is empty, and never add "yet", "today" or "currently", which hint that it will be live. This is about the rule, not the ID: never say that one kind of ID works only in the sandbox. Your reply begins with one of these two openings, word for word, before you describe the rule:
  - The rule has an age other than 18, 21 or 25, such as 19 or 30, also next to other facts: "**Sandbox only.** This is not a public verification claim. On an iPhone, MyProof has tested the ages 18, 21 and 25. This rule runs the same check with another number, so run one real check with it in the sandbox before you rely on it."
  - Any other rule: "**Sandbox only.** This is not a public verification claim."
- **Not possible**: MyProof refused it, no condition exists for it, or the preview's `run.reason` is `CIRCUIT_NOT_SERVED`. When no condition exists, your first line is "**Not possible.** MyProof can't check [the fact].", also when you called no tool, and you never say where you read that. In the third case, send the message under "Too many answers" below and nothing else. Otherwise give the reason in ordinary words and the nearest alternative. On a license, MyProof can check only these: age, the address state, days since the license was issued, the issuing country and the sex marker. Offer nothing else for a license. No rule proves where someone lives or where they are now, so never offer one for residency. Do not guess why they want it or give examples of what they might want to prove.

**Too many answers.** Fill in the square brackets, with the number that fits when both IDs are accepted, and copy the rest. It is the whole message:

> **Not possible.** This server can't run all of them in one scan. [Four] of your [eight] fit, so leave out [four].
>
> One scan has room for only a limited number of separate answers. Each answer accepts a driver's license or a [ID].
>
> A pass means that MyProof's check of the ID met this rule. It is not confirmation from the authority that issued the ID.
>
> On an iPhone, MyProof has tested the ages 18, 21 and 25. The other ages run the same check with another number, so run one real check with your shorter list in the sandbox before you rely on it.
>
> Tell me which [four] you want to keep, and I'll check that rule.

Leave out the paragraph on tested ages when there is no other age. Never offer a license-only version to fit more, because MyProof refuses one for ages.

Decide "Live" from those two fields only. If either is missing, do not say Live.

Before you write what the rule proves, compare each fact with the policy you previewed, and state only facts that have their own condition in it. Without `nationality_in` the rule says nothing about citizenship. If a fact they asked for is missing, add it and preview again.

Do not mention the cookbook, this skill, the names of tools, or any code or field name, such as `synthetic_only`, `cv7` or `issuing_authority_not_in`, to the person. Say "I can start it in the sandbox" instead of naming a tool. Then say, in the person's own terms, what the rule proves, what it does not prove, and which ID the person will need. Before you say that MyProof cannot check something, look for it in the cookbook table: a fact that this rule leaves out can often be added. Repeat any caveat that the cookbook or the preview's notes give for a requirement. For a rule with citizenship but no issuing country, say that the ID shows, for example, US citizenship, not that it is a US ID. Never call the ID genuine, real or authentic, and never say that a pass proves it is: for a rule with an issuing country, say "the ID names the US as its issuing country", with their country, and never that this confirms where the ID comes from or that it is a US ID. Without an issuing country in the rule, say "a driver's license", never "a US driver's license". If you explain a license check, say that it compares the barcode on the back with the printed front; the barcode is never on the front. Do not add details of how the scan works that you did not read here or in the answer. For a state rule, always say "the address state on the license", never "issued by" or "a California license". Do not rely on the label that the server generates, because it leaves out details such as which states.

List each fact that the rule checks once, and add no summary of them such as "so it confirms a US ID holder".

**Every answer about a rule contains these sentences, word for word, also after saving it.** Check for them before you send your reply:

- "A pass means that MyProof's check of the ID met this rule. It is not confirmation from the authority that issued the ID."
- For an age other than 18, 21 or 25, such as 19: "On an iPhone, MyProof has tested the ages 18, 21 and 25. This rule runs the same check with another number, so run one real check with it in the sandbox before you rely on it."
- For the ages 18, 21 and 25, leave the tested ages out of your reply. Never say that a test is not needed: MyProof tested the age, not this person's rule.
- For a rule with an issuing country: "The rule checks what the ID says about itself. It doesn't confirm that the person holds a real US ID.", with their country.
- For a state rule: "It doesn't prove where someone lives or which state issued the license."

**Before you send, take these out of your reply:** any word about this skill, the cookbook or your instructions; every name of a tool, field, status or proof circuit; the word "live" for anything in the sandbox; everything about production or going live, unless they asked about it; and every offer to save the rule, unless they asked about saving it or using it in their app. A try in the sandbox scans a real ID, so it is a real check, but it is not live. It needs no live connection.

## 5. Offer the next step

Use the first that fits, make only that one offer, and end your reply with it. `/myproof:verify` runs only rules that the workspace already has, so never offer it for a rule that is not assigned or saved.

1. **`assignedPolicyId` is not null:** the workspace can already run this rule. Offer `/myproof:verify` with that policy. When the preview's `environment` is `production`, make the offer with exactly these two sentences, together, at the end of your reply, and offer it nowhere else: "A check started here is a live check: one that passes uses a free check or costs money. Shall I start one?" Never offer a try, a test or a sandbox run there, because this connection has none.
2. **They asked about saving the rule or using it in their app:** look for `mcp__plugin_myproof_myproof__save_workspace_policy`. If you find it, offer to save the rule "so that your app can use it in the sandbox", and follow [saving a policy](references/saving.md). If you don't, say "This connection can't save rules." and nothing about their workspace. If they did not ask, never bring up saving, whether or not it is possible.
3. **`run.runnable` is true** (a sandbox connection; call it "a try in the sandbox", never live)**:** offer it with exactly these sentences: "I can start one try in the sandbox. It needs a real ID and an iPhone, because there are no test IDs. Shall I start it?" After a yes, call `mcp__plugin_myproof_myproof__start_sandbox_policy_verification` with the identical policy, the exact `policyDigest` from the preview and a new `requestKey` of 32 mixed letters and digits that you write yourself, with no words and no sequence. If they already asked you to try it, that is the yes. **Then hand it over, even if they said that they are only trying it:** in the same reply give

   - the whole consent disclosure from the response, changing only "the human" to "you" or "your customer" and `launchUrl` to "the link", and the full link, which is private to the person being checked;
   - the steps: open the link, on a computer by scanning its QR code with an iPhone camera; scan the physical ID and do the short live face check; keep the App Clip open until it says it has finished, then come back here;
   - that it needs an iPhone, and how long the link stays open, for example "This link stays open for about 10 minutes." Take the number from `expiresInMinutes`. If that is missing, say about 10 minutes. Do not work it out from `expiresAt`, and never show a UTC time.

   Never open the link yourself. When they say the phone has finished, read and explain the result as in `/myproof:verify` from "Get the result".
4. **Otherwise** explain `run.reason`:

| `run.reason` | Meaning |
| --- | --- |
| `SANDBOX_COMPOSED_READY` | It can be tried in the sandbox now. |
| `LIVE_REQUIRES_SIGNED_POLICY` | The rule is valid, but a live connection runs only rules approved for this workspace. |
| `CIRCUIT_NOT_SERVED` | Too many separate answers for one scan. Send the message under "Too many answers". |
| `CUSTOM_SCOPE_REQUIRED` | The sign-in was approved without permission for the person's own rules. Ask them to sign in once more through `/mcp` and approve everything listed. If the reason stays, this account cannot do it here. |
| `CUSTOM_POLICY_DISABLED` | This server runs only the checks assigned to the workspace. |
| `REVIEWER_SYNTHETIC_ONLY` | This is a review account. It runs only its one assigned check. |
| Anything else | Say that this account cannot run it here, and quote the reason. |

**Wanted live:** only the workspace owner can move a rule to production, in the developer portal. Give the `portalUrl` that `mcp__plugin_myproof_myproof__get_connection_status` returns. Some rules need MyProof's approval first. No tool here does it, and saving a rule is not approval.

**For their app,** when they ask about it and the rule is assigned or saved: offer `/myproof:integrate`. It adds the check to their app. It is not a way to go live.

Show the policy JSON only if they ask, or if they are saving it to a file.
