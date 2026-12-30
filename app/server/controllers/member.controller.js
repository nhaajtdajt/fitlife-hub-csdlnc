import * as service from "../services/member.service.js";

export async function getMember(req, res) {
  const result = await service.findMember(req.validated);
  res.json(result);
}

export async function findMember(req, res) {
  const result = await service.findMember(req.validated);
  res.json(result);
}

export async function registerMember(req, res) {
  const result = await service.registerMember(req.validated);
  res.json(result);
}

export async function updateMember(req, res) {
  const result = await service.updateMember(req.validated);
  res.json(result);
}

export async function getPointHistory(req, res) {
  const result = await service.getPointHistory(req.validated);
  res.json(result);
}

export async function listExpiringMemberships(req, res) {
  const result = await service.listExpiringMemberships(req.validated);
  res.json(result);
}

export async function listInactiveMembers(req, res) {
  const result = await service.listInactiveMembers(req.validated);
  res.json(result);
}

export async function getTierDistribution(req, res) {
  const result = await service.getTierDistribution();
  res.json(result);
}
