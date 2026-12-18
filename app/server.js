import app from "./api.js";

const port = Number(process.env.PORT || 3083);
app.listen(port, "127.0.0.1", () =>
  console.log("FitLife Hub http://127.0.0.1:" + port),
);
