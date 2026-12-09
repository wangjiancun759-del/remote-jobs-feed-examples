# remote-jobs-feed-examples

Examples for calling the [Remote Jobs Feed](https://apify.com/duongtuanvu1111/remote-jobs-feed) Apify actor (Remote OK, We Work Remotely & Jobicy) from your own code and automation tools.

The actor reads three remote job boards and returns one row per job:

- it uses each board's official public API or RSS feed (no browser, no proxies, no login),
- every job has the same fields: `company`, `title`, `source`, `sourceName`, `category`, `tags`, `location`, `worldwide`, `employmentType`, `compensation`, `salaryMin`, `salaryMax`, `salaryCurrency`, `salaryPeriod`, `postedAt`, `expiresAt`, `url`, `descriptionMarkdown`, `attribution` and more,
- the same job on two boards is returned once,
- with `onlyNew: true` it returns only jobs that earlier runs did not return, so a daily schedule becomes a feed of new remote jobs.

This repo contains only examples. The actor itself runs on Apify.

## Quick start

1. Create a free Apify account and copy your API token from **Console > Settings > API & Integrations**.
2. Export it. Never commit it.

   ```bash
   export APIFY_TOKEN=your_token_here
   ```

3. Run one of the examples:

   ```bash
   ./examples/curl.sh                                   # curl (+ jq if installed)

   pip install apify-client
   python examples/python_example.py                    # Python

   npm install apify-client
   node examples/javascript_example.mjs                 # Node.js 18+
   ```

Example input:

```json
{
    "keywords": ["python", "django"],
    "sources": ["remoteok", "weworkremotely", "jobicy"],
    "categories": ["programming"],
    "regions": ["Europe"],
    "onlyNew": true,
    "maxJobsPerSource": 15,
    "includeDescription": false
}
```

All fields are optional. `keywords` defaults to `["python"]`; send `[]` to keep every job. `regions` keeps jobs restricted to that place and jobs open worldwide.

## What is in here

| Path | What it does |
|---|---|
| [`examples/curl.sh`](examples/curl.sh) | Runs the actor synchronously and prints one line per job |
| [`examples/python_example.py`](examples/python_example.py) | Same with the `apify-client` Python package |
| [`examples/javascript_example.mjs`](examples/javascript_example.mjs) | Same with the `apify-client` npm package |
| [`n8n/workflow.json`](n8n/workflow.json) | n8n workflow: daily schedule, run the actor, drop error rows, post each job to Slack |
| [`INTEGRATION.md`](INTEGRATION.md) | Step-by-step setup for n8n, Make, Zapier/webhooks, Google Sheets and plain cron |

## Good to know

- `onlyNew` memory is kept in a key-value store named `remote-jobs-feed-state` in your account, one key per saved Apify task. Runs started directly through the API without a task (including these examples) share one memory.
- The first `onlyNew` run returns the current matching jobs, up to `maxJobsPerSource` per board. Matching jobs cut by that cap are treated as seen.
- A board that is down becomes one row with `status: "error"`; the other boards still deliver. Filter on `status == "ok"` before you post anywhere.
- We Work Remotely publishes no salary, and Remote OK publishes no category or employment type, so those fields are `null` for those boards.
- The boards ask you to credit them when you show their jobs: display `attribution` (or `sourceName`) and link to `url`. Do not pass the jobs on to other job aggregators.
- Price: about $1.50 per 1,000 jobs returned. With `onlyNew` on you pay only for new jobs; filtered-out jobs are not charged.

## Links

- Actor page: https://apify.com/duongtuanvu1111/remote-jobs-feed
- Actor ID for the API: `duongtuanvu1111~remote-jobs-feed`
- Apify API docs: https://docs.apify.com/api/v2
- apify-client for Python: https://docs.apify.com/api/client/python
- apify-client for JavaScript: https://docs.apify.com/api/client/js
