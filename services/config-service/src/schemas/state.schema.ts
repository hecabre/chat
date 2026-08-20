import { z } from "zod";

export const BotNumberSchema = z.strictObject({
  botNumber: z.string(),
  numberId: z.string(),
});

export const BotStateConfigSchema = BotNumberSchema.extend({
  state: z.enum(["BOT", "HUMAN", "SLEEP"]),
  ttl: z.number().min(0).optional(),
});

export const BotStateSchema = BotStateConfigSchema.pick({
  state: true,
});

export type BotNumberTypes = z.infer<typeof BotNumberSchema>;
export type BotStateConfigTypes = z.infer<typeof BotStateConfigSchema>;
export type BotStateTypes = z.infer<typeof BotStateSchema>;
