---
name: catch-up
description: Catch up on an old thread when the user says "catch up" or "catch me up".
---

# Catch Up

Get the user back into flow on an old thread with minimal cognitive load, or
clear it out if the work is no longer needed.

## Operating loop

Read the current workspace's instructions and follow its operating loop:
where work is tracked, how progress is verified, and which status, label,
handoff, and retirement rules apply. Use the systems of record relevant to
this thread, whether GitHub, Linear, Jira, local plans, or another workflow.

A catch-up request authorizes the actions below on **thread-owned** work:
artifacts created for this thread that remain exclusively ours. Leave shared,
reassigned, and uncertain items untouched except for the handoff comment.
Never merge or close a teammate's PR.

Apply status and label changes only when verified facts warrant a specific
transition under the operating loop. Catching up is not itself a transition.

**Communications:** Use Slack, email, chat, DMs, and similar channels only
where the user has already granted standing authorization for that channel
and action. Otherwise skip the channel and continue without prompting for
permission. Include any necessary human follow-up in the final response.

Use `leaving-pr-comments` for every GitHub comment when available; otherwise
follow the workspace's GitHub commenting conventions.

## 1. Check if the work is still needed

Verify the thread's original goal and remaining scope against live state in
the relevant systems of record. For Git work, fetch latest `origin` (or the
configured upstream) and check the current default branch.

- Was our PR merged or closed, or the deliverable completed?
- Does the problem still exist, or was it fixed, removed, or obsoleted by
  newer architecture or direction?
- Is a core teammate demonstrably further along on the same scope (merged
  fix, further-along open PR, or equivalent progress)?
- Is the remaining work significant enough to deserve the user's attention?

Choose **DROP** only when clear evidence shows this thread's remaining work
is unnecessary or superseded. A closed item or overlapping assignment alone
is insufficient. Choose **CONTINUE** when work remains or evidence is
incomplete or borderline.

## 2A. DROP — close, notify, clean up, settle

1. **Close:** Close this thread's open PRs and obsolete thread-owned work
   items with a one-line reason. Apply the operating loop's retirement
   procedure to thread-owned plans only where explicitly defined. Leave the
   shared bug/feature issue open for a teammate's replacement work to close.
2. **Notify:** If closing in favor of a teammate's open PR or active work
   item, comment there once. Link ours, explain that it was closed in favor
   of theirs, and ask them to let the user know directly if theirs won't land.
3. **Clean up:** Stop task-started processes and resources (dev servers,
   watchers, tunnels, previews, temp databases/branches) strictly by recorded
   handle (task ID, PID after checking its command line, DB/branch name) —
   never by port, process name, or pattern. Leave shared data, resources
   without verified handles, and user-owned dirty worktree files untouched
   and note them. In T3 Code, call `unwatch_pull_request` if watching.
4. **Settle:** Verify all required closures, updates, comments, and cleanup
   succeeded. On failure, report the blocker and leave the thread unsettled.
   Otherwise settle where supported (in T3 Code, call `t3_thread_organize`
   with `settle` as your last tool call), then give a brief receipt covering
   what changed and anything deliberately left untouched.

## 2B. CONTINUE — modernize and ELI5

1. **Reconcile:** Check thread-owned tracking state against verified progress
   and apply any required transitions.
2. **Modernize Git work** where this thread owns a development branch:
   - Check base-branch changes since divergence for conceptual conflicts
     (changed APIs, invariants, or deleted/moved paths) — a clean rebase
     does not prove the implementation still fits.
   - If the goal still holds but the implementation no longer fits, stop
     before pushing and note the smallest credible rewrite in the ELI5.
   - With an open PR, rebase onto the freshly fetched base (use a disposable
     worktree if the active one has uncommitted user edits), verify intent
     with `git range-diff`, run focused checks for the touched area, and
     push with `--force-with-lease` against the pre-rebase remote head SHA.
     Stop and report conflicts, failed checks, or a changed remote head.
   - With no PR yet, rebase a clean local branch onto the latest base and
     leave dirty edits untouched.
3. **ELI5:** Leave the thread unsettled and summarize in plain English so the
   user can scan it in 15 seconds (no commit logs or diff play-by-play):
   - **What this is:** one sentence on the problem and why it still matters.
   - **Where it's at:** relevant links, what's built, rebase/rework status
     if applicable, and live tracking, CI, or review state.
   - **What's left:** 1–3 bullets on actual blockers or remaining work.
   - **Next step:** one concrete action or single decision, recommendation
     first.
