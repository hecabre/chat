import express, { Request, Response } from "express";
import redisRoutes from "./routes/redis.routes";
import { env } from "./config/env";
import cors from "cors";
const app = express();
app.use(express.json());
app.use(cors({ origin: "*" }));
app.get("/", (req: Request, res: Response) => {
  return res.status(200).json({
    service: "redis-service",
    status: "ok",
    endpoints: {
      createQuestionHistoryEntry: "POST /api/redis/questions",
      listQuestionsByBotAndNumber:
        "GET /api/redis/questions?botId=bot-01&numberId=5215512345678",
    },
  });
});
app.use(redisRoutes);

app.listen(env.PORT, () => {
  console.log(`Server is running on port ${env.PORT}`);
});
