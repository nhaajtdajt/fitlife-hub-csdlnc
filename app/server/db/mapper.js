// Các mốc thời gian trong DB là giờ Việt Nam. Driver đọc chúng với useUTC: true.
const converters = {
  Date: (value) => value.toISOString().slice(0, 10),
  Time: (value) => value.toISOString().slice(11, 16),
  DateTime2: (value) => value.toISOString().slice(0, 19),
  BigInt: Number,
  Decimal: Number,
};

export function mapRecordsets(recordsets) {
  return recordsets.map((rows) => {
    const conversions = [];
    for (const column of Object.values(rows.columns)) {
      const type = typeof column.type === "function" ? column.type : column.type?.type;
      const convert = converters[type?.name];
      if (convert) conversions.push([column.name, convert]);
    }

    return rows.map((row) => {
      const result = { ...row };
      for (const [name, convert] of conversions) {
        if (result[name] != null) result[name] = convert(result[name]);
      }
      return result;
    });
  });
}
