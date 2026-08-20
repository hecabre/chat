import { connectToRedis } from "../utils/redisConnection";
import { BotStateConfigTypes, BotStateTypes } from "../schemas/state.schema";
import { getErrorMessage } from "../utils/errorHandler";

// Se crea llave primaria para el estado del bot con un usuario
const buildKey = (botId: string, userId: string) =>
  `bot:${botId}:user${userId}:state`;

const BOT_STATE_MAP: Record<BotStateTypes["state"], BotStateTypes["state"]> = {
  BOT: "BOT",
  HUMAN: "HUMAN",
  SLEEP: "SLEEP",
};

const DEFAULT_BOT_STATE: BotStateTypes = {
  state: BOT_STATE_MAP.BOT,
};

const parseBotState = (value: string | null): BotStateTypes => {
  if (!value) {
    return DEFAULT_BOT_STATE;
  }

  return {
    state:
      BOT_STATE_MAP[value as keyof typeof BOT_STATE_MAP] ?? BOT_STATE_MAP.BOT,
  };
};

export const getBotStateService = async (
  botId: string,
  userId: string,
): Promise<BotStateTypes> => {
  try {
    const primaryKey = buildKey(botId, userId);
    const redis = await connectToRedis();
    const botState = await redis.get(primaryKey);

    return parseBotState(botState);
  } catch (error: unknown) {
    throw new Error(
      `No se pudo obtener el estado del bot: ${getErrorMessage(error)}`,
    );
  }
};

export const setBotStateService = async (
  stateConfig: BotStateConfigTypes,
): Promise<BotStateTypes> => {
  try {
    const primaryKey = buildKey(stateConfig.botNumber, stateConfig.numberId);
    const redis = await connectToRedis();
    const normalizedState = BOT_STATE_MAP[stateConfig.state];

    if (stateConfig.ttl !== undefined) {
      await redis.set(primaryKey, normalizedState, {
        expiration: {
          type: "EX",
          value: stateConfig.ttl,
        },
      });
    } else {
      await redis.set(primaryKey, normalizedState);
    }

    return { state: normalizedState };
  } catch (error: unknown) {
    throw new Error(
      `No se pudo actualizar el estado del bot: ${getErrorMessage(error)}`,
    );
  }
};
