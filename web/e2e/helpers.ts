import { test as base, expect, type Page } from "@playwright/test";

export const PASSWORD = "browser-tests"; // only for the test database, see backend/tests/e2e_server.py

/** Every test fails if the security headers of the web server block something that the app needs. */
export const test = base.extend<{ nothingBlocked: void }>({
  nothingBlocked: [
    async ({ page }, use) => {
      const blocked: string[] = [];
      page.on("console", (message) => message.text().includes("Content Security Policy") && blocked.push(message.text()));
      await use();
      expect(blocked).toEqual([]);
    },
    { auto: true },
  ],
});

export async function signIn(page: Page, username: "viewer" | "analyst" | "admin") {
  await page.goto("/");
  await page.getByLabel("Username").fill(username);
  await page.getByLabel("Password").fill(PASSWORD);
  await page.getByRole("button", { name: "Sign in" }).click();
  await expect(page.getByRole("heading", { name: "Message risk screening" })).toBeVisible();
}

/** Console errors and requests to other sites. Both must stay empty: the app has to work without internet. */
export function watch(page: Page) {
  const problems: string[] = [];
  page.on("console", (message) => ["error", "warning"].includes(message.type()) && problems.push(message.text()));
  page.on("pageerror", (error) => problems.push(error.message));
  page.on("request", (request) => !/^(http:\/\/localhost:5174\/|data:|blob:)/.test(request.url()) && problems.push(`request to ${request.url()}`));
  return problems;
}
