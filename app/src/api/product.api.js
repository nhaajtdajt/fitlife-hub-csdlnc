import { client } from "./client.js";

export const productApi = {
  getCatalog: (params, signal) => client.get("/danh-muc", { params, signal }),
  createProduct: (data) => client.post("/san-pham", data),
  replaceProduct: ({ MaHM, ...data }) => client.put(`/san-pham/${MaHM}`, data),
};
