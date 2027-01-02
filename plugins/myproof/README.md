# MyProof for Claude Code

Version 1.1.1

MyProof is identity verification that runs on a person's own iPhone. They scan
their ID, and you get a yes or no for what you need to know, such as their
citizenship, the address state on their license or their age. You get the answer,
not the document. This plugin lets you run those checks, write rules for them and
add them to your own app, by talking to Claude.

## Status

This is a developer preview. Anyone can sign up, and you don't need an invite
code.

## Install

You need Claude Code 2.1.296 or later. Run `claude --version` to see yours.

In a Claude Code session, run these two commands:

```text
/plugin marketplace add MikeHollins/myproof-plugins
/plugin install myproof@myproof-plugins
```

If the commands do not show up, or you are asked to reload, run
`/reload-plugins` or start a new session.

- **Claude desktop app:** add the marketplace in a terminal first. Then open the
  Code tab, click **+** next to the prompt box, choose **Add plugins** and select
  MyProof.
- **VS Code:** type `/plugins`. Add `MikeHollins/myproof-plugins` on the
  **Marketplaces** tab, then install MyProof from the **Plugins** tab.

## Sign in and set up

1. If you have no MyProof account, create one at
   https://myproof.ai/developers.
2. In Claude Code, type `/mcp`, choose the MyProof server and choose
   **Authenticate**.
3. Your browser opens. Sign in and approve the request. You do this once.
4. Ask Claude: "Am I connected to MyProof?" It tells you which workspace you are
   using and whether it is sandbox or production.
5. If you have no workspace yet, ask: "Set up my MyProof workspace." Claude tells
   you each next step. Only you can accept the partner terms, in your browser.

## Commands

Ask in your own words, or type a command:

| Command | What it does | Example |
| --- | --- | --- |
| `/myproof:verify` | Starts a check and explains the result | "Check that I'm over 21" |
| `/myproof:policy` | Turns a requirement into a rule and says whether it is live, sandbox only or not possible | "A Texas address on the license, and 21 or over" |
| `/myproof:integrate` | Adds MyProof to your own app | "Add an ID check to my checkout" |

A real check needs an iPhone with iOS 16.1 or later and a physical ID. Claude
gives you a link. Open it on the iPhone, finish the scan, then ask Claude for the
result.

## Sandbox and live

- **Live:** the public check is 21+ with a valid, unexpired driver's license or passport.
  A rule built only from conditions that are approved for production needs no
  review. If yours needs one, the portal says so. Going live needs a MyProof
  license. Licenses go on sale soon, and until then new accounts get sandbox keys
  only.
- **Sandbox:** for testing. You can try other rules here, and finish a test check
  without a phone. A test result is labelled as simulated and proves nothing about
  a person.

Claude cannot take you live. A workspace owner does that in the MyProof portal.
MyProof reports a result. Your app decides what the result unlocks.

## Privacy

- Documents, document numbers, birth dates and biometrics stay on the iPhone. No
  MyProof tool accepts them. Do not paste them into the chat.
- MyProof receives your sign-in, the rules you write, the names and web addresses
  you give for your workspace, and requests to start or read a check.
- MyProof sends back the outcome, times, IDs and digests. It does not send the
  document.
- Claude Code sends your conversation to your model provider, as it always does.
  That includes MyProof results and links shown in the chat.
- Privacy policy: https://myproof.ai/privacy

## What this plugin runs and connects to

The plugin is three skills, one server address and one small guard script. It has
no packages to install, and it holds no password or key.

- **It connects to** `https://myproof.ai/mcp`. Sign-in happens on the page that
  server names. Claude Code stores the sign-in on your computer.
- **It may read** the public MyProof guides at `https://myproof.ai/developers`.
- **`/myproof:integrate` edits your project.** The code it writes calls the
  MyProof API at `https://api.myproof.ai` from your server.

Two things to know:

- **Check links are private.** Anyone with a link can open that check until it
  expires. The link also stays in your Claude Code history on this computer. Send
  it only to the person being checked. Do not put it in a ticket, a log or a
  shared transcript.
- **Setup runs a shell command that comes from MyProof.** To save your sandbox
  key, MyProof returns a `saveCommand` and Claude runs it in your project folder.
  It downloads the key from `myproof.ai` and writes it to `.env.local` without
  showing it. It adds that file to `.gitignore` first if it is missing there,
  and stops if git already tracks it. It works once, for ten minutes. Changing to
  another rule uses a similar command that edits one line of that file. Claude
  Code asks before it runs a command, unless you have allowed it. Read it first:
  it should contact only `myproof.ai` and change only `.env.local` and
  `.gitignore`. You can also do these steps yourself in the portal.

