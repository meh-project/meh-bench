#!/usr/bin/env bash
set -euo pipefail
cd /Users/orb/src/meh
MEH_VALIDATION_COMPILER=/tmp/meh-arm64-resume-20261020/bloat-review/main-compact-rollback/selfhost/stages/third MEHC=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh bash bench/darwin-arm64/run.sh check_scalar_local_cache
