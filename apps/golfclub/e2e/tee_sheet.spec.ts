import { expect, test, type Page } from '@playwright/test';

const demoUrl = process.env.GOLF_DEMO_URL ?? 'https://refuge-golfclub-demo.web.app';
const apiBase = (process.env.GOLF_API_BASE ?? 'https://demo.refugesite.com').replace(/\/$/, '');
const slotId = 'cedar-0750';

test('two browsers share the 7:50 tee time and a reload keeps it', async ({ browser }) => {
  const extras: string[] = [];
  const contextA = await browser.newContext();
  const contextB = await browser.newContext();
  const pageA = await contextA.newPage();
  const pageB = await contextB.newPage();

  try {
    await openSheet(pageA);
    await openSheet(pageB);

    const before = await countFor(pageB, '7:50 AM');
    await pageA.getByRole('button', { name: 'Sign up for 7:50 AM' }).click();
    await expect(pageA.getByRole('button', { name: 'Signed up for 7:50 AM' })).toBeVisible();

    await pageB.reload();
    await expect.poll(() => countFor(pageB, '7:50 AM')).toBe(before + 1);

    let count = before + 1;
    let guard = 0;
    while (count < 4 && guard < 4) {
      guard += 1;
      const clientId = `pw-fill-${Date.now()}-${guard}`;
      extras.push(clientId);
      const response = await pageB.request.post(
        `${apiBase}/api/v1/clubs/cedar-hollow/slots/${slotId}/signup`,
        { data: { clientId, displayName: `Lane ${guard}` } },
      );
      const raw = await response.text();
      expect(response.status(), raw).toBe(200);
      const body = JSON.parse(raw) as { count?: number };
      count = body.count ?? count + 1;
    }

    await pageA.reload();
    await enableSemantics(pageA);
    await expect(pageA.getByText('Loading the tee sheet.')).toHaveCount(0);
    await expect(pageA.getByLabel(/7:50 AM Full/)).toBeVisible();
    await expect(pageA.getByRole('button', { name: 'Signed up for 7:50 AM' })).toBeVisible();
    await pageA.reload();
    await enableSemantics(pageA);
    await expect(pageA.getByRole('button', { name: 'Signed up for 7:50 AM' })).toBeVisible();
  } finally {
    await contextA.close();
    await contextB.close();
    for (const clientId of extras) {
      await fetch(`${apiBase}/api/v1/clubs/cedar-hollow/slots/${slotId}/signup`, {
        method: 'DELETE',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ clientId }),
      });
    }
  }
});

async function openSheet(page: Page): Promise<void> {
  await page.goto(demoUrl);
  await enableSemantics(page);
}

async function enableSemantics(page: Page): Promise<void> {
  const title = page.getByText('Cedar Hollow Golf Club');
  const placeholder = page.locator('flt-semantics-placeholder');
  await expect(placeholder.or(title)).toBeVisible({ timeout: 20000 });
  if (await placeholder.count()) {
    await page.evaluate(() => {
      document
        .querySelector('flt-semantics-placeholder')
        ?.dispatchEvent(new MouseEvent('click', { bubbles: true }));
    });
  }
  await expect(title).toBeVisible();
}

async function countFor(page: Page, label: string): Promise<number> {
  await enableSemantics(page);
  const node = page.getByLabel(new RegExp(`${label} count \\d+ of \\d+`)).first();
  await expect(node).toBeVisible();
  const source =
    (await node.getAttribute('aria-label')) ?? (await node.innerText());
  const match = source.match(/count (\d+) of (\d+)/);
  if (match == null) {
    throw new Error(`No n/4 count near ${label}. Saw: ${source}`);
  }
  return Number(match[1]);
}
