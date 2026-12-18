#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION=Debug RUN_TESTS=1 bash "$root/scripts/build.sh"
