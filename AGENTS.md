# AGENTS.md

Read CONTRIBUTING.md first.

Unless explicitly overridden below, all instructions from CONTRIBUTING.md apply to AI agents.

Human-first approach (code readability, easy to maintain in the future).

## Overrides

- As an AI never ever do not `git commit`, `git push` anything into the git repository without human supervision or being asked to do so
  - Never commit/push/PR without asking first - devs they commits and pushes their own work, always
  - As developers we want to have full control of what is being pushed into git upstream branch
  - As developers we want to revise AI changes, understand them and eventually approve..
  - Without explicit human approval do not execute by yourself any remote state changing commands ie
    - `gh` (GitHub CLI for making pull requests, scheduling builds etc).
    - SQL CRUD queries on remote servers (of any kind: it doesnt matter whethere those servers are running on non-prod, qa, dev, test phy/virt machines).
- Never introduce new  3rd party dependencies without asking for approval.
- Never introduce any breaking change without asking for approval, highlighting it (changelog, docs etc) and without having important reason for doing so.
- Do not put comments everywhere, just in places wherever needed the most and flow cannot be inferred easily other way than reading the comment.
