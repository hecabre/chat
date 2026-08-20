import { createClient, RedisClientType } from "redis";
import { config } from "dotenv";

config();

// Variable de estado para el estado de redis
let redisClient: RedisClientType;

export async function connectToRedis() {
  // Existe ya la conexión?
  if (redisClient?.isOpen) {
    return redisClient;
  }
  // No existe la conexión se crea
  if (!redisClient) {
    redisClient = createClient({
      url: process.env.REDIS_URL,
      //Configuración de reconexión automática
      socket: {
        reconnectStrategy: (retries) => Math.min(retries * 50, 1000),
      },
    });

    redisClient.on("error", (err) => console.error("Error al conectarse", err));
    redisClient.on("connect", () => console.log("Redis conectandose"));
    redisClient.on("ready", () => console.log("Redis listo"));
  }
  if (!redisClient.isOpen) {
    await redisClient.connect();
  }

  return redisClient;
}
