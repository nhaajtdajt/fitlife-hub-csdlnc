import { getPool } from "./connection.js";
import { mapRecordsets } from "./mapper.js";
import { mapSqlError } from "./sqlErrorMapper.js";

export async function executeProcedure(name, values = {}, types = {}) {
  let result;
  try {
    const pool = await getPool();
    const request = pool.request();
    for (const [key, type] of Object.entries(types)) {
      // Bỏ qua tham số thiếu để SQL áp dụng mặc định. null là SQL NULL.
      if (values[key] !== undefined) request.input(key, type, values[key]);
    }
    result = await request.execute(`dbo.${name}`);
  } catch (error) {
    throw mapSqlError(error);
  }

  return mapRecordsets(result.recordsets);
}
