import express, { Request, Response } from "express";
import cors from "cors";
import configRoutes from "./routes/config.routes";
import stateRoutes from "./routes/state.routes";

const app = express();
const port = Number(process.env.PORT) || 4000;

app.use(cors());
app.use(express.json());

app.get("/", (_req: Request, res: Response) => {
  return res.status(200).json({
    service: "config-service",
    status: "ok",
    endpoints: {
      createConfig: "POST /config",
      updateConfig: "PUT /config",
      getConfig: "GET /config/:botNumber",
      getState: "GET /state/:botNumber/:numberId",
      setState: "POST /state",
    },
  });
});

app.use(configRoutes);
app.use(stateRoutes);

app.listen(port, () => {
  console.log(`Config service listening on port ${port}`);
});
