// Run Remote Jobs Feed (Remote OK, We Work Remotely & Jobicy) and print the jobs it returns.
//
// npm install apify-client
// APIFY_TOKEN=... node javascript_example.mjs
import { ApifyClient } from 'apify-client';

const client = new ApifyClient({ token: process.env.APIFY_TOKEN });

const input = {
    keywords: ['python', 'django'],
    categories: ['programming'],
    regions: ['Europe'], // also keeps jobs open worldwide
    sources: ['remoteok', 'weworkremotely', 'jobicy'],
    maxJobsPerSource: 5,
    includeDescription: false,
    onlyNew: false, // true: return only jobs not returned by earlier runs (direct API runs share one memory)
};

// Starts the run and waits for it to finish.
const run = await client.actor('duongtuanvu1111/remote-jobs-feed').call(input);
const { items } = await client.dataset(run.defaultDatasetId).listItems();

for (const job of items) {
    if (job.status !== 'ok') { // one row per board that failed
        console.log(`ERROR ${job.source}: ${job.error}`);
        continue;
    }
    const where = job.location || 'worldwide';
    const pay = job.compensation ? ` | ${job.compensation}` : ''; // null on We Work Remotely
    console.log(`${job.company}: ${job.title} - ${where}${pay}`);
    console.log(`    posted ${job.postedAt}  ${job.url}  (${job.attribution})`);
}
