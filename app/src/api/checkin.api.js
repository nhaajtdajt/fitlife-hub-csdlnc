import { client } from "./client.js";

export const checkinApi = {
  checkIn: (data) => client.post("/cong/vao", data),
  checkOut: (data) => client.post("/cong/ra", data),
  listPresentMembers: (params, signal) => client.get("/cong/hien-dien", { params, signal }),
};
