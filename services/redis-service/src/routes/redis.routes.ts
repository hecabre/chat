import { Router } from "express";
import {
  createQuestionHistoryEntry,
  listQuestionsByBotAndNumber,
} from "../controllers/redis.controller";
import { validateSchema } from "../middlewares/validateSchema";
import { redisNumberSchema, redisQuestionsSchema } from "../zod/redis";

const router = Router();
const redisRouter = Router();

redisRouter.post(
  "/questions",
  validateSchema(redisQuestionsSchema),
  createQuestionHistoryEntry,
);
redisRouter.get(
  "/questions",
  validateSchema(redisNumberSchema, "query"),
  listQuestionsByBotAndNumber,
);

router.use("/api/redis", redisRouter);

export default router;
