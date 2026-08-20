import { Request, Response } from "express";
import { BotNumberTypes, BotStateConfigTypes } from "../schemas/state.schema";
import {
  getBotStateService,
  setBotStateService,
} from "../service/state.service";

export const getStateBot = async (
  req: Request<BotNumberTypes, unknown, unknown>,
  res: Response,
) => {
  try {
    const botId = req.params.botNumber;
    const userId = req.params.numberId;
    const botSate = await getBotStateService(botId, userId);
    return res.status(200).json({ botState: botSate });
  } catch (error: any) {
    return res.status(500).json({ error: error.message });
  }
};

export const changeStateBot = async (
  req: Request<unknown, unknown, BotStateConfigTypes>,
  res: Response,
) => {
  try {
    const { botNumber, numberId, state, ttl } = req.body;
    await setBotStateService({
      botNumber: botNumber,
      numberId: numberId,
      state: state,
      ttl: ttl,
    });
    return res.status(200).json({
      message: "Estado del bot actualizado correctamente",
      botState: state,
      numberId: numberId,
      state: state,
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message });
  }
};
