import * as service from "../services/commission.service.js";

export async function getCommissions(req, res) {
  const result = await service.getCommissions(req.validated);
  res.json(result);
}

export async function getCommissionRates(req, res) {
  const result = await service.getCommissionRates(req.validated);
  res.json(result);
}

export async function setCommissionRate(req, res) {
  const result = await service.setCommissionRate(req.validated);
  res.json(result);
}
