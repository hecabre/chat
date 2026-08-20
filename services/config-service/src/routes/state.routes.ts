import { Router } from "express";
import { getStateBot, changeStateBot } from "../controllers/state.controller";
import {
  BotNumberSchema,
  BotStateConfigSchema,
} from "../schemas/state.schema";
import { validateSchema } from "../middlewares/validateSchema";

const router = Router();

router.get(
  "/state/:botNumber/:numberId",
  validateSchema(BotNumberSchema, "params"),
  getStateBot,
);
router.post("/state", validateSchema(BotStateConfigSchema), changeStateBot);

export default router;
