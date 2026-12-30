import * as service from "../services/package.service.js";

export async function listPackages(req, res) {
  const result = await service.listPackages(req.validated);
  res.json(result);
}

export async function createPackage(req, res) {
  const result = await service.createPackage(req.validated);
  res.json(result);
}

export async function updatePackage(req, res) {
  const result = await service.updatePackage(req.validated);
  res.json(result);
}
