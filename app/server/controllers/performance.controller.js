import * as service from "../services/performance.service.js";

export async function comparePlans(req, res) {
  const result = await service.comparePlans(req.validated);
  res.json(result);
}

export async function compareCommissions(req, res) {
  const result = await service.compareCommissions(req.validated);
  res.json(result);
}
