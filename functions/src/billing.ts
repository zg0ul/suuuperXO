import { GoogleAuth } from 'google-auth-library';
import { logger } from 'firebase-functions';
import { onMessagePublished } from 'firebase-functions/v2/pubsub';

/** Pub/Sub topic the Cloud Billing budget publishes to (Budgets & alerts → Connect a Pub/Sub topic). */
export const BUDGET_TOPIC = 'budget-alerts';

/** True once actual spend passes the budget. Forecast-only alerts never trip the cap. */
export function budgetExceeded(payload: unknown): boolean {
  if (payload === null || typeof payload !== 'object') return false;
  const { costAmount, budgetAmount } = payload as Record<string, unknown>;
  return typeof costAmount === 'number' && typeof budgetAmount === 'number' && budgetAmount > 0 && costAmount > budgetAmount;
}

/**
 * Hard spending cap: detaches the billing account once the budget is exceeded.
 * The project drops to Spark limits, so Functions stop until billing is re-linked
 * by hand in the console. Data in Firestore is kept.
 */
export const capBilling = onMessagePublished(BUDGET_TOPIC, async (event) => {
  const payload: unknown = event.data.message.json;
  if (!budgetExceeded(payload)) return;

  const project = process.env.GCLOUD_PROJECT;
  if (!project) throw new Error('GCLOUD_PROJECT is not set');
  const url = `https://cloudbilling.googleapis.com/v1/projects/${project}/billingInfo`;
  const client = await new GoogleAuth({ scopes: 'https://www.googleapis.com/auth/cloud-billing' }).getClient();

  const { data } = await client.request<{ billingEnabled?: boolean }>({ url });
  if (!data.billingEnabled) return;
  logger.warn('Budget exceeded, disabling billing', payload);
  await client.request({ url, method: 'PUT', data: { billingAccountName: '' } });
});
