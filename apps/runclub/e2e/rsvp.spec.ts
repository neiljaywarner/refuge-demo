import { expect, test, type Page } from '@playwright/test';

const demoUrl = process.env.RUNCLUB_DEMO_URL ?? 'https://refuge-runclub-demo.web.app';
const apiBase = (process.env.RUNCLUB_API_BASE ?? 'https://demo.refugesite.com').replace(
  /\/$/,
  '',
);
const club = 'lakeside-saturday';
const slotId = 'lakeside-sat-easy';

test('two browsers share a Saturday Easy RSVP and a reload keeps it', async ({ browser }) => {
  const contextA = await browser.newContext();
  const contextB = await browser.newContext();
  const pageA = await contextA.newPage();
  const pageB = await contextB.newPage();
  let clientId = '';

  try {
    await openSchedule(pageA);
    await openSchedule(pageB);

    const before = await countFor(pageB, 'Saturday Easy');
    await pageA.getByRole('button', { name: "I'm in for Saturday Easy" }).click();
    await expect(pageA.getByRole('button', { name: 'Going for Saturday Easy' })).toBeVisible();
    clientId = await pageA.evaluate(() => localStorage.getItem('refuge.runclub.clientId') ?? '');
    expect(clientId).not.toBe('');

    await pageB.reload();
    await expect.poll(() => countFor(pageB, 'Saturday Easy')).toBe(before + 1);

    const listed = await pageB.request.get(`${apiBase}/api/v1/clubs/${club}/slots`);
    expect(listed.ok()).toBe(true);
    const body = (await listed.json()) as {
      slots: { id: string; count: number }[];
    };
    const easy = body.slots.find((slot) => slot.id === slotId);
    expect(easy?.count).toBe(before + 1);

    await pageA.reload();
    await enableSemantics(pageA);
    await expect(pageA.getByRole('heading', { name: 'Lakeside Run Club' })).toBeVisible();
    await expect(pageA.getByRole('button', { name: 'Going for Saturday Easy' })).toBeVisible();
  } finally {
    await contextA.close();
    await contextB.close();
    if (clientId !== '') {
      await fetch(`${apiBase}/api/v1/clubs/${club}/slots/${slotId}/signup`, {
        method: 'DELETE',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ clientId }),
      });
    }
  }
});

async function openSchedule(page: Page): Promise<void> {
  await page.goto(demoUrl);
  await enableSemantics(page);
}

async function enableSemantics(page: Page): Promise<void> {
  const title = page.getByRole('heading', { name: 'Lakeside Run Club' });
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
  await expect(page.getByText("Can't reach the server.")).toHaveCount(0);
}

async function countFor(page: Page, label: string): Promise<number> {
  await enableSemantics(page);
  const node = page.getByLabel(new RegExp(`${label} count \\d+ going`)).first();
  await expect(node).toBeVisible();
  const source = (await node.getAttribute('aria-label')) ?? (await node.innerText());
  const match = source.match(/count (\d+) going/);
  if (match == null) {
    throw new Error(`No going count near ${label}. Saw: ${source}`);
  }
  return Number(match[1]);
}
