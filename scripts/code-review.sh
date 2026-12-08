#!/usr/bin/env bash
# code-review.sh — Codex code review. When Codex is not installed or out of usage, it moves down review.fallback (see review.sh).
# Arguments, reviewers, report names: see review.sh.
exec bash "$(dirname "$0")/review.sh" code codex "$@"
