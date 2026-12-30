import * as service from "../services/invoice.service.js";

export async function checkout(req, res) {
  const result = await service.checkout(req.validated);
  res.json(result);
}

export async function getInvoices(req, res) {
  const result = await service.getInvoices(req.validated);
  res.json(result);
}
