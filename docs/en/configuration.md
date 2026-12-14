# Configuration Reference

Settings flow: built-in defaults -> profile inheritance -> `qq.yaml` -> `.qq/local.yaml`.

| File | Committed | Purpose |
|---|---|---|
| `qq.yaml` | Yes | Project-wide: default profile, rules, install hosts |
| `.qq/local.yaml` | No | Per-worktree overrides: work mode, profile, trust level, workflow |
| `~/.config/qq/local.yaml` | No (per machine) | User config: the `review` section ([Reviewer Fallback](#reviewer-fallback)), read by every project on the machine; `QQ_USER_CONFIG` points elsewhere |
| `CLAUDE.md` / `AGENTS.md` | Yes | Coding standards, architecture rules |
| `.qq/state/session-decisions.json` | No (auto) | Cross-skill decision journal — `/qq:go` reads this so later skills stay coherent with earlier ones within the same session |

## qq.yaml Reference

### Top-Level Fields

| Field | Type | Default | Description |
|---|---|---|---|
| `version` | int | `1` | Config schema version |
| `default_profile` | string | `feature` | Profile used when no local override is set |
| `work_mode` | string | (profile) | `prototype` / `feature` / `fix` / `hardening` (alias: `release`) |
| `policy_profile` | string | (profile) | `core` / `feature` / `hardening` |
| `trust_level` | string | `trusted` | `trusted` / `balanced` / `strict` |
| `workflow` | string | `heavy-review` | `heavy-review` (Heavy Review) / `prototype-loop` (Prototype Loop) |
| `enabled_rules` | list | (engine) | Policy rules to enforce (replaces profile defaults) |
| `task_focus` | any | null | Task-focus hint for `/qq:go` |
| `engine` | string | (detected) | Game engine id |
| `review` | mapping | (none) | Who reviews when Codex can't: [Reviewer Fallback](#reviewer-fallback) |

### install

| Field | Type | Default | Description |
|---|---|---|---|
| `hosts` | list | `[claude, codex, mcp]` | Host environments that receive managed config |
| `add_modules` | list | `[]` | Extra modules to install |
| `remove_modules` | list | `[]` | Modules to exclude |
| `sync` | bool | `false` | Prune stale managed files on install |

### profiles

Custom profiles defined under `profiles:` inherit from built-in ones via `extends`. Each profile can set `work_mode`, `policy_profile`, `trust_level`, `workflow`, `packs` (replace) or `add_packs`/`remove_packs` (delta), `enabled_rules` (replace) or `add_rules`/`remove_rules` (delta), and `skills`/`hooks` toggles (`{enable: [], disable: []}`).

Give a custom profile a new name. One named like a built-in (say `feature:`) replaces that built-in outright instead of extending it, so it loses every pack it does not list, hooks included; `feature: {extends: feature}` is an inheritance cycle. Use `my-feature: {extends: feature}` and point `default_profile` at it.

## Built-in Profiles

Each profile inherits from the one above it.

| Profile | Extends | Work Mode | Policy | Added Packs |
|---|---|---|---|---|
| `lightweight` | -- | `prototype` | `core` | runtime-core, workflow-basic, workflow-utility, hooks-auto-compile |
| `core` | lightweight | `feature` | `core` | -- |
| `feature` | core | `feature` | `feature` | workflow-planning, workflow-review, hooks-review-gate, git-pre-push |
| `hardening` | feature | `hardening` | `hardening` | workflow-docs, hooks-skill-review |

## Work Mode vs Policy Profile vs Trust Level vs Workflow

Four independent knobs. Any combination is valid -- a `prototype` work mode can use `hardening` policy.

**Work Mode** -- "What kind of task is this?" Controls which artifacts are expected.

| Mode | Design Doc | Plan | Review | Tests |
|---|---|---|---|---|
| `prototype` | No | No | No | Targeted/manual |
| `feature` | Yes | Yes | Yes | Targeted |
| `fix` | No | No | No | Regression |
| `hardening` | No | No | Yes | Full/targeted |

**Policy Profile** -- "How much verification?" Sets the verification floor.

| Policy | Compile | Tests | Policy Check | Review | Doc Drift |
|---|---|---|---|---|---|
| `core` | Required | Basic | Advisory | Off | Off |
| `feature` | Required | Targeted | Expected | Light | Advisory |
| `hardening` | Required | Strong | Required | Required | Required |

Policy `feature`/`hardening` auto-adds `workflow-review` + `hooks-review-gate`; `hardening` also adds `workflow-docs`.

**Trust Level** -- "How much automatic permission widening?"

| Level | Worktree Access | Raw Engine Cmds |
|---|---|---|
| `trusted` | Auto | Visible |
| `balanced` | Closeout only | Hidden |
| `strict` | Explicit opt-in | Hidden |

**Workflow** -- "How heavy is the process?" Changes how the design, plan, review, and execute skills run, not which artifacts the task needs.

| Step | `heavy-review` (Heavy Review, default) | `prototype-loop` (Prototype Loop) |
|---|---|---|
| Design | Full design doc, then one post-design review | A short look-up of public practice (talks, engineering blogs, official docs; reference games only for similar features) written into a References section, then a numbered acceptance checklist (an outcome with a number; what you get, where to see it, what is not done, when it is done). The user approves it: the only hard stop, `--auto` starts after it |
| Plan | Full implementation plan | A slice list; each slice names the checklist items it covers, the check written first, and the files |
| Plan review | One round, for every plan | One round, only for hard-to-undo plans (save or persisted formats, threading, cross-module public interfaces) |
| Execute | Per-phase review subagents | Each slice: failing check first, then green; the checklist is re-read at every checkpoint. Work above execute's trivially-small line (more than 3 steps or 3 files, or any compilation) also reads the spec before each slice and merges its write-back list into the spec before the review |
| Code review | One round; every finding verified by a subagent (one subagent may check the whole round's findings) | One round, verified by the main agent; then an agent that did not do the work checks the checklist item by item (above the trivially-small line also: the new tests catch bugs, the write-back list was merged, the question log) |
| Review gate | On | Off, unless `hooks.enable` names `review_gate` |

The rules live in [`shared/prototype-loop.md`](../../shared/prototype-loop.md); each affected skill says at the top which section it follows. Not to be confused with `work_mode: prototype`, which skips design and plan altogether.

Both workflows review each block of work once. Only red lines count as Critical: a crash or hang, lost or corrupted saved or persisted data, a core feature that stops working, the opposite of what the user decided. A red-line fix is proven by a test that fails before the fix and passes after it, plus a real run, not by another round. Only fixes in save or persisted formats, payments, or code that can lose or corrupt user data go back to the reviewer, once and for those fixes only; that check raises no new findings and is not a new round.

`workflow` resolves like `trust_level`: `.qq/local.yaml` > `qq.yaml` > profile > default. A layer with an unknown value is skipped, so the layer below stays in effect, and a skill's `--workflow` argument wins over all of them. `qq-project-state.py` and `qq-config.py field workflow` report it (with `workflow_source`). Config is read on every call, so switching is one line in `.qq/local.yaml`, no restart; a running `--auto` pipeline keeps the workflow it started with.

## Local Overrides

`.qq/local.yaml` overrides `qq.yaml` per-worktree (gitignored). Any `qq.yaml` field can appear; local values win.

```yaml
work_mode: prototype
policy_profile: lightweight
profile: core
trust_level: balanced
workflow: prototype-loop
add_packs:
  - workflow-review
skills:
  disable:
    - codex-code-review
```

Inline (flow) form works too, e.g. `hooks: {disable: [auto_compile, compile_gate]}`. Indent with spaces, not tabs. If `qq.yaml` or `.qq/local.yaml` cannot be parsed, `qq-config.py`, `qq-project-state.py`, and the other entry points exit non-zero and name the file, line, and key. The Claude Code hooks (`auto_compile`, `compile_gate`, `review_gate`, `skill_review`, `auto_pipeline`) treat an unreadable config as switched off, so a broken config never blocks a session; instead the SessionStart hook reports the error at the start of every session (and skips script sync until it is fixed). The git `pre-push` hook (`git_pre_push`) runs in your terminal, so it prints the error and blocks the push (`git push --no-verify` skips it). After editing config by hand, run `python3 scripts/qq-config.py resolve` to confirm it parses.

## Reviewer Fallback

`/qq:codex-code-review`, `/qq:codex-plan-review` and the MCP review tools with `reviewer: codex` can hand the review to another reviewer when Codex can't do it: the Codex CLI is not installed, or Codex fails with its usage limit (its own `ERROR:` line at the end of its stderr says "usage limit" and "try again at"). Any other Codex error still fails the review. Without a `review` section nothing changes.

```yaml
review:
  fallback: [neon, claude]   # tried in this order after Codex; [] or none turns it off
  neon_command: python3 /path/to/review_with_neon.py --prompt-file   # user config only (see below)
  claude_model: opus         # claude -p --model (unset: the CLI's default)
  claude_effort: xhigh       # claude -p --effort (unset: the CLI's default)
```

| Key | Environment variable | Meaning |
|---|---|---|
| `fallback` | `QQ_REVIEW_FALLBACK` (e.g. `neon,claude`) | Reviewers to try after Codex, in order: `neon`, `claude`. One that is not set up here (no `neon_command`, no `claude` CLI) is skipped. |
| `neon_command` | `QQ_REVIEW_NEON_COMMAND` | One command with its arguments that reviews a prompt file; read only from the user config and this variable. qq splits it the way a POSIX shell splits words (quotes, backslash escapes, a `#` comment at the start of a word; an unquoted `~` at the start of a word is your home directory; on Windows use forward slashes or single quotes in paths) and runs it without a shell, in the project root, with the prompt file's path appended as its last argument. What a shell would do on top of that is not supported, and such a command is ignored with a warning: unquoted pipes, redirections, `;`, `&`, `(` `)` and backquotes, wildcards (`*`, `?`, `[`), `$` expansion (`$VAR`, `${VAR}`, `$(…)`, also inside double quotes), and `NAME=value` before the command. Quoted with single quotes or escaped, they are plain arguments. It prints the review on stdout and exits 0. Exit 2 means unavailable and 1 means it did not finish; any non-zero exit, or no output, moves on to the next reviewer. |
| `claude_model` | `QQ_REVIEW_CLAUDE_MODEL` | `--model` for every Claude review: the fallback and `/qq:claude-code-review` / `/qq:claude-plan-review`. |
| `claude_effort` | `QQ_REVIEW_CLAUDE_EFFORT` | `--effort` for every Claude review. |

Layers, later ones win: `qq.yaml` → the user config (`~/.config/qq/local.yaml`, or the file `QQ_USER_CONFIG` names; one per machine, read by every project and worktree) → `QQ_REVIEW_*` → `.qq/local.yaml`. `neon_command` is the exception: it runs a command, and nobody can tell who put a file inside a project there (a commit, a submodule, an archive, a symbolic link), so it is read only from the user config and `QQ_REVIEW_NEON_COMMAND`; one in `qq.yaml` or `.qq/local.yaml` is ignored with a warning that points to the user config. Problems in a `review` section (an unknown reviewer, an unreadable user config) are warnings, not errors, because projects with different qq versions read the same user config. Only the `review` section of the user config is read. `python3 scripts/qq-config.py review` prints what a review would use, one `key=value` per line (control characters in a value are escaped, so no value can add a line; values that get executed, the `neon_command` arguments, `claude_model` and `claude_effort`, are refused when they contain a control character, and so is a `neon_command` whose user config path contains a line break), and `qq-config.py field review` adds where each key came from. When the project's `qq.yaml` or `.qq/local.yaml` cannot be parsed, the review scripts say so only if a fallback may be configured (a user config file exists, a `QQ_REVIEW_*` variable is set, or the broken file has a `review` key); otherwise their output is unchanged.

The report is named after the reviewer that answered — `Docs/qq/<branch>/neon-code-review_<timestamp>.md` or `claude-code-review_<timestamp>.md`, `<doc>_neon_review.md` or `<doc>_claude_review.md` — and starts with a `> Reviewer: …` line saying why the reviewers before it did not review; no report is left for a reviewer that did not answer. When no switch happened (Codex itself failed for another reason, or nothing is configured), a failed review leaves its report as before, partial or empty. `plan-review.sh --which` prints the reviewers a plan review would try, in order; `/qq:plan` recommends `/qq:codex-plan-review` when it prints any, `/qq:claude-plan-review` otherwise.

## Install Knobs

`install.sh` reads `qq.yaml` and accepts CLI flags:

| Flag | Description |
|---|---|
| `--profile <name>` | Starter profile: `lightweight`, `core`, `feature`, `hardening` |
| `--modules <list>` | Comma-separated modules to install |
| `--without <list>` | Comma-separated modules to exclude |
| `--preset <name>` | One-shot setup: `quickstart`, `daily`, `stabilize` |
| `--wizard` | Interactive setup (mutually exclusive with `--preset`) |
| `--sync` | Prune stale managed files no longer in the active profile |

## Related Docs

- [qq.yaml template](../../templates/qq.yaml.example)
- [CLAUDE.md template](../../templates/CLAUDE.md.example)
- [AGENTS.md template](../../templates/AGENTS.md.example)
- [Project State Schema](../dev/qq-project-state.md)
