#!/bin/sh
# Check a kaspa-script-mcp tarball against the attestations signed by this
# repository's release-verification workflow.
#
#   scripts/verify-release.sh kaspa-script-mcp-0.1.1.tgz [evidence-dir]
#
# evidence-dir defaults to the tarball's folder. What it holds changes the check:
#   provenance.sigstore.json + sbom.sigstore.json
#       verify from these signature bundles: no GitHub login, no GitHub API call
#   sbom.cdx.json
#       must be the exact SBOM that was signed to the tarball (needs jq)
# Without the bundles, gh looks the attestations up on GitHub and must be
# signed in.
#
# SOURCE_REF is the git ref the build must come from. It defaults to
# refs/heads/main; for a tarball built by publishing a release, use the tag,
# e.g. SOURCE_REF=refs/tags/v0.1.1.
#
# Exits non-zero if any check fails, including when the file has been changed
# by even one byte.
set -eu

tarball=${1:?usage: verify-release.sh <tarball.tgz> [evidence-dir]}
dir=${2:-$(dirname "$tarball")}
ref=${SOURCE_REF:-refs/heads/main}
repo=DrVelvetFog/kaspa-script-mcp
workflow=$repo/.github/workflows/release-verification.yml

# check <bundle-file> [more gh flags]: uses the bundle when it's there.
check() {
  bundle=$dir/$1
  shift
  if [ -f "$bundle" ]; then
    set -- "$@" --bundle "$bundle"
  fi
  gh attestation verify "$tarball" --repo "$repo" --signer-workflow "$workflow" \
    --source-ref "$ref" --deny-self-hosted-runners "$@"
}

echo "== Provenance: was this exact file built by $workflow from $ref?"
check provenance.sigstore.json

echo "== SBOM: is there a signed SBOM for this exact file?"
if [ -f "$dir/sbom.cdx.json" ]; then
  command -v jq >/dev/null || { echo "FAIL: jq is needed to compare sbom.cdx.json" >&2; exit 1; }
  signed=$(check sbom.sigstore.json --predicate-type https://cyclonedx.org/bom \
    --format json --jq '[.[].verificationResult.statement.predicate]')
  if ! printf '%s' "$signed" | jq -e --slurpfile s "$dir/sbom.cdx.json" \
      'any(.[]; . == $s[0])' >/dev/null; then
    echo "FAIL: $dir/sbom.cdx.json is not the SBOM signed to $tarball" >&2
    exit 1
  fi
  echo "sbom.cdx.json is the signed SBOM."
else
  check sbom.sigstore.json --predicate-type https://cyclonedx.org/bom
fi

echo "OK: $tarball matches both signed attestations."
