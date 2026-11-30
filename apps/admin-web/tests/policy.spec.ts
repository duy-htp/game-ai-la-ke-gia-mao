import { describe, it, expect } from "vitest";
import { mayVisit, sections } from "../src/policy";
import { initialDraft, mutationData } from "../src/forms";
describe("route boundaries and session isolation", () => {
  it("viewer can only visit aggregate dashboard", () => {
    for (const section of sections)
      expect(mayVisit(["dashboard.read"], section)).toBe(
        section === "dashboard",
      );
  });
  it("ordinary authenticated players have no routes", () => {
    for (const section of sections) expect(mayVisit([], section)).toBe(false);
  });
  it("catalog access never implies economy adjustment or membership management", () => {
    expect(mayVisit(["catalog.read", "catalog.write"], "administrators")).toBe(
      false,
    );
    expect(mayVisit(["catalog.read"], "economy")).toBe(false);
  });
  it("achievement editor never submits conditions or thresholds", () => {
    const draft = initialDraft("achievements", {
      threshold: 10,
      metric: "wins",
      name_vi: "A",
      name_en: "A",
    });
    expect(draft).not.toHaveProperty("threshold");
    expect(mutationData("achievements", draft)).not.toHaveProperty("metric");
  });
  it("configuration form has no social/reward/security controls", () => {
    const draft = initialDraft("configuration", {
      social_limits_read_only: { max_friends: 200 },
      ssv_enabled: false,
    });
    expect(Object.keys(draft).sort()).toEqual([
      "adjustment_max",
      "announcements_visible",
      "catalog_featured_count",
    ]);
  });
});
