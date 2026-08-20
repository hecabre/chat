import { Request, Response } from "express";
import {
  BotConfigParamsTypes,
  BotConfigTypes,
  PartialBotConfigTypes,
} from "../schemas/config.schema";
import {
  getConfigBotService,
  setConfigBotService,
  updateConfigBotService,
} from "../service/config.service";

const getStatusCode = (error: unknown) => {
  if (error instanceof Error && error.message.includes("No se encontró")) {
    return 404;
  }

  return 500;
};

export const getConfigBot = async (
  req: Request<BotConfigParamsTypes, unknown, unknown>,
  res: Response,
) => {
  try {
    const { botNumber } = req.params;
    const config = await getConfigBotService(botNumber);

    return res.status(200).json({ config });
  } catch (error: unknown) {
    return res.status(getStatusCode(error)).json({
      error: error instanceof Error ? error.message : "Error desconocido",
    });
  }
};

export const createConfigBot = async (
  req: Request<unknown, unknown, BotConfigTypes>,
  res: Response,
) => {
  try {
    const config = req.body;
    await setConfigBotService(config);

    return res.status(201).json({
      message: "Configuracion del bot guardada correctamente",
      config,
    });
  } catch (error: unknown) {
    return res.status(500).json({
      error: error instanceof Error ? error.message : "Error desconocido",
    });
  }
};

export const updateConfigBot = async (
  req: Request<unknown, unknown, PartialBotConfigTypes>,
  res: Response,
) => {
  try {
    const config = req.body;
    const updatedConfig = await updateConfigBotService(config);

    return res.status(200).json({
      message: "Configuracion del bot actualizada correctamente",
      config: updatedConfig,
    });
  } catch (error: unknown) {
    return res.status(getStatusCode(error)).json({
      error: error instanceof Error ? error.message : "Error desconocido",
    });
  }
};
