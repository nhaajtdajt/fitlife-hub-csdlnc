import * as service from "../services/employee.service.js";

export async function listEmployees(req, res) {
  const result = await service.listEmployees(req.validated);
  res.json(result);
}

export async function getEmployeeProfile(req, res) {
  const result = await service.getEmployeeProfile(req.validated);
  res.json(result);
}

export async function hireEmployee(req, res) {
  const result = await service.hireEmployee(req.validated);
  res.json(result);
}

export async function updateEmployee(req, res) {
  const result = await service.updateEmployee(req.validated);
  res.json(result);
}

export async function transferTrainer(req, res) {
  const result = await service.transferTrainer(req.validated);
  res.json(result);
}

export async function terminateEmployment(req, res) {
  const result = await service.terminateEmployment(req.validated);
  res.json(result);
}
