import { describe, it, expect } from "vitest";
import { nextFocusIndex } from "../src/modalFocus";
import { mayVisit } from "../src/policy";
describe("accessible admin presentation", () => {
  it("dialog keyboard focus wraps in both directions", () => {
    expect(nextFocusIndex(2, 3, false)).toBe(0);
    expect(nextFocusIndex(0, 3, true)).toBe(2);
    expect(nextFocusIndex(-1, 3, false)).toBe(0);
    expect(nextFocusIndex(0, 0, false)).toBe(-1);
  });
  it("presentation changes cannot grant restricted pages", () => {
    expect(mayVisit(["dashboard.read"], "players")).toBe(false);
    expect(mayVisit([], "dashboard")).toBe(false);
  });
});
