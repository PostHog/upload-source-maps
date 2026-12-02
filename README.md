# PostHog source maps GitHub Action

Inject and upload JavaScript source maps to PostHog, so error tracking shows your original code in stack traces.

**Important:** This action does not build your project. You are responsible for compiling your app and generating source maps (for example, by running `npm run build`). This action only does the following:

- Injects chunk IDs into your built files and their source maps
- Uploads the source maps to PostHog

The action installs [hog](https://posthog.com/docs/cli), the PostHog command line, at the version you pick with [`PostHog/setup-hog`](https://github.com/PostHog/setup-hog), and runs `hog error-tracking process`.
setup-hog checks the archive against the `SHA256SUMS` of that version's GitHub release, caches it, and puts hog on `PATH` for later steps.

hog logs in with the job's OIDC token, so no PostHog key is stored in GitHub.
The job needs `permissions: id-token: write`, and PostHog has to trust the repository once: run `hog ci setup --scope error_tracking:write` in the repository and approve the request.
See [CI without a stored key](https://github.com/PostHog/posthog/tree/master/hog#ci-without-a-stored-key).

See the PostHog documentation for end-to-end guidance: [Upload source maps](https://posthog.com/docs/error-tracking/upload-source-maps).

## Inputs

| **Name**                | **Required** | **Description**                                                                                                                                                                                  |
| ----------------------- | ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `directory`             | No           | Directory containing built assets (e.g., `dist`). Defaults to `errorTracking.sources` in `posthog.json`                                                                                         |
| `hog-version`           | Yes          | The hog version to install, such as `1.0.0`, or `1` for the newest 1.x. Pin a version you tested, so a new hog release never changes a build on its own                                         |
| `hog-sha256`            | No           | Checksums of the hog archives the action may install, from the version's `SHA256SUMS`, separated by spaces, commas or newlines. List one per runner type, so a matrix can pin all of them        |
| `project-id`            | No           | PostHog project ID. Defaults to `projectId` in `posthog.json`, then `HOG_PROJECT_ID`                                                                                                            |
| `host`                  | No           | PostHog host URL. Defaults to `host` in `posthog.json`, then `HOG_HOST`, then the US cloud. For the EU cloud, set `https://eu.posthog.com`                                                      |
| `release-name`          | No           | Release name. If not provided, the action uses the repository name                                                                                                                              |
| `release-version`       | No           | Release version (e.g., `1.4.0` or a commit SHA). If not provided, the action uses the commit SHA, which on a pull request is the head commit of the pull request                                 |
| `build`                 | No           | Build number (e.g., `42`, `CFBundleVersion` on iOS, `versionCode` on Android). The release version becomes `<release-version>+<build>`, so each build number is a separate release              |
| `delete-after-upload`   | No           | Whether to delete the source map files after uploading them (default: `false`)                                                                                                                  |
| `skip-ssl-verification` | No           | Whether to skip SSL verification. Only use it with self-signed certificates on a self-hosted instance (default: `false`)                                                                        |
| `batch-size`            | No           | The maximum number of chunks to upload in a single batch (default: 50)                                                                                                                          |

## Outputs

| **Name**          | **Description**                                                                                    |
| ----------------- | -------------------------------------------------------------------------------------------------- |
| `hog-path`        | Path to the hog binary the action installed, so later steps can run it. Empty when nothing uploaded |
| `hog-worker-path` | Path to `hog-worker`, in the same folder as `hog-path`. Copy it along when you move hog             |

## Example usage

```yaml
name: My main workflow

on:
  push:
    branches: [main]

jobs:
  build_and_upload:
    runs-on: ubuntu-latest
    permissions:
      id-token: write # lets hog get an OIDC token for PostHog
      contents: read
    steps:
      # Build the application and generate source maps
      - uses: actions/checkout@v6
      - uses: actions/setup-node@v4
        with:
          node-version: 20
          cache: npm
      - run: npm ci
      - run: npm run build

      # Inject and upload source maps using this action
      - name: Inject & upload source maps to PostHog
        uses: PostHog/upload-source-maps@v3
        with:
          directory: dist
          hog-version: 1.0.0

          # Without a posthog.json that names them
          # project-id: ${{ vars.POSTHOG_PROJECT_ID }}
          # host: https://eu.posthog.com

          # To name the release yourself instead of using the repository name and commit SHA
          # release-name: my-awesome-project
          # release-version: 1.2.3

          # Attach a build number to the release version
          # build: 42

          # Delete source map files after uploading
          # delete-after-upload: true
```

To skip some files, leave out the `directory` input and list the folder in `posthog.json` instead, with `ignore` globs. See [`posthog.json`](https://github.com/PostHog/posthog/tree/master/hog#posthogjson).

```json
{
  "errorTracking": {
    "sources": [{ "path": "dist", "ignore": ["**/*.test.js"] }]
  }
}
```

### Use the same release as PostHog/resolve-release

[`PostHog/resolve-release`](https://github.com/PostHog/resolve-release) names the release the same way, from the repository name and the commit SHA, so both actions use the same release without extra inputs.

## Upgrade from v2

- Set `hog-version` to the hog version to install, such as `1.0.0`.
- Remove `api-key`. v3 uses the job's OIDC token instead: add `permissions: id-token: write` to the job, and run `hog ci setup --scope error_tracking:write` in the repository once. Then delete the PostHog key secret.
- `project-id` is optional. Put `host` and `projectId` in `posthog.json`, or keep the inputs.
- Remove `cli-version`. `hog-version` replaces it.
- Remove `ignore`. hog has no ignore flag. Move the folder and its globs to `errorTracking.sources` in `posthog.json`, and remove `directory`, as in the example above.

## Notes

- The action uploads JavaScript source maps only, as v2 did. To upload Hermes maps, ProGuard mappings, dSYMs or ELF files too, use [`PostHog/setup-hog`](https://github.com/PostHog/setup-hog) and run `hog error-tracking process <paths>` yourself, which detects each file type.
- Pull requests from forks get no OIDC token. On one, the action logs a warning, uploads nothing, and passes. Any other job without a token fails, because it's missing `permissions: id-token: write`.
- The action runs where [`PostHog/setup-hog`](https://github.com/PostHog/setup-hog#notes) runs. An Alpine container needs `apk add bash curl libstdc++ libgcc` first.
- Pin the action to a major version (`@v3`) to get fixes, or to a full version (`@v3.0.0`) to control updates yourself. `hog-sha256` pins the exact hog binary on top of `hog-version`.
