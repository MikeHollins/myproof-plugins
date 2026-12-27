# Saving a policy to the workspace

These tools change the sandbox application only. Production stays as it is.

## Save it

1. Call `mcp__plugin_myproof_myproof__check_workspace_policy` with the policy. If `ok` is false, each entry in `issues` has a `message` and a `fix`. Correct it and check again.
2. Show the person the `summary` in plain words, with any `warnings`, and the name you suggest. If they already asked you to save it, go on. Otherwise ask.
3. Call `mcp__plugin_myproof_myproof__save_workspace_policy` with the `policy`, a short `name` and `use: true`. For new rules on a saved policy, give its `id` from `mcp__plugin_myproof_myproof__list_workspace_policies` instead of a name. Set `makeDefault: true` only if they want this rule as the application's default.

A saved policy gives one overall yes or no. A rule with several separate results cannot be saved. Offer one combined answer instead.

To use a policy that is already saved, call `mcp__plugin_myproof_myproof__use_workspace_policy` with its `id`.

After saving, the reply still has the sentences that the skill lists for every answer about a rule: what a pass means and, for an age other than 18, 21 or 25, which ages were tested.

## Has it taken effect?

Saving is immediate, but the change can take a minute or two to reach the checking service. Read `application.status` in the answer:

| `application.status` | Meaning | What to do |
| --- | --- | --- |
| `ready_in_sandbox` | When the policy is in `application.policies`, new sandbox checks can use it now. When it is not there, no check can use it: call `use_workspace_policy` and read the status again. Say "ready in the sandbox", never "live": people read that as production. | Offer `/myproof:verify` with the saved `policy.policyId`. |
| `applying` | On its way. | Send the message from the skill that begins with "The new rule is still being switched on." Do not say how long it takes, and do not offer to check again later by yourself. Never say that you waited, or for how long. Do not save it again. |
| `waiting_for_key` | It takes effect with the workspace's first sandbox key. | Offer `/myproof:integrate`, which sets up the key. |
| `not_chosen` | It is saved, but the application does not use it. | Call `use_workspace_policy` if they want it used. |

Never start a check with the new policy before the status is `ready_in_sandbox`.

## If an app already uses MyProof

When `projectUpdate` is not null, the app keeps asking for its old rule until its own setting changes. Before that, say it like this: "Once the rule is ready in the sandbox, your app keeps its old rule until its `MYPROOF_POLICY_ID` setting changes." After the status is `ready_in_sandbox`, explain that `projectUpdate.updateCommand` changes the `MYPROOF_POLICY_ID` line in `.env.local`. Run it in the project folder if it does only that. Do not run it earlier: the app's checks would be refused. Then the server needs a restart, and every place the app is deployed needs the same value.

## If the check finds a problem

An issue with the code `bytecode_limit` means that the rule is too large for some app versions that MyProof supports. Say that in plain words and follow its `fix`: make the rule shorter, and say which part you leave out.

## If saving is refused

| Error | Say and do |
| --- | --- |
| `POLICY_NOT_PROVABLE` | The rule asks for something the proof cannot show. Use the `issues`. |
| `POLICY_NAME_TAKEN` | Another policy has this name. Suggest a different one. |
| `POLICY_NAME_INVALID` | Use a short plain name of up to 80 characters. |
| `POLICY_DUPLICATE` | The workspace already has a policy with exactly these rules, and nothing new was saved. That does not mean that the person's app uses it. Name the policy from `list_workspace_policies` that has them, and use that one. |
| `POLICY_RETIRED` or `POLICY_NOT_FOUND` | That policy cannot be used. List the saved policies again. |
| `POLICY_REPLACES_ASSIGNED` | MyProof assigned the current policy. An owner must replace it in the developer portal. |
| `WORKSPACE_LIMIT_REACHED` | The workspace has as many policies as it can hold. An owner archives one in the portal. |
| `WORKSPACE_ACCESS_DENIED` | The person who linked this connection cannot change policies. Ask an owner. |
| `WORKSPACE_POLICIES_UNAVAILABLE` | A temporary fault. Try once more. |
