import { client } from "./client.js";

export const inventoryApi = {
  openStock: (data) => client.post("/kho", data),
  adjustStock: ({ MaCN, MaHM, ...data }) => client.patch(`/kho/${MaCN}/${MaHM}`, data),
  closeStock: ({ MaCN, MaHM }) => client.delete(`/kho/${MaCN}/${MaHM}`),
};
