// What-if in the model lab: change the settings, run again, see what changed.

import { expect, test } from "@playwright/test";
import { signIn } from "./helpers";

test.beforeEach(({ page }) => signIn(page, "analyst"));

test("other thresholds on the same messages, compared with the run before", async ({ page }) => {
  await page.goto("/lab/simulation");
  await expect(page.getByRole("heading", { name: "RUN-001", exact: true })).toBeVisible();
  await page.getByLabel("High from").fill("99");
  await expect(page.getByText("Settings changed.")).toBeVisible();
  await page.getByRole("button", { name: "Run simulation" }).click();

  await expect(page.getByRole("heading", { name: "RUN-001 compared with RUN-002" })).toBeVisible();
  const review = page.getByRole("row", { name: /^To review/ }).first();
  const change = Number((await review.getByRole("cell").last().innerText()).replace("+", ""));
  expect(change).toBeGreaterThan(0); // a higher threshold leaves more to a person
  await expect(page.getByText(`${change} messages changed`)).toBeVisible();

  await page.getByRole("row", { name: /labelled spam/ }).first().click(); // opens the message that changed
  await expect(page.getByRole("dialog").getByRole("heading", { name: /^UCI-/ })).toBeVisible();
  await page.keyboard.press("Escape");

  await page.getByLabel("Note").fill("Too much to review");
  await page.getByRole("button", { name: "Save note" }).click();
  await expect(page.getByText("Note saved for RUN-002.")).toBeVisible();
  await page.reload();
  await page.getByLabel("Show run").selectOption({ label: "RUN-002, by Demo Analyst" });
  await expect(page.getByLabel("Note")).toHaveValue("Too much to review");
});

test("thresholds suggested for the costs, and the same settings with many seeds", async ({ page }) => {
  await page.goto("/lab/simulation");
  await page.getByLabel("missed spam").fill("50");
  await page.getByRole("button", { name: "Suggest thresholds" }).click();
  await expect(page.getByRole("heading", { name: "Thresholds for your costs" })).toBeVisible();
  await expect(page.getByLabel("Low up to")).toHaveValue("2"); // one review / cost 50
  await page.getByRole("button", { name: "Repeat with 30 seeds" }).click();
  await expect(page.getByText("The dot is the average")).toBeVisible();
});
