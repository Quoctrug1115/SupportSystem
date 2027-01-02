// Changing the rules. Runs after all other tests, because new rules count for everyone.

import { expect } from "@playwright/test";
import { signIn, test } from "./helpers";

test("switch a rule off, see it in the results and in the audit log", async ({ page }) => {
  await signIn(page, "admin");
  await page.goto("/guide");
  await page.getByRole("button", { name: "Change rules" }).click();
  await page.getByRole("checkbox", { name: "Contains a link or a QR code" }).uncheck();
  await page.getByLabel("Why are you changing the rules?").fill("Links alone say little");
  await page.getByRole("button", { name: "Save as new version" }).click();
  await expect(page.getByText("Rules v2-r2 are now in use.")).toBeVisible();

  await page.goto("/");
  await page.getByRole("button", { name: "Fake bank asking for an OTP, in Vietnamese" }).click();
  await page.getByRole("button", { name: "Analyze sample" }).click();
  const signs = page.getByRole("region", { name: "Scam warning signs" });
  await expect(signs.getByText("Asks for a code, password or card details")).toBeVisible();
  await expect(signs.getByText("Contains a link or a QR code")).toHaveCount(0);

  await page.goto("/audit");
  await expect(page.getByRole("row", { name: /Rules changed/ })).toContainText("v2-r2");
});
