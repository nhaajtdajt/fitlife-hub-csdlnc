import { client } from "./client.js";

export const invoiceApi = {
  checkout: (data) => client.post("/thanh-toan", data),
  getInvoices: (params, signal) => client.get("/hoa-don", { params, signal }),
};
