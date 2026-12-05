import { setGlobalOptions } from 'firebase-functions/v2';

/** Must match the Firestore location (eur3): triggers can't cross regions, and co-location keeps move latency low. */
export const REGION = 'europe-west1';

// maxInstances caps spend and blast radius if callables are spammed; 10 × 80 concurrent requests is far above launch load.
setGlobalOptions({ region: REGION, maxInstances: 10 });
