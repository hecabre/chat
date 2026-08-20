import { connectToRedis } from "../utils/redisConnection";
import { getErrorMessage } from "../utils/errorHandler";
import { BotConfigTypes, PartialBotConfigTypes } from "../schemas/config.schema";

const buildConfigKey = (botId: string) => `config:${botId}`;

export const getConfigBotService = async (botId: string) => {
  try {
    const redisClient = await connectToRedis();
    const config = await redisClient.get(buildConfigKey(botId));
    if (!config) {
      throw new Error(
        `No se encontró la configuración para el bot con ID: ${botId}`,
      );
    }
    return JSON.parse(config);
  } catch (error: any) {
    throw new Error(
      `No se pudo obtener la configuracion del bot: ${getErrorMessage(error)}`,
    );
  }
};

export const setConfigBotService = async (config: BotConfigTypes) => {
  try {
    const redisClient = await connectToRedis();
    const result = await redisClient.set(
      buildConfigKey(config.botNumber),
      JSON.stringify(config),
    );

    if (result !== "OK") {
      throw new Error("Redis no confirmo el guardado de la configuracion");
    }

    return result;
  } catch (error: any) {
    throw new Error(
      `No se pudo guardar la configuracion del bot: ${getErrorMessage(error)}`,
    );
  }
};

export const updateConfigBotService = async (config: PartialBotConfigTypes) => {
  try {
    const redisClient = await connectToRedis();
    const existingConfig = await redisClient.get(buildConfigKey(config.botNumber));
    if (!existingConfig) {
      throw new Error(
        `No se encontró la configuración para el bot con ID: ${config.botNumber}`,
      );
    }
    const updatedConfig = { ...JSON.parse(existingConfig), ...config };
    const result = await redisClient.set(
      buildConfigKey(config.botNumber),
      JSON.stringify(updatedConfig),
    );

    if (result !== "OK") {
      throw new Error("Redis no confirmo la actualizacion de la configuracion");
    }

    return updatedConfig;
  } catch (error: any) {
    throw new Error(
      `No se pudo actualizar la configuración del bot: ${getErrorMessage(error)}`,
    );
  }
};
