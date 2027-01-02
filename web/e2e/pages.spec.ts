// Signing in and out, what each role sees, and every page on a small phone.

import { expect, test } from "@playwright/test";
import { PASSWORD, signIn, watch } from "./helpers";

test("sign in, stay signed in after a reload, sign out", async ({ page }) => {
  await page.goto("/");
  await page.getByLabel("Username").fill("viewer");
  await page.getByLabel("Password").fill("wrong");
  await page.getByRole("button", { name: "Sign in" }).click();
  await expect(page.getByRole("alert")).toHaveText("Wrong username or password.");
  await page.getByLabel("Password").fill(PASSWORD);
  await page.getByRole("button", { name: "Sign in" }).click();
  await expect(page.getByText("Demo Viewer")).toBeVisible();
  await page.reload();
  await expect(page.getByText("Demo Viewer")).toBeVisible();
  await page.getByRole("button", { name: "Sign out" }).click();
  await expect(page.getByRole("heading", { name: "Sign in" })).toBeVisible();
  await page.reload();
  await expect(page.getByRole("heading", { name: "Sign in" })).toBeVisible();
});

test("a viewer can look at simulations but not run them or open the audit log", async ({ page }) => {
  await signIn(page, "viewer");
  await expect(page.getByRole("link", { name: "Audit log" })).toHaveCount(0);
  await page.goto("/audit");
  await expect(page.getByRole("heading", { name: "Message risk screening" })).toBeVisible();
  await page.goto("/lab/simulation");
  await expect(page.getByText("needs the analyst role")).toBeVisible();
  await expect(page.getByRole("button", { name: "Run simulation" })).toBeDisabled();
  await page.goto("/guide");
  await expect(page.getByText("Asks for a code or password")).toBeVisible();
  await expect(page.getByRole("button", { name: "Change rules" })).toHaveCount(0);
});

test("every page fits a small phone, without errors or requests to other sites", async ({ page }) => {
  await page.setViewportSize({ width: 360, height: 780 });
  const problems = watch(page);
  await signIn(page, "admin");
  for (const path of ["/", "/samples", "/guide", "/lab", "/lab/simulation", "/lab/examples", "/privacy", "/audit"]) {
    await page.goto(path);
    await page.waitForLoadState("networkidle");
    const extra = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
    expect(extra, `${path} is wider than the screen`).toBe(0);
  }
  expect(problems).toEqual([]);
});
