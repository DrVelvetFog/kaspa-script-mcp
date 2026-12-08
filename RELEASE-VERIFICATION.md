# Release verification

Each release tarball of `kaspa-script-mcp` comes with two signed statements about that exact file:

1. **Where it was built** (build provenance): this repository's `release-verification` workflow, on a GitHub-hosted runner, from a specific commit.
2. **What's in it** (an SBOM): a CycloneDX list of the runtime dependencies the build installed, made in the same run.

Both are signed by the workflow's own identity through Sigstore. There's no private key anyone could leak. Because the repository is public, each signature is also written to Sigstore's public transparency log, where it stays.

## Check a tarball

You need the [GitHub CLI](https://cli.github.com/) (`gh`), signed in to any GitHub account.

1. Get the tarball: from the GitHub Release's assets, or from the workflow run's `release` artifact.
2. Run:

   ```sh
   scripts/verify-release.sh kaspa-script-mcp-0.1.1.tgz
   ```

It ends with `OK` when both statements match the file. It fails if the file was changed by even one byte, or if it wasn't signed by this repository's workflow.

## Get the SBOM

The SBOM file (`sbom.cdx.json`) sits next to the tarball. To get the copy that's signed to the tarball instead:

```sh
gh attestation verify kaspa-script-mcp-0.1.1.tgz --repo DrVelvetFog/kaspa-script-mcp \
  --predicate-type https://cyclonedx.org/bom \
  --format json --jq '.[0].verificationResult.statement.predicate' > sbom.cdx.json
```

## What to send a customer who asks for an SBOM

Send three things: the tarball, `sbom.cdx.json`, and the one verify command above. They don't need to trust your email. The command shows them that the SBOM was signed to that exact file by this repository's build.

## What this proves, and what it doesn't

**It proves:**
- The tarball was built by this repository's workflow, from the commit named in the provenance, on GitHub's own runners.
- The SBOM was made in that same run and is bound to that exact tarball.

**It doesn't prove:**
- **That the code is safe.** It says where the file came from, not whether the code is good.
- **That an `npm install` gets the same dependency versions.** npm packages don't ship their lockfile, so a user's install picks current versions within the ranges in `package.json`. The SBOM lists what this build installed.
- **Anything about the copy on npm,** unless that copy is this same file. A tarball made by a separate `npm publish` is a different file, so it won't verify.
- **Who reviewed the code.** That's a separate attestation.

## Running it

The workflow never publishes to npm. It runs in two ways:
- **By hand:** Actions → `release-verification` → Run workflow. The tarball and SBOM are saved as the run's `release` artifact.
- **By publishing a GitHub Release:** the same steps run, and the tarball and SBOM are attached to that release.
