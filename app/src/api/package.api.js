import { client } from "./client.js";

export const packageApi = {
  listPackages: (params, signal) => client.get("/goi", { params, signal }),
  createPackage: (data) => client.post("/goi/them", data),
  updatePackage: (data) => client.patch("/goi/sua", data),
};
