"""Run Remote Jobs Feed (Remote OK, We Work Remotely & Jobicy) and print the jobs it returns.

pip install apify-client
APIFY_TOKEN=... python python_example.py
"""
import os

from apify_client import ApifyClient

client = ApifyClient(os.environ["APIFY_TOKEN"])

run_input = {
    "keywords": ["python", "django"],
    "categories": ["programming"],
    "regions": ["Europe"],  # also keeps jobs open worldwide
    "sources": ["remoteok", "weworkremotely", "jobicy"],
    "maxJobsPerSource": 5,
    "includeDescription": False,
    # True: return only jobs not returned by earlier runs. Direct API runs share one memory.
    "onlyNew": False,
}

# Starts the run and waits for it to finish.
run = client.actor("duongtuanvu1111/remote-jobs-feed").call(run_input=run_input)

for job in client.dataset(run["defaultDatasetId"]).iterate_items():
    if job["status"] != "ok":  # one row per board that failed
        print(f"ERROR {job['source']}: {job['error']}")
        continue
    where = job["location"] or "worldwide"
    pay = f" | {job['compensation']}" if job["compensation"] else ""  # null on We Work Remotely
    print(f"{job['company']}: {job['title']} - {where}{pay}")
    print(f"    posted {job['postedAt']}  {job['url']}  ({job['attribution']})")
