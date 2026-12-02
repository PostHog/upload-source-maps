#!/usr/bin/env bash
# Runs before hog is installed, so a job that can't log in downloads nothing.
set -euo pipefail

# hog trades the job's OIDC token for a PostHog token, which needs `permissions: id-token: write`.
# Pull requests from forks never get one, so they pass without an upload. Any other job without a
# token is missing the permission, and fails so the missing source maps don't go unnoticed.
if [ -z "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ] || [ -z "${ACTIONS_ID_TOKEN_REQUEST_TOKEN:-}" ]; then
    if [ "${FORK_PULL_REQUEST:-}" = true ]; then
        echo "::warning title=No source maps uploaded::Pull requests from forks get no OIDC token, so no source maps were uploaded."
        exit 0
    fi
    echo "::error title=No OIDC token::The job has no OIDC token. Add \`permissions: id-token: write\` to the job, and run \`hog ci setup --scope error_tracking:write\` once so PostHog trusts this repository."
    exit 1
fi

echo "available=true" >>"$GITHUB_OUTPUT"
