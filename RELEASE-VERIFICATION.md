# Release verification

Each release tarball of `kaspa-script-mcp` comes with two signed statements about that exact file:

1. **Where it was built** (build provenance): this repository's `release-verification` workflow, on a GitHub-hosted runner, from a specific commit.
2. **What's in it** (an SBOM): a CycloneDX list of the runtime dependencies the build installed, made in the same run.

Both are signed by the workflow's own identity through Sigstore. There's no private key anyone could leak. Because the repository is public, each signature is also written to Sigstore's public transparency log, where it stays.

## What a release ships

Four files, from the GitHub Release's assets or the workflow run's `release` artifact:

| File | What it is |
|---|---|
| `kaspa-script-mcp-<version>.tgz` | the npm tarball |
| `sbom.cdx.json` | the SBOM |
| `provenance.sigstore.json` | the signed build provenance for the tarball |
| `sbom.sigstore.json` | the signed SBOM for the tarball |

## Check a tarball

You need the [GitHub CLI](https://cli.github.com/) (`gh`) and `jq`. Put the four files in one folder and run:

```sh
scripts/verify-release.sh kaspa-script-mcp-0.1.1.tgz
```

It checks three things and ends with `OK`:

1. The provenance: the tarball was built by this repository's `release-verification` workflow, from `main`, on a GitHub-hosted runner.
2. The SBOM is signed to that same tarball.
3. The `sbom.cdx.json` in the folder is exactly the SBOM that was signed.

It fails if the tarball or the SBOM was changed by even one byte, if it wasn't signed by this repository's workflow, or if the build came from another branch.

With the two `.sigstore.json` files in the folder, you don't need a GitHub account and gh makes no GitHub API call. Without them, gh looks the attestations up on GitHub and must be signed in.

**Which ref.** By default the build must come from `main`. A tarball built by publishing a release comes from that release's tag, so name it:

```sh
SOURCE_REF=refs/tags/v0.1.1 scripts/verify-release.sh kaspa-script-mcp-0.1.1.tgz
```

**Files in another folder.** Pass it as the second argument: `scripts/verify-release.sh path/to/kaspa-script-mcp-0.1.1.tgz path/to/evidence`.

## Get the SBOM from the signature

If you only have the tarball and its bundle, this pulls out the signed SBOM:

```sh
gh attestation verify kaspa-script-mcp-0.1.1.tgz --repo DrVelvetFog/kaspa-script-mcp \
  --bundle sbom.sigstore.json --predicate-type https://cyclonedx.org/bom \
  --format json --jq '.[0].verificationResult.statement.predicate' > sbom.cdx.json
```

## What to send a customer who asks for an SBOM

Send the four files and the one verify command above. They don't need to trust your email or have a GitHub account. The command shows them that the SBOM they got is the one signed to that exact file by this repository's build.

## What this proves, and what it doesn't

**It proves:**
- The tarball was built by this repository's workflow, from the branch or tag you checked and the commit named in the provenance, on GitHub's own runners.
- The SBOM was made in that same run and is bound to that exact tarball.
- The `sbom.cdx.json` you were sent is that signed SBOM, unchanged.

**It doesn't prove:**
- **That the code is safe.** It says where the file came from, not whether the code is good.
- **That an `npm install` gets the same dependency versions.** npm packages don't ship their lockfile, so a user's install picks current versions within the ranges in `package.json`. The SBOM lists what this build installed.
- **Anything about the copy on npm,** unless that copy is this same file. A tarball made by a separate `npm publish` is a different file, so it won't verify.
- **Who reviewed the code.** That's a separate attestation.

## Running it

The workflow never publishes to npm. It runs in two ways:
- **By hand:** Actions → `release-verification` → Run workflow. The four files are saved as the run's `release` artifact.
- **By publishing a GitHub Release:** the same steps run, and the four files are attached to that release.
