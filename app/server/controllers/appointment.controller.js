import * as service from "../services/appointment.service.js";

export async function getAvailableSlots(req, res) {
  const result = await service.getAvailableSlots(req.validated);
  res.json(result);
}

export async function createAppointment(req, res) {
  const result = await service.createAppointment(req.validated);
  res.json(result);
}

export async function cancelAppointment(req, res) {
  const result = await service.cancelAppointment(req.validated);
  res.json(result);
}

export async function rateAppointment(req, res) {
  const result = await service.rateAppointment(req.validated);
  res.json(result);
}

export async function getTrainingHistory(req, res) {
  const result = await service.getTrainingHistory(req.validated);
  res.json(result);
}

export async function getTrainerPerformance(req, res) {
  const result = await service.getTrainerPerformance(req.validated);
  res.json(result);
}
