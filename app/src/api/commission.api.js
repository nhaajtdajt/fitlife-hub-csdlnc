import { client } from "./client.js";

export const commissionApi = {
  getCommissions: (params, signal) => client.get("/hoa-hong", { params, signal }),
  getCommissionRates: (params, signal) => client.get("/hoa-hong/muc", { params, signal }),
  setCommissionRate: (data) => client.post("/hoa-hong/doi-muc", data),
};
