export function parseWordsCsv(source: string): Record<string, unknown>[] {
  if (source.length > 1_000_000) throw new Error("unsafeCsv");
  const rows: string[][] = [];
  let row: string[] = [],
    cell = "",
    quoted = false,
    closed = false;
  const text = source.replace(/^\uFEFF/, "").replace(/\r\n/g, "\n");
  for (let i = 0; i <= text.length; i++) {
    const ch = text[i] ?? "\n";
    if (quoted) {
      if (ch === '"') {
        if (text[i + 1] === '"') {
          cell += '"';
          i++;
        } else {
          quoted = false;
          closed = true;
        }
      } else if (i === text.length) throw new Error("unsafeCsv");
      else cell += ch;
      continue;
    }
    if (ch === '"') {
      if (cell || closed) throw new Error("unsafeCsv");
      quoted = true;
    } else if (ch === "," || ch === "\n") {
      row.push(cell);
      cell = "";
      closed = false;
      if (ch === "\n") {
        if (row.some((v) => v.trim())) rows.push(row);
        row = [];
      }
    } else {
      if (closed) throw new Error("unsafeCsv");
      cell += ch;
    }
  }
  const header = [
    "word_vi",
    "word_en",
    "category_id",
    "difficulty",
    "is_active",
  ];
  if (
    JSON.stringify(rows.shift()) !== JSON.stringify(header) ||
    rows.length < 1 ||
    rows.length > 200
  )
    throw new Error("unsafeCsv");
  return rows.map((r, index) => {
    if (
      r.length !== 5 ||
      r.some((v) => /^[=+@]/.test(v.trim())) ||
      !/^\d+$/.test(r[2]) ||
      !/^[123]$/.test(r[3]) ||
      !["true", "false"].includes(r[4])
    )
      throw new Error(`unsafeCsv:${index + 2}`);
    return {
      word_vi: r[0],
      word_en: r[1],
      category_id: Number(r[2]),
      difficulty: Number(r[3]),
      is_active: r[4] === "true",
    };
  });
}
