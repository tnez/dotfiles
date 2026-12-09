---
name: check-upstream-updates
description: >-
  Check recent upstream merges for named Git repositories, compare their local
  checkouts, and assess whether a safe local update is needed. Use when asked
  to check recent merges or update named repositories and related local agent
  configuration on this machine.
compatibility: macOS or Omarchy with Git; GitHub CLI is optional.
---

# Check upstream updates

Check the requested repositories on the current machine. Explain what changed,
what is already current, and which local updates are relevant. A repository
fast-forward and a machine-configuration change are separate effects with
separate approval requirements.

## Resolve the repositories

1. Read the invoking project's `AGENTS.md` and relevant repository guidance
   before acting. If the task uses personal context and
   `TNEZDEV_KNOWLEDGE_BASE_ROOT` is set, read that checkout's `AGENTS.md`,
   `root/index.md`, and `root/meta/agent-consumption.md`, then only relevant
   guidance. A missing KB root is not permission to search for another one.
2. Use repository paths or canonical URLs supplied by the user. If a repository
   is named without a path, inspect the current directory and its ancestors,
   explicit environment roots for that repository, and a bounded set of existing
   workspace roots such as `~/Code`, `~/Work`, `~/Projects`, or `~/src`. Search
   only those roots to a maximum depth of four; match candidates by Git remote,
   not folder name. Do not follow symlinks, crawl HOME, or search the whole
   filesystem. If no unique matching clone is found, ask for its path. If
   multiple clones match, report them and ask which to use.
3. Discover this dotfiles checkout only from the source location Pi reports for
   this skill: resolve the skill directory's symlink, derive the enclosing
   checkout from the expected `agents/skills/<name>` layout, and verify its
   Git remote. Do not search for or guess another dotfiles checkout.
4. Treat a bare `owner/repo` as GitHub only when the user identified GitHub or a
   matching local remote confirms it. Otherwise ask for the canonical URL or
   host. Never change a remote to make a candidate match.
5. Inspect each candidate's physical path, remotes, current branch, upstream,
   and `git status --short --branch` before fetching. Preserve dirty work and
   never switch branches, reset, rebase, or discard local changes.

## Check upstream history

1. Fetch only the requested repositories' relevant remote refs. Fetch updates
   Git metadata but does not change checked-out files. If offline or fetch
   fails, report that upstream freshness is unverified.
2. Find the remote default branch from its advertised `HEAD` or documented
   repository guidance; do not assume `main`. On GitHub, when `gh` is available
   and already authenticated, use a read-only query like:

   ```sh
   gh pr list --repo <owner/repo> --state merged --limit 50 \
     --json number,title,mergedAt,url,baseRefName
   ```

   Report the most recent relevant results by `mergedAt`. Do not change
   authentication or disclose credentials. If GitHub API access is unavailable,
   inspect recent upstream merge commits and commits incoming relative to the
   local branch. Explain that Git history may not identify squash- or
   rebase-merged pull requests as merge commits.
3. Summarize the relevant merge titles/dates and changed paths. Compare local
   `HEAD` with the fetched default branch. A clean local default branch that is
   strictly behind may be fast-forwarded only when the user's request authorizes
   updating that repository. Stop if the branch is dirty, diverged, not the
   default branch, or its upstream cannot be established; report the exact
   blocker instead of improvising.
4. After an authorized fast-forward, verify `HEAD`, tracking status, and clean
   state. Do not commit or push.

## Assess local machine changes

1. Read the repository's instructions and the guidance for the changed paths.
   Separate upstream source updates from activation or configuration changes on
   this machine.
2. Use the smallest documented, read-only plan for the affected local
   component. For dotfiles agent preferences or instructions, use
   `./agent-config plan` from the verified canonical checkout. Do not treat a
   broad health report, missing packages, or unrelated drift as part of this
   task.
3. Explain each proposed local change by path and owned setting, its outcome,
   and what will remain untouched. Obtain any approval required by the owning
   runbook before applying it. An approval to fetch or fast-forward a repository
   is not approval to rewrite local configuration, install software, or
   reconcile unrelated dotfiles.
4. Apply only the reviewed, specifically authorized local delta through its
   documented runbook. Preserve credentials, sessions, themes, unmanaged skills,
   and unrelated settings. Verify the runbook's read-back/check command and
   report any native Pi smoke check that remains.
5. Work on the current machine only. Do not SSH to another machine or claim its
   local setup is updated unless that host was explicitly included and its
   changes separately authorized.

## Guardrails

- Do not run a broad dotfiles apply/bootstrap/provision/upgrade as a side effect.
- Never install packages, change credentials, grant project trust, publish, or
  push as part of checking updates.
- Skill instructions guide judgment; they do not replace repo runbooks, explicit
  approval, or safe-stop behavior.
- If repository identity, branch state, ownership, or approval is ambiguous,
  stop and present the concrete choice.

## Done criteria

For each requested repository, report the verified path, branch, upstream
freshness, relevant recent merges, whether the checkout was updated, and its
final state. Separately report any local configuration plan, the exact approved
changes applied and verified, and any remaining blocked or untested behavior.
