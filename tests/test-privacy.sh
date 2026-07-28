#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
scan_file="$(mktemp)"
trap 'rm -f -- "$scan_file"' EXIT

find "$repo_dir" \
    -path "$repo_dir/.git" -prune -o \
    -path "$repo_dir/tests/test-privacy.sh" -prune -o \
    -type f -print0 >"$scan_file"

if xargs -0 grep -nEI \
    '(/home/[[:alnum:]_.-]+/|/Users/[[:alnum:]_.-]+/|BEGIN (RSA |OPENSSH |EC |DSA )?PRIVATE KEY|github_pat_[[:alnum:]_]+|ghp_[[:alnum:]]{20,}|sk-[[:alnum:]_-]{20,})' \
    <"$scan_file"; then
    echo "FAIL privacy: possible identifier, absolute home path, or secret" >&2
    exit 1
fi

if find "$repo_dir" \
    -path "$repo_dir/.git" -prune -o \
    -type f \
    \( -name '.env' -o -name '.env.*' -o -name '*.pem' -o -name '*.key' \) \
    -print -quit |
    grep -q .; then
    echo "FAIL privacy: sensitive file type is present" >&2
    exit 1
fi

printf 'PASS privacy: no absolute home paths, key blocks, token shapes, or sensitive file types\n'
