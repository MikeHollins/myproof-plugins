# Changelog

Changes to the MyProof plugin for Claude Code. Each version has one entry, newest
first.

## 1.1.1 - 2027-01-02

- Anyone can sign up. An invite code is no longer needed.
- The texts describe MyProof as identity verification. Age is one of the checks.
- The README says what going live needs today.
- Usage and error texts describe prepaid checks: live checks pause when the
  balance reaches zero.
- Shorter notes on the sex marker and REAL ID in the policy cookbook.

## 1.1.0 - 2026-12-26

First version meant for publication.

- One sign-in covers every tool. The plugin no longer fixes a client ID, a list of
  permissions or a callback port, so sign-in works when another program uses port
  53682.
- One plugin for sandbox and production. The separate sandbox build is gone.
- Install from a marketplace, with a license, an icon and support links.
- `/myproof:integrate` brings its own tested code for Express, React and Next.js,
  so it downloads nothing.
- A guard stops Claude from showing an env file that holds the MyProof key in the
  chat, also when no MyProof skill is in use.
- A new key keeps the rule and the return address that the app already uses, and
  the save command never replaces a linked file or a folder.
- The return addresses of a workspace can be changed after setup, for example to
  add a second site.
- Claude can tell which rule an app uses, and says plainly when MyProof got too
  many requests, when a workspace is paused and when a result is a test result.
- A rule that checks only age accepts every ID type MyProof can read. A business
  that needs the driver's license itself, such as car rental, has its own rule.
- Claude does not offer to take a rule live. Only the workspace owner can, in the
  portal.
- New README: setup steps, what is sandbox and what is live, privacy, what the
  plugin connects to, and troubleshooting.

## 1.0.0 - Never published

Built from source for internal tests only.
