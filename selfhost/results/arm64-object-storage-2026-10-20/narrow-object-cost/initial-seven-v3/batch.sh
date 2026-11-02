#!/usr/bin/env bash
set -euo pipefail
for ((iteration=0; iteration<$2; iteration++)); do "$1"; done
