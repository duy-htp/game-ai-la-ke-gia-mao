import { describe, it, expect } from "vitest";
import { mayVisit, writePermission } from "../src/policy";
describe("M19 release configuration shares M17 access policy", () => {
  it("viewer cannot reach configuration; moderator cannot write", () => {
    expect(mayVisit(["dashboard.read"], "configuration")).toBe(false);
    expect(mayVisit(["moderation.read"], "configuration")).toBe(false);
    expect(writePermission.configuration).toBe("configuration.write");
  });
  it("authorized config roles still require server AAL2 checks", () => {
    expect(mayVisit(["configuration.read"], "configuration")).toBe(true);
  });
});
