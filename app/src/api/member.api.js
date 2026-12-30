import { client } from "./client.js";

export const memberApi = {
  getMember: (params, signal) => client.get("/hoi-vien", { params, signal }),
  findMember: (data) => client.post("/hoi-vien/tra-cuu", data),
  registerMember: (data) => client.post("/hoi-vien/dang-ky", data),
  updateMember: (data) => client.patch("/hoi-vien/cap-nhat", data),
  getPointHistory: (params, signal) => client.get("/hoi-vien/lich-su-diem", { params, signal }),
  listExpiringMemberships: (params, signal) => client.get("/hoi-vien/sap-het-han", { params, signal }),
  listInactiveMembers: (params, signal) => client.get("/hoi-vien/lau-chua-quay-lai", { params, signal }),
  getTierDistribution: (params, signal) => client.get("/hang", { params, signal }),
};
