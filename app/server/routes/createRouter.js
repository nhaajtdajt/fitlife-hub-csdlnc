import { Router } from "express";
import { validate } from "../middlewares/validate.middleware.js";

// Route và Swagger dùng chung đường dẫn, DTO và tên controller.
export function createRouter(tag) {
  const router = Router();
  const operations = [];

  function register(method) {
    return (path, summary, schema, handler) => {
      const operation = { method, path, tag, summary, schema, id: handler.name };
      operations.push(operation);
      router[method](path, validate(schema), handler);
    };
  }

  return {
    router,
    operations,
    get: register("get"),
    post: register("post"),
    put: register("put"),
    patch: register("patch"),
    delete: register("delete"),
  };
}
