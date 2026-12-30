import { client } from "./client.js";

export const reportApi = {
  getRevenue: (params, signal) => client.get("/doanh-thu", { params, signal }),
  getRevenueByPeriod: (params, signal) => client.get("/doanh-thu/theo-ky", { params, signal }),
  getOccupancy: (params, signal) => client.get("/lap-day", { params, signal }),
};
