# Integration guide

How to get new remote jobs from Remote OK, We Work Remotely and Jobicy delivered to Slack, a spreadsheet or your own system, using the [Remote Jobs Feed](https://apify.com/duongtuanvu1111/remote-jobs-feed) actor.

All options below rely on the same facts:

- Each result row is one job, with the same fields for all three boards (`company`, `title`, `source`, `sourceName`, `location`, `worldwide`, `compensation`, `postedAt`, `url`, `attribution`, ...).
- With `"onlyNew": true`, a run returns only jobs that earlier runs did not return. On a day without new jobs the result is an empty array. The first run returns the current matching jobs.
- `onlyNew` memory is kept per saved Apify task, in a key-value store named `remote-jobs-feed-state` in your account. Runs started straight from the API without a task share one memory. Use one saved task per feed, or one direct-call input per feed.
- A board that fails becomes one row with `"status": "error"`. Keep only rows with `"status": "ok"` before you post them.
- `"includeDescription": false` makes rows much smaller. Use it when you only need titles and links.
- When you show the jobs to other people, credit the board: display `attribution` (or `sourceName`) and link to `url`.

Useful API endpoints (send your token as `Authorization: Bearer <APIFY_TOKEN>`):

| What | Endpoint |
|---|---|
| Run and wait for the rows (max 300 s) | `POST https://api.apify.com/v2/acts/duongtuanvu1111~remote-jobs-feed/run-sync-get-dataset-items` |
| Start a run without waiting | `POST https://api.apify.com/v2/acts/duongtuanvu1111~remote-jobs-feed/runs` |
| Rows of the last successful run | `GET https://api.apify.com/v2/acts/duongtuanvu1111~remote-jobs-feed/runs/last/dataset/items?status=SUCCEEDED` |

Get your token in **Apify Console > Settings > API & Integrations**.

## Option 0: schedule inside Apify (recommended base for all options)

1. Open the [actor page](https://apify.com/duongtuanvu1111/remote-jobs-feed) and click **Try for free**.
2. Set your keywords, categories and regions, and turn on **Only new jobs**.
3. Click **Start** once. This first run is the baseline and returns the current matching jobs.
4. Click **Save as a new task**. Give it a name such as `python-remote-europe-daily`. The task now has its own `onlyNew` memory.
5. Go to **Schedules > Create new**, choose daily at a fixed hour, and add the task.

Now Apify checks the boards every day and each run contains only new jobs. The sections below send them somewhere you will see them.

## n8n

Import [`n8n/workflow.json`](n8n/workflow.json), or build it yourself:

1. In n8n, create a credential of type **Header Auth**. Set **Name** to `Authorization` and **Value** to `Bearer <your Apify token>`.
2. Add a **Schedule Trigger** node: every day, at 07:00.
3. Add an **HTTP Request** node:
   - Method: `POST`
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~remote-jobs-feed/run-sync-get-dataset-items`
   - Authentication: Generic Credential Type, then Header Auth, then the credential from step 1
   - Send Body: on, Body Content Type: JSON, Specify Body: Using JSON
   - JSON: `{"keywords": ["python", "django"], "categories": ["programming"], "regions": ["Europe"], "onlyNew": true, "maxJobsPerSource": 15, "includeDescription": false}`
   - Options, Timeout: `310000` (the sync endpoint waits up to 300 seconds)

   n8n turns each row of the returned array into one item. If there are no new jobs, the array is empty and the workflow stops here.
4. Add an **IF** node with the string condition `{{ $json.status }}` **is equal to** `ok`. This drops the error row a failed board produces. Add a second condition such as `{{ $json.worldwide }}` is true if you only want work-from-anywhere jobs.
5. On the true branch, add a **Slack** node (Send Message) with the text:

   ```
   {{ $json.title }} at {{ $json.company }} ({{ $json.location || 'worldwide' }})
   {{ $json.compensation || '' }}
   {{ $json.url }} ({{ $json.sourceName }})
   ```

6. After importing the JSON file, open the HTTP Request and Slack nodes and select your own credentials. The file contains placeholders (`REPLACE_WITH_YOUR_CREDENTIAL_ID`) instead of real credentials. Change the keywords, regions and Slack channel, then activate the workflow.

This workflow calls the actor directly, so it uses the shared API memory. If you prefer to keep the schedule in Apify (Option 0), replace the HTTP Request with a GET to the "rows of the last successful run" endpoint and run the n8n workflow an hour after the Apify schedule. That endpoint returns the last successful run of the actor in your account, whichever task started it, so it fits best when you have one feed.

## Make

1. Create a scenario and set its schedule to **Every day** at a fixed time.
2. Add **HTTP > Make a request**:
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~remote-jobs-feed/run-sync-get-dataset-items`
   - Method: `POST`
   - Headers: `Authorization` = `Bearer <your Apify token>`
   - Body type: Raw, Content type: JSON (application/json)
   - Request content: `{"keywords": ["python"], "regions": ["Europe"], "onlyNew": true, "maxJobsPerSource": 15, "includeDescription": false}`
   - Parse response: Yes
   - Timeout: 300
3. Run the module once so Make learns the response structure.
4. Add **Flow Control > Iterator** and map the response **Data** array into it. Each bundle is now one job.
5. Click the link after the Iterator and add a **filter**: `status` **Equal to** `ok`. Optionally add `salaryMin` **Exists**, or `worldwide` **Equal to** `true`.
6. Add **Slack > Create a Message** and map `title`, `company`, `location`, `url` and `sourceName` into the text.
7. Save and turn the scenario on.

Make also has an official Apify app. With it you can use **Watch Actor Runs** on the task from Option 0, then **Get Dataset Items**, instead of the HTTP module. That way the task's own `onlyNew` memory is used.

## Zapier, or any webhook receiver, via Apify integrations

This keeps the schedule in Apify (Option 0) and pushes to the other tool when a run finishes.

Zapier:

1. Create a Zap. As the trigger, choose the **Apify** app and the **Finished Task Run** event, connect your Apify account, and select the task from Option 0.
2. Add the action **Apify > Fetch Dataset Items** and map the dataset ID from the trigger.
3. If the step returns several rows at once, add **Looping by Zapier** so each job is handled separately. Add **Filter by Zapier**: continue only if `status` is `ok`.
4. Add **Slack > Send Channel Message**, **Gmail > Send Email** or any other action, using `title`, `company`, `location`, `url` and `sourceName`.

Plain webhook (your own job board, a Telegram bot, a Slack workflow webhook, etc.):

1. Open the task from Option 0 and go to the **Integrations** tab.
2. Add an **HTTP webhook**. Set the event to **Run succeeded** and the URL to your endpoint.
3. Apify sends a JSON payload that includes `resource.defaultDatasetId`. Your endpoint then fetches `https://api.apify.com/v2/datasets/<defaultDatasetId>/items` with your token. With `onlyNew` on, every `ok` row is a job you have not received before, so you can insert them into your database keyed on `source` + `jobId`. If you publish them, show the `attribution` line and link to `url`.

The same **Integrations** tab also lists ready-made Slack and email integrations. They send one message when the run finishes, not one per job, so use them as a "new jobs are in" notice.

## Google Sheets

Simplest way: use the Apify Google Sheets integration.

1. Open the task from Option 0, go to **Integrations**, and add **Google Sheets** (connect your Google account when asked).
2. Choose the spreadsheet and set it to append the run's rows after each successful run.
3. Turn off **Include description** in the task so cells stay readable.

With `onlyNew` on, the sheet becomes a growing log of every new remote job, one row per job, with `postedAt` for sorting, `salaryMin`/`salaryMax` for filtering and `url` for clicking through. With it off, each run appends a snapshot, which suits market research (which roles, which regions, published salaries) better than alerts.

Alternative without an integration: in n8n or Make, follow the steps above and replace the Slack node with **Google Sheets > Append row**, mapping the fields you want.

Do not paste a URL that contains `?token=` into a spreadsheet formula such as `IMPORTDATA`. Anyone with access to the sheet could read your token.

## Plain cron + curl

For a server you already have. No other tool needed.

1. Save [`examples/curl.sh`](examples/curl.sh) or the script below as `/usr/local/bin/new-remote-jobs.sh`, and make it executable.

   ```bash
   #!/usr/bin/env bash
   set -euo pipefail
   rows=$(curl -sS --fail-with-body -X POST \
     "https://api.apify.com/v2/acts/duongtuanvu1111~remote-jobs-feed/run-sync-get-dataset-items" \
     -H "Authorization: Bearer ${APIFY_TOKEN}" \
     -H "Content-Type: application/json" \
     -d '{"keywords": ["python"], "regions": ["Europe"], "onlyNew": true, "maxJobsPerSource": 15, "includeDescription": false}')
   jobs=$(echo "$rows" | jq -r '.[] | select(.status == "ok") | "\(.title) at \(.company) (\(.location))\n  \(.url) via \(.sourceName)"')
   if [ -n "$jobs" ]; then
     echo "$jobs" | mail -s "New remote jobs" you@example.com
   fi
   ```

2. Put the token in a file only your user can read, for example `~/.apify_token` with `chmod 600`.
3. Add a crontab line with `crontab -e`:

   ```
   0 7 * * * APIFY_TOKEN=$(cat ~/.apify_token) /usr/local/bin/new-remote-jobs.sh
   ```

4. Make sure `jq` and a working `mail` command are installed, or replace `mail` with a `curl` POST to a Slack incoming webhook.

The run uses the shared API memory, so keep one input per script.
