import { client } from "./client.js";

export const employeeApi = {
  listEmployees: (params, signal) => client.get("/nhan-vien", { params, signal }),
  getEmployeeProfile: (params, signal) => client.get("/nhan-vien/ho-so", { params, signal }),
  hireEmployee: (data) => client.post("/nhan-vien/tiep-nhan", data),
  updateEmployee: (data) => client.patch("/nhan-vien/cap-nhat", data),
  transferTrainer: (data) => client.post("/nhan-vien/dieu-chuyen", data),
  terminateEmployment: (data) => client.patch("/nhan-vien/nghi-viec", data),
};
