import { client } from "./client.js";

export const jobApi = {
  completeAppointments: () => client.post("/tac-vu/hoan-thanh-lich", {}),
  closeExpiredVisits: () => client.post("/tac-vu/dong-phien", {}),
  syncBranches: () => client.post("/tac-vu/dong-bo-chi-nhanh", {}),
  resetTiers: () => client.post("/tac-vu/tinh-lai-hang", {}),
};
