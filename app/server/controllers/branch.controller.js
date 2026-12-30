import * as service from "../services/branch.service.js";

export async function listBranches(req, res) {
  const result = await service.listBranches();
  res.json(result);
}

export async function createBranch(req, res) {
  const result = await service.saveBranch(req.validated);
  res.json(result);
}

export async function replaceBranch(req, res) {
  const result = await service.saveBranch(req.validated);
  res.json(result);
}
