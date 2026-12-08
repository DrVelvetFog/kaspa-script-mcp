#!/bin/sh
# Check a kaspa-script-mcp tarball against the attestations signed by this
# repository's release-verification workflow.
#
#   scripts/verify-release.sh kaspa-script-mcp-0.1.1.tgz
#
# Needs the GitHub CLI (gh), signed in. Exits non-zero if either check fails,
# including when the file has been changed by even one byte.
set -eu

tarball=${1:?usage: verify-release.sh <tarball.tgz>}
repo=DrVelvetFog/kaspa-script-mcp
workflow=$repo/.github/workflows/release-verification.yml

echo "== Provenance: was this exact file built by $workflow?"
gh attestation verify "$tarball" --repo "$repo" --signer-workflow "$workflow" \
  --deny-self-hosted-runners

echo "== SBOM: is there a signed SBOM for this exact file?"
gh attestation verify "$tarball" --repo "$repo" --signer-workflow "$workflow" \
  --deny-self-hosted-runners \
  --predicate-type https://cyclonedx.org/bom

echo "OK: $tarball matches both signed attestations."
