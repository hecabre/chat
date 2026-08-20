import { Router } from "express";
import {
  createConfigBot,
  getConfigBot,
  updateConfigBot,
} from "../controllers/config.controller";
import {
  BotConfigParamsSchema,
  BotConfigSchema,
  PartialBotConfigSchema,
} from "../schemas/config.schema";
import { validateSchema } from "../middlewares/validateSchema";

const router = Router();

router.post("/config", validateSchema(BotConfigSchema), createConfigBot);
router.put("/config", validateSchema(PartialBotConfigSchema), updateConfigBot);
router.get(
  "/config/:botNumber",
  validateSchema(BotConfigParamsSchema, "params"),
  getConfigBot,
);

export default router;
