import * as service from "../services/checkin.service.js";

export async function checkIn(req, res) {
  const result = await service.checkIn(req.validated);
  res.json(result);
}

export async function checkOut(req, res) {
  const result = await service.checkOut(req.validated);
  res.json(result);
}

export async function listPresentMembers(req, res) {
  const result = await service.listPresentMembers(req.validated);
  res.json(result);
}
