import { GoogleAuth } from 'google-auth-library';
import { logger } from 'firebase-functions';
import { onMessagePublished } from 'firebase-functions/v2/pubsub';

/** Pub/Sub topic the Cloud Billing budget publishes to (Budgets & alerts → Connect a Pub/Sub topic). */
export const BUDGET_TOPIC = 'budget-alerts';
const PROD_PROJECT = 'suuuperxo';
const PROD_BUDGET_ID = '9eeef12f-fe17-4d99-83b1-e96a0d994d5f';

/** True once actual spend passes the budget. Forecast-only alerts never trip the cap. */
export function budgetExceeded(payload: unknown, project?: string, attributes?: Record<string, string>): boolean {
  if (payload === null || typeof payload !== 'object') return false;
  const { costAmount, budgetAmount, currencyCode } = payload as Record<string, unknown>;
  if (project === PROD_PROJECT && (attributes?.budgetId !== PROD_BUDGET_ID || currencyCode !== 'USD')) return false;
  return typeof costAmount === 'number' && typeof budgetAmount === 'number' && budgetAmount > 0 && costAmount > budgetAmount;
}

/**
 * Delayed budget-triggered billing shutdown: detaches the billing account once the budget is exceeded.
 * The project drops to Spark limits, so Functions stop until billing is re-linked
 * by hand in the console. Data in Firestore is kept.
 */
export const capBilling = onMessagePublished({
  topic: BUDGET_TOPIC,
  ...(process.env.GCLOUD_PROJECT === PROD_PROJECT
    ? { serviceAccount: 'billing-cutoff@suuuperxo.iam.gserviceaccount.com' }
    : {}),
}, async (event) => {
  const payload: unknown = event.data.message.json;
  const project = process.env.GCLOUD_PROJECT;
  if (!project) throw new Error('GCLOUD_PROJECT is not set');
  if (!budgetExceeded(payload, project, event.data.message.attributes)) return;
  const url = `https://cloudbilling.googleapis.com/v1/projects/${project}/billingInfo`;
  const client = await new GoogleAuth({ scopes: 'https://www.googleapis.com/auth/cloud-billing' }).getClient();

  const { data } = await client.request<{ billingEnabled?: boolean }>({ url });
  if (!data.billingEnabled) return;
  logger.warn('Budget exceeded, disabling billing', payload);
  await client.request({ url, method: 'PUT', data: { billingAccountName: '' } });
});
