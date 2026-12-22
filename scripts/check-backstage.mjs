import { pathToFileURL } from 'node:url';

async function json(url, init) {
  const response = await fetch(url, init);
  if (!response.ok) throw new Error(`${url} returned ${response.status}`);
  return response.json();
}

export async function verifyBackstage(baseUrl) {
  await json(`${baseUrl}/.backstage/health/v1/readiness`);
  const auth = await json(`${baseUrl}/api/auth/guest/refresh`, {
    headers: { origin: baseUrl },
  });
  const token = auth?.backstageIdentity?.token;
  if (!token) throw new Error('guest auth did not return a Backstage token');
  const headers = { authorization: `Bearer ${token}` };

  const entities = async filter => {
    const url = new URL('/api/catalog/entities', baseUrl);
    url.searchParams.set('filter', filter);
    return json(url, { headers });
  };

  // File-location entities (templates) are ingested by the catalog's async
  // processing loop, which lags readiness — so poll for them rather than
  // asserting once. (The aws-account below is from an entity provider and is
  // applied immediately, but we poll it too for safety.)
  const required = ['phoenix-environment', 'phoenix-workload', 'phoenix-new-group'];
  // The account is projected by the entity provider's first scheduled scan,
  // which can land a couple of minutes after readiness — give it room.
  const deadline = Date.now() + 240_000;
  let templates = [];
  let account;
  for (;;) {
    templates = await entities('kind=Template');
    const names = new Set(templates.map(entity => entity.metadata?.name));
    const missing = required.filter(name => !names.has(name));
    const accounts = await entities('kind=Resource,spec.type=aws-account');
    account = accounts.find(entity => entity.metadata?.name === 'research-aws-account');
    const accountReady =
      account?.metadata?.annotations?.['phoenix/account-id'] === '111111111111';
    if (missing.length === 0 && accountReady) break;
    if (Date.now() > deadline) {
      if (missing.length) throw new Error(`catalog template missing: ${missing.join(', ')}`);
      throw new Error('Floci registry account was not projected into the catalog');
    }
    await new Promise(resolve => setTimeout(resolve, 2000));
  }
  const accounts = await entities('kind=Resource,spec.type=aws-account');

  const requests = await json(`${baseUrl}/api/orchestrator/requests`, { headers });
  if (!Array.isArray(requests)) throw new Error('orchestrator requests response is not an array');
  return { templates: templates.length, accounts: accounts.length, requests: requests.length };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const baseUrl = process.argv[2];
  if (!baseUrl) throw new Error('usage: check-backstage.mjs <base-url>');
  const result = await verifyBackstage(baseUrl);
  console.log(`Backstage verified: ${result.templates} templates, ${result.accounts} accounts, ${result.requests} orchestration requests`);
}
