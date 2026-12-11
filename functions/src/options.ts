import { setGlobalOptions } from 'firebase-functions/v2';

/** Production Firestore is in europe-west1; co-location keeps move latency low. */
export const REGION = 'europe-west1';
export const GAME_RUNTIME = process.env.GCLOUD_PROJECT === 'suuuperxo'
  ? 'game-runtime@suuuperxo.iam.gserviceaccount.com'
  : undefined;

// maxInstances caps spend and blast radius if callables are spammed; 10 × 80 concurrent requests is far above launch load.
setGlobalOptions({
  region: REGION,
  maxInstances: 10,
  ...(GAME_RUNTIME ? { serviceAccount: GAME_RUNTIME } : {}),
});
