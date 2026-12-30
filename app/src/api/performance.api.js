import { client } from "./client.js";

export const performanceApi = {
  comparePlans: (params, signal) => client.get("/so-sanh", { params, signal }),
  compareCommissions: (params, signal) => client.get("/so-sanh/hoa-hong", { params, signal }),
};
