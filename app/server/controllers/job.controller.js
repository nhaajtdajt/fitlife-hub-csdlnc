import * as service from "../services/job.service.js";

export async function completeAppointments(req, res) {
  const result = await service.completeAppointments();
  res.json(result);
}

export async function closeExpiredVisits(req, res) {
  const result = await service.closeExpiredVisits();
  res.json(result);
}

export async function syncBranches(req, res) {
  const result = await service.syncBranches();
  res.json(result);
}

export async function resetTiers(req, res) {
  const result = await service.resetTiers();
  res.json(result);
}
