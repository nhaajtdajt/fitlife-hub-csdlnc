import { client } from "./client.js";

export const branchApi = {
  listBranches: (params, signal) => client.get("/chi-nhanh", { params, signal }),
  createBranch: (data) => client.post("/chi-nhanh", data),
  replaceBranch: ({ MaCN, ...data }) => client.put(`/chi-nhanh/${MaCN}`, data),
};