**The guard keeps your key out of the chat.** Claude does not need to see your key,
and the skills tell it not to open `.env.local`. The plugin also has a hook, in
`hooks/`, that Claude Code runs before Claude reads a file, searches or runs a
command. It stops a call that would show an env file with a MyProof key in it, for
example `cat .env.local`, and tells Claude how to see the policy line without the
key. It runs on your computer, sends nothing, writes nothing, and leaves projects
without a MyProof key alone. It catches ordinary mistakes, not every possible
command, and it needs a Unix shell: on Windows that is Git Bash, and without it the
guard does nothing. Turning the plugin off turns the guard off too.

You can stop Claude at any time: in the portal, unlink the agent from one
workspace, or stop AI agents in all your workspaces.

## Permissions

When you sign in, you approve all of these at once:

| Permission | Lets Claude |
| --- | --- |
| `myproof:verification:read` | see your checks, test a rule without starting anything, and read your own results |
| `myproof:verification:start` | start a check |
| `myproof:verification:custom` | use and save your own rules in the sandbox |
| `myproof:workspace:manage` | set up your sandbox workspace and its key |

MyProof asks for the last two only where the server offers those features. None
of them lets Claude accept terms, go live or touch a production key.

## Tools

The MyProof server lists these tools. Which ones you see depends on your
workspace.

| Tool | Title | Availability |
| --- | --- | --- |
| `get_connection_status` | See which MyProof account is connected | All connections |
| `get_setup_status` | See what MyProof setup needs next | Sandbox only |
| `create_workspace` | Create a MyProof sandbox workspace | Sandbox only |
| `set_return_urls` | Change the sandbox return URLs | Sandbox only |
| `prove_site` | Prove control of a site | Sandbox only |
| `issue_sandbox_key` | Get the sandbox key into the project | Sandbox only |
| `finish_test_check` | Finish a sandbox check without a phone | Sandbox only |
| `get_usage` | Read usage and balance | Sandbox only |
| `list_verification_options` | List MyProof verification options | All connections |
| `start_verification` | Start a MyProof check | All connections |
| `get_verification_result` | Get a MyProof verification result | All connections |
| `discover_verification_capabilities` | Discover MyProof policy capabilities | All connections |
| `preview_verification_policy` | Preview a MyProof verification policy | All connections |
| `start_sandbox_policy_verification` | Start a sandbox policy check | Sandbox preview only |
| `cancel_verification_request` | Cancel a MyProof request | Sandbox preview only with on-demand parent requests |
| `describe_policy_options` | Describe what a policy can check | Linked sandbox applications where policy creation is enabled |
| `check_workspace_policy` | Check a workspace policy | Linked sandbox applications where policy creation is enabled |
| `list_workspace_policies` | List workspace policies | Linked sandbox applications where policy creation is enabled |
| `save_workspace_policy` | Save a workspace policy | Linked sandbox applications where policy creation is enabled |
| `use_workspace_policy` | Use a workspace policy | Linked sandbox applications where policy creation is enabled |

## Where it works

| Where | What to expect |
| --- | --- |
| Claude Code in a terminal | Supported. Tested on Linux and macOS. |
| Claude desktop app (Code tab, local session) and VS Code | They share the plugins you install at user scope in the terminal. Not tested by us yet. |
| Claude Code cloud sessions | A plugin installed on your computer is not available there. You add it to your claude.ai account instead. Not tested by us yet. |
| claude.ai chat and Cowork | The skills load. You connect the MyProof server under **Connectors** on the plugin's page. Not tested by us yet. `/myproof:integrate` needs your project files, so use Claude Code for it. |

You need at least 2.1.296 because older versions cut MyProof's server
instructions short.

## Update or remove

To update, run these in a terminal, then restart Claude Code:

```sh
claude plugin marketplace update myproof-plugins
claude plugin update myproof@myproof-plugins
```

Or turn on auto-update for this marketplace in `/plugin`, under **Marketplaces**.

To remove the plugin, run `claude plugin uninstall myproof@myproof-plugins`. To end
its access as well, unlink the agent at https://myproof.ai/developers/workspace.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| `/mcp` shows MyProof as failed | The server is off or unreachable. Signing in again does not help. See Status above, or contact us. |
| `/mcp` shows "Needs authentication" | Choose **Authenticate** and finish in the browser. |
| The browser does not open | Run `claude mcp login plugin:myproof:myproof --no-browser` in a terminal and open the address it prints. |
| You are signed in but cannot start checks | Your account has no linked workspace. Ask Claude "Am I connected to MyProof?" and follow the step it gives. |
| A tool asks for more permission | Type `/mcp`, choose MyProof, choose **Clear authentication**, then sign in again. |
| Adding the marketplace fails over SSH | Use `/plugin marketplace add https://github.com/MikeHollins/myproof-plugins.git`. |
| `saveCommand` fails on Windows | It needs a POSIX shell, such as Git Bash. |

## Support

Write to us through https://myproof.ai/contact or at DrHollins@MyProof.ai. Include
the request ID if you have one. Never send a key, an ID document or a check link.
