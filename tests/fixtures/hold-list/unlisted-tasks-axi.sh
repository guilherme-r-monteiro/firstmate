#!/usr/bin/env bash
[ "${1:-}" != list ] || { "$REAL_TASKS_AXI" "$@" | grep -v "^  ship-it,"; exit 0; }
exec "$REAL_TASKS_AXI" "$@"
