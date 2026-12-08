#!/usr/bin/env bash
# claude-review.sh — Claude code review.
# Arguments, reviewers, report names: see review.sh.
exec bash "$(dirname "$0")/review.sh" code claude "$@"
