// The four scenarios of the demo, then what a person does with a case.

import { expect } from "@playwright/test";
import { PASSWORD, signIn, test } from "./helpers";

const SCENARIOS = [
  { id: "A", sample: "Everyday English message", action: "No clear warning signs", level: "Low", score: "1", warning: false },
  { id: "B1", sample: "English prize spam", action: "Caution: check the source", level: "High", score: "99", warning: true },
  { id: "B2", sample: "Too short to judge", action: "Review it yourself", level: "Not enough evidence", score: null, warning: false },
  { id: "B3", sample: "Fake bank asking for an OTP, in Vietnamese", action: "Verify the source", level: "Not enough evidence", score: null, warning: true },
];

test.beforeEach(({ page }) => signIn(page, "viewer"));

for (const { id, sample, action, level, score, warning } of SCENARIOS) {
  test(`scenario ${id}: ${sample}`, async ({ page }) => {
    await page.getByRole("button", { name: sample }).click();
    await page.getByRole("button", { name: "Analyze sample" }).click();
    const item = page.getByRole("region", { name: "Selected item" });
    await expect(item.getByRole("heading", { name: sample })).toBeVisible();
    await expect(item.getByText(action)).toBeVisible();
    const spam = item.getByRole("region", { name: "Spam score" });
    await expect(spam.getByText(level, { exact: true })).toBeVisible();
    await expect(spam.getByText("/ 100")).toHaveCount(score === null ? 0 : 1);
    if (score) await expect(spam.getByText(`${score}/ 100`)).toBeVisible();
    await expect(item.getByRole("region", { name: "Scam warning signs" }).getByText("Warning", { exact: true })).toHaveCount(warning ? 1 : 0);
  });
}

test("save a message, clear its text, delete the case", async ({ page }) => {
  await page.getByLabel("Message to check").fill("URGENT! Your account is locked. Call 0900 000 000 to claim your prize");
  await page.getByRole("button", { name: "Analyze sample" }).click();
  const item = page.getByRole("region", { name: "Selected item" });
  await expect(item.getByRole("heading", { name: "Your message" })).toBeVisible(); // until then, another message is selected
  await item.getByRole("button", { name: "Save case" }).click();
  await item.getByText("Checking source").click();
  await item.getByLabel("Reason").fill("I will call the bank myself");
  await item.getByRole("button", { name: "Save case" }).click();
  await page.getByRole("link", { name: "Open" }).click();

  const row = page.getByRole("row", { name: /MSG-001/ });
  await expect(row).toContainText("Checking source");
  await expect(row).toContainText("[PHONE]"); // the number was masked before saving
  const saved = page.getByRole("region", { name: "MSG-001" });
  await expect(saved.getByLabel("Reason")).toHaveValue("I will call the bank myself");

  await saved.getByRole("button", { name: "Clear message" }).click();
  await page.getByRole("dialog").getByRole("button", { name: "Clear message" }).click();
  await expect(saved.getByText("The message text was cleared.")).toBeVisible();
  await expect(row).toContainText("Text cleared");
  await expect(saved.getByText("Checking source")).toBeVisible();

  await saved.getByRole("button", { name: "Delete case" }).click();
  await page.getByRole("dialog").getByRole("button", { name: "Delete case" }).click();
  await expect(page.getByText("No saved cases yet.")).toBeVisible();
});

test("filter the history, select an item, export the log", async ({ page }) => {
  await page.getByRole("button", { name: /Scam warnings/ }).click();
  const rows = page.getByRole("table").getByRole("row");
  await expect(rows).toHaveCount(6); // the heading and the five warnings of the demo session
  await rows.nth(2).click();
  const id = (await rows.nth(2).innerText()).split(/\s/)[0] ?? "";
  await expect(page.getByRole("region", { name: "Selected item" }).getByRole("heading", { name: id })).toBeVisible();
  const download = page.waitForEvent("download");
  await page.getByRole("button", { name: "Export CSV" }).click();
  expect((await download).suggestedFilename()).toBe("messagesafe-RUN-001.csv");
});

test("a list never stays on a page that no longer exists", async ({ page }) => {
  const rows = page.getByRole("table").getByRole("row");
  const next = page.getByRole("button", { name: "Next page" });
  await next.click();
  await next.click();
  await expect(page.getByText("17–24 of 160")).toBeVisible();
  await page.getByRole("button", { name: "Start replay" }).click();
  await expect(rows.nth(1)).toBeVisible({ timeout: 1_500 }); // at once, not only after 16 messages
  await page.getByRole("button", { name: "Pause" }).click();

  // Eleven cases are two pages. Deleting the only case of the second page must lead back to the first.
  const login = await page.request.post("/api/v1/auth/login", { data: { username: "viewer", password: PASSWORD, client: "mobile" } });
  const headers = { Authorization: `Bearer ${(await login.json()).access_token}` };
  for (let i = 0; i < 11; i++) await page.request.post("/api/v1/cases", { headers, data: { text: "See you at the station tonight" } });
  await page.goto("/samples?tab=cases");
  await next.click();
  await expect(rows).toHaveCount(2);
  await rows.nth(1).click();
  await page.getByRole("button", { name: "Delete case" }).click();
  await page.getByRole("dialog").getByRole("button", { name: "Delete case" }).click();
  await expect(rows).toHaveCount(11);
  await page.request.post("/api/v1/reset", { headers });
});

test("the replay lets messages arrive one after another", async ({ page }) => {
  const count = page.getByRole("button", { name: /^Messages/ });
  await expect(count).toContainText("160");
  await page.getByRole("button", { name: "Start replay" }).click();
  await expect(page.getByText(/of 160 messages, simulated time/)).toBeVisible();
  await page.waitForTimeout(700);
  await page.getByRole("button", { name: "Pause" }).click();
  const shown = Number((await count.innerText()).match(/\d+/)?.[0]);
  expect(shown).toBeGreaterThan(2);
  expect(shown).toBeLessThan(40);
  await expect(page.getByRole("button", { name: "Continue" })).toBeVisible();
});
