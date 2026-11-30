import { describe, it, expect } from "vitest";
import { parseWordsCsv } from "../src/csv";
const header = "word_vi,word_en,category_id,difficulty,is_active\n";
describe("bounded UTF-8 CSV preview", () => {
  it("parses quoted comma and escaped quotes", () =>
    expect(parseWordsCsv(header + '"A, B","A ""quote""",1,2,true')[0]).toEqual({
      word_vi: "A, B",
      word_en: 'A "quote"',
      category_id: 1,
      difficulty: 2,
      is_active: true,
    }));
  it("preserves multiline text for server validation", () =>
    expect(
      parseWordsCsv(header + '"Dòng\nhai",Word,1,1,false')[0].word_vi,
    ).toBe("Dòng\nhai"));
  it("rejects malformed headers, formulas, booleans and missing fields", () => {
    for (const value of [
      "x\n1",
      header + "=CMD(),x,1,1,true",
      header + "A,B,1,1,yes",
      header + "A,B,1",
      header + '"unterminated',
    ])
      expect(() => parseWordsCsv(value)).toThrow();
  });
  it("limits batch size without silently truncating", () =>
    expect(() =>
      parseWordsCsv(header + Array(201).fill("A,B,1,1,true").join("\n")),
    ).toThrow());
});
