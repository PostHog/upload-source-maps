#!/usr/bin/env bash
set -euo pipefail

if [ -n "${INPUT_PROJECT_ID:-}" ]; then
    export HOG_PROJECT_ID="$INPUT_PROJECT_ID"
fi
if [ -n "${INPUT_HOST:-}" ]; then
    export HOG_HOST="$INPUT_HOST"
fi

# --kind js keeps v2's behavior: only JavaScript bundles and their source maps, as
# `posthog-cli sourcemap process` did. Without it, hog also uploads native debug files it finds.
args=(error-tracking process --kind js -o text)
# Without a directory, hog reads errorTracking.sources from posthog.json.
if [ -n "${INPUT_DIRECTORY:-}" ]; then
    args+=("$INPUT_DIRECTORY")
fi
if [ -n "${INPUT_RELEASE_NAME:-}" ]; then
    args+=(--release-name "$INPUT_RELEASE_NAME")
fi
if [ -n "${INPUT_RELEASE_VERSION:-}" ]; then
    args+=(--release-version "$INPUT_RELEASE_VERSION")
fi
if [ -n "${INPUT_BUILD:-}" ]; then
    args+=(--build "$INPUT_BUILD")
fi
if [ "${INPUT_DELETE_AFTER_UPLOAD:-}" = true ]; then
    args+=(--delete-after)
fi
if [ "${INPUT_SKIP_SSL_VERIFICATION:-}" = true ]; then
    args+=(--skip-ssl-verification)
fi
if [ -n "${INPUT_BATCH_SIZE:-}" ]; then
    args+=(--batch-size "$INPUT_BATCH_SIZE")
fi

"$HOG" "${args[@]}"
