import { z } from "zod";

export const BotConfigParamsSchema = z.strictObject({
  botNumber: z.string(),
});

export const BotConfigSchema = z.strictObject({
  botNumber: z.string(),
  //Se debe de mandar la configuracion completa al bot
  features: z
    .object({
      sleepMode: z.boolean().optional(),
      humanIntervention: z.boolean().optional(),
      autoResume: z.boolean().optional(),
    })
    .optional(),
  //Configuracion de la intervencion
  interventionConfig: z
    .object({
      timeoutSecond: z.number().min(0).optional(),
      type: z.enum(["Grupo", "Numero"]).optional(),
      targetNumber: z.string().optional(),
    })
    .optional(),
});

export const PartialBotConfigSchema = BotConfigSchema.partial().extend({
  botNumber: z.string(),
});

export type BotConfigParamsTypes = z.infer<typeof BotConfigParamsSchema>;
export type BotConfigTypes = z.infer<typeof BotConfigSchema>;
export type PartialBotConfigTypes = z.infer<typeof PartialBotConfigSchema>;
