import { client } from "./client.js";

export const appointmentApi = {
  getAvailableSlots: (params, signal) => client.get("/lich-pt/trong", { params, signal }),
  createAppointment: (data) => client.post("/lich-pt/dat", data),
  cancelAppointment: (data) => client.patch("/lich-pt/huy", data),
  rateAppointment: (data) => client.post("/lich-pt/danh-gia", data),
  getTrainingHistory: (params, signal) => client.get("/lich-su-tap", { params, signal }),
  getTrainerPerformance: (params, signal) => client.get("/hieu-suat-pt", { params, signal }),
};
