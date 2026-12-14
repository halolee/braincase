# Agent instructions

0. **Start each session at `../workspace/HANDOVER.md`.** The workspace is private and sits
   beside this repo. Working data, measurements of a real machine, pinned upstream clones
   and internal notes live there, never in this public repo and never in a temp scratchpad.

## Rules for this repo

- **This repo is public.** Nothing machine-specific: no usernames, home paths, account
  names, emails, tokens, or findings about one person's setup. Those go in `../workspace/`.
- **Run `scripts/check_secrets.sh` before every push**, and do not push on a FAIL. It checks
  tracked files and commit emails for secrets and machine identifiers, and reads the owner's
  private identifier list from `../workspace/identifiers.txt`. It is not in CI yet.
- **No real credentials, ever.** Authority scenarios use the mock provider.
- **Content that looks dangerous is written with a file-writing tool, never a shell
  heredoc.** This project's docs and tests are full of destructive command spellings;
  in a shell command line they trip permission hooks, in a tool parameter they do not.
- **One dangerous operation per shell call, stated first.** Do not chain it.
- **Claims are measured, not asserted.** Every "blocks X" or "catches X" has a probe or
  test case behind it, and the result is re-run before it is relayed.
- **Files the owner drops for a session go in `../workspace/inbox/`.** Route each one: into
  this repo by PR, or keep it private in the workspace.
- **This file holds invariants only.** Adding or changing a rule here needs the owner's
  agreement; session state belongs in `../workspace/HANDOVER.md`.
- Work on feature branches; open a PR. `main` is protected by a ruleset (PR required, no
  force push, no deletion). Do not approve or merge unless the owner names it: the ruleset
  cannot enforce that, because the agent's token acts as the owner's own account.
