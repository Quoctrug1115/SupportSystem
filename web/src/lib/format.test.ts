import { expect, test } from "vitest";
import { certificateCode, clock, number, percent, signed } from "./format";

test("signed numbers use a real minus sign and no sign for zero", () => {
  expect(signed(3)).toBe("+3");
  expect(signed(-2)).toBe("−2");
  expect(signed(0)).toBe("0");
  expect(signed(-0.0004, 3)).toBe("0.000"); // rounds to zero, so it must not say −0.000
  expect(signed(-1234.5, 1)).toBe("−1,234.5");
});

test("numbers and shares", () => {
  expect(number(1019)).toBe("1,019");
  expect(number(0.04375, 3)).toBe("0.044");
  expect(percent(0.0033, 2)).toBe("0.33%");
});

test("the code of a certificate is short enough to compare", () => {
  expect(certificateCode("E4ACD315B5830BE288C4421A45B3FBE0712453470A23C4510D5F5F0EE6141538")).toBe("E4AC D315 B583 0BE2 88C4");
});

test("simulated time", () => {
  expect(clock(0)).toBe("0:00:00");
  expect(clock(7385)).toBe("2:03:05");
});
