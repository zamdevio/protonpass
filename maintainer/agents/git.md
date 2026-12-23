# Git

---

## 1. Never surprise the user

- **Do not commit** unless the user explicitly asks to commit.
- **Do not push** unless the user explicitly asks to push.
- **Do not** create tags, open PRs, publish, or change anything on GitHub unless asked.
- **No history rewrite:** no force-push, no rebase of pushed commits, no `reset --hard`, no `git clean`, and no stash, unless the user explicitly asks for that exact action.

If unsure — **ask**.

---

## 2. Gates before commit

When the user asks to commit:

1. Inspect `git status` / `git diff` (staged + unstaged).
2. Exclude secrets and tokens, generated upstream source (`up/`), build output (`versions/`) and run logs (`logs/`).
3. Run a sensible local gate: `bash -n` and `shellcheck` on the scripts, and `scripts/patcher.sh run proton-pass@1.46.0` when a patch or build input changed.
4. One logical change set per commit. Split the branch into focused commits (fixes, release config, patch 06, docs) with refreshed catalog hashes and `patches/switcher/seams.list`.
5. Commit logically related files together: a patch, its `seams.list` anchor and its catalog hash move in the same commit. Combine renames with their link updates.

Before push (when asked): confirm branch and remote.

---

## 3. Author and signing

Commits are authored `zamdevio <me@zamdev.io>` and SSH-signed. Release tags are annotated and SSH-signed (item P-3). See [`architecture.md`](./architecture.md) (section 2) and [`../systems/releases.md`](../systems/releases.md).

---

## 4. Branches and tags

- Day-to-day work stays on `main` unless the owner asks for another branch.
- Tag scheme: stable `fork-<upstream>`, development `fork-<upstream>-rN`. `N` increments only when extension output changes; docs and CI-only commits get no tag.
- On an upstream bump the development series restarts at `r1`. Old tags are never moved or deleted.
- Releases are created as pre-releases; the user promotes one after the checklist.
- A GitHub ruleset that forbids deleting or force-updating `fork-*` tags and requires signed commits on `main` is a user-side setting (Q11).

Details and proposal status: [`../systems/releases.md`](../systems/releases.md); open decisions: [`../phases/questions.md`](../phases/questions.md).

---

## 5. Secrets

Keep out of git: tokens (access, refresh, session), keys, `.env*`, and any run record that contains them. `scripts/revocation.sh` takes tokens as input and never prints them.
