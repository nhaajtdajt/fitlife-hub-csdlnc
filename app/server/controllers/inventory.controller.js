import * as service from "../services/inventory.service.js";

export async function openStock(req, res) {
  const result = await service.adjustStock({ ...req.validated, TacVu: "open" });
  res.json(result);
}

export async function adjustStock(req, res) {
  const result = await service.adjustStock({ ...req.validated, TacVu: "adjust" });
  res.json(result);
}

export async function closeStock(req, res) {
  const result = await service.adjustStock({ ...req.validated, TacVu: "close", Luong: 0 });
  res.json(result);
}
