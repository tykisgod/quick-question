#!/usr/bin/env bash
# claude-plan-review.sh — Claude plan review.
# Arguments, reviewers, report names: see review.sh.
exec bash "$(dirname "$0")/review.sh" plan claude "$@"
