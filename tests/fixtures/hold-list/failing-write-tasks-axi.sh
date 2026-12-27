#!/usr/bin/env bash
if [ "${1:-}" = update ] && [ "${3:-}" = --body-file ] && grep -q '^Hold spec .*Ship it?' "$4"; then exit 1; fi
exec "$REAL_TASKS_AXI" "$@"
