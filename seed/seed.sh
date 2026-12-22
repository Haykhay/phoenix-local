#!/usr/bin/env bash
# Seed the shared Layer 0 baseline into a running Floci so every agent starts
# from the same governed org (Organizations + Control Tower landing zone + OUs +
# SCP + core accounts, and the registry table). Points Terraform at Floci via
# the `floci` provider gate (var.floci=true), which is in each root's `main`.
#
# Expected local layout — this repo (phoenix-local) sits beside the Layer 0 repo:
#
#   <workspace>/
#   ├── phoenix-local/          # this repo
#   └── phoenix-aws-org/        # Layer 0 (git clone of Haykhay/phoenix-aws-org)
#
# Override the Layer 0 location with LZ_REPO=/path, or the roots directly with
# LANDING_ZONE_DIR / REGISTRY_DIR.
#
# Usage: make seed
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Find the Layer 0 repo beside us. A fresh clone is `phoenix-aws-org`; an older
# local checkout may be `AWS-organization`. Honour LZ_REPO if set.
find_lz_repo() {
  # An explicit LZ_REPO must still contain the roots.
  if [[ -n "${LZ_REPO:-}" ]]; then
    [[ -d "$LZ_REPO/landing-zone" ]] && { echo "$LZ_REPO"; return; }
    return 1
  fi
  for name in phoenix-aws-org AWS-organization; do
    if [[ -d "$here/../$name/landing-zone" ]]; then echo "$here/../$name"; return; fi
  done
  return 1
}

# Only resolve the Layer 0 repo if the roots weren't given explicitly (the
# integration harness sets LANDING_ZONE_DIR/REGISTRY_DIR to scratch copies).
if [[ -z "${LANDING_ZONE_DIR:-}" || -z "${REGISTRY_DIR:-}" ]]; then
  lz_repo="$(find_lz_repo)" || {
    echo "error: can't find the Layer 0 repo (expected a landing-zone/ dir)." >&2
    echo "       clone it as a sibling:  git clone https://github.com/Haykhay/phoenix-aws-org.git" >&2
    echo "       or set LZ_REPO=/path/to/phoenix-aws-org (or LANDING_ZONE_DIR + REGISTRY_DIR)" >&2
    exit 1
  }
  echo "Layer 0 repo: $lz_repo"
fi

: "${LANDING_ZONE_DIR:=$lz_repo/landing-zone}"
: "${REGISTRY_DIR:=$lz_repo/registry}"
export AWS_ACCESS_KEY_ID="${AWS_ACCESS_KEY_ID:-test}"
export AWS_SECRET_ACCESS_KEY="${AWS_SECRET_ACCESS_KEY:-test}"
export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://localhost:4566}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-eu-west-1}"

apply() {
  local dir="$1"
  echo "== seeding: $dir =="
  # Local state for the ephemeral Floci apply (the roots' backend is S3).
  terraform -chdir="$dir" init -input=false -reconfigure \
    -backend=false >/dev/null
  # var.floci=true selects the Floci-friendly provider (endpoints + skip flags).
  terraform -chdir="$dir" apply -auto-approve -input=false -var floci=true
}

apply "$LANDING_ZONE_DIR"
apply "$REGISTRY_DIR"
echo "seeded Layer 0 into Floci at $AWS_ENDPOINT_URL"
