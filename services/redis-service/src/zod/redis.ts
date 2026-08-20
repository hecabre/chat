import z from "zod";

export const redisQuestionsSchema = z.object({
  botId: z.string().min(1, "El botId es requerido"),
  numberId: z.string().min(10, "El numberId es requerido"),
  question: z.string().min(1, "La pregunta es requerida"),
  answer: z.string().min(1, "La respuesta es requerida"),
});

export type IRedisQuestions = z.infer<typeof redisQuestionsSchema>;
export const redisNumberSchema = redisQuestionsSchema.pick({
  botId: true,
  numberId: true,
});
export type RedisNumberInterface = z.infer<typeof redisNumberSchema>;
