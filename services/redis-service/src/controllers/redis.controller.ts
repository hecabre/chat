import { Request, Response } from "express";
import { IRedisQuestions, RedisNumberInterface } from "../zod/redis";
import { connectToRedis } from "../utils/redisConnection";

const buildQuestionsKey = (botId: string, numberId: string) =>
  `bot:${botId}:number:${numberId}:questions`;

export const createQuestionHistoryEntry = async (
  req: Request<unknown, unknown, IRedisQuestions>,
  res: Response,
) => {
  try {
    const redisConnection = await connectToRedis();
    const { botId, numberId, question, answer } = req.body;
    const redisKey = buildQuestionsKey(botId, numberId);

    await redisConnection.rPush(redisKey, [question, answer]);
    await redisConnection.lTrim(redisKey, -20, -1);
    return res.status(201).json({
      message: "Historial de preguntas actualizado correctamente",
      botId,
      numberId,
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message });
  }
};

export const listQuestionsByBotAndNumber = async (
  req: Request<unknown, unknown, unknown, RedisNumberInterface>,
  res: Response,
) => {
  try {
    const redisConnection = await connectToRedis();
    const { botId, numberId } = req.query;
    const redisKey = buildQuestionsKey(botId, numberId);
    const questions = await redisConnection.lRange(redisKey, 0, -1);

    if (questions.length === 0) {
      return res.status(404).json({
        error: "No hay registros para ese bot y numero",
        botId,
        numberId,
      });
    }

    return res.status(200).json({
      message: "Historial obtenido correctamente",
      botId,
      numberId,
      count: questions.length,
      questions,
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message });
  }
};
