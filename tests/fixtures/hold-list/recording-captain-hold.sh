#!/usr/bin/env bash
[ "$1" != spec ] || { cat "$CALLS.spec-of-$2"; exit; }
printf "%s\n" "$(basename "$0")" "$@" >>"$CALLS"
