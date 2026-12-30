import { executeProcedure } from "../db/execute.js";

export function completeAppointments() {
  return executeProcedure("C_HoanThanh");
}

export function closeExpiredVisits() {
  return executeProcedure("C_DongPhienQuaHan");
}

export function syncBranches() {
  return executeProcedure("a_DongBoChiNhanh");
}

export function resetTiers() {
  return executeProcedure("b_ResetHangDauNam");
}
