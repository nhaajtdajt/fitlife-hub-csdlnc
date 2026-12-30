import * as service from "../services/product.service.js";

export async function getCatalog(req, res) {
  const result = await service.getCatalog(req.validated);
  res.json(result);
}

export async function createProduct(req, res) {
  const result = await service.saveProduct(req.validated);
  res.json(result);
}

export async function replaceProduct(req, res) {
  const result = await service.saveProduct(req.validated);
  res.json(result);
}
