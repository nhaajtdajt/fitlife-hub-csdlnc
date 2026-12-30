import * as service from "../services/report.service.js";

export async function getRevenue(req, res) {
  const result = await service.getRevenue(req.validated);
  res.json(result);
}

export async function getRevenueByPeriod(req, res) {
  const result = await service.getRevenueByPeriod(req.validated);
  res.json(result);
}

export async function getOccupancy(req, res) {
  const result = await service.getOccupancy(req.validated);
  res.json(result);
}
