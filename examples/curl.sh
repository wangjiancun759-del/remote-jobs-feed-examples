#!/usr/bin/env bash
# Run Remote Jobs Feed (Remote OK, We Work Remotely & Jobicy) and print one line per job.
# Usage: APIFY_TOKEN=... ./curl.sh
# Needs: curl. jq is optional (used only to format the output).
set -euo pipefail
: "${APIFY_TOKEN:?Set APIFY_TOKEN (Apify Console > Settings > API & Integrations)}"

ACTOR="duongtuanvu1111~remote-jobs-feed"

# Starts a run, waits for it to finish (up to 300 s) and returns the dataset items as JSON.
# onlyNew: true would return only jobs not returned before (direct API runs share one memory).
curl -sS --fail-with-body -X POST \
  "https://api.apify.com/v2/acts/${ACTOR}/run-sync-get-dataset-items" \
  -H "Authorization: Bearer ${APIFY_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
        "keywords": ["python", "django"],
        "categories": ["programming"],
        "regions": ["Europe"],
        "maxJobsPerSource": 5,
        "includeDescription": false,
        "onlyNew": false
      }' \
  | if command -v jq >/dev/null; then
      jq -r '.[] | if .status == "ok"
                   then "\(.sourceName)\t\(.company)\t\(.title)\t\(.location)\t\(.compensation // "-")\t\(.url)"
                   else "ERROR \(.source): \(.error)" end'
    else
      cat
    fi
