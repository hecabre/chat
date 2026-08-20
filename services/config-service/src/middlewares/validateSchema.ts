import { NextFunction, Request, Response } from "express";
import { ZodSchema } from "zod";

type RequestSource = "body" | "query" | "params";

export const validateSchema = (
  schema: ZodSchema,
  source: RequestSource = "body",
) => {
  return (req: Request, res: Response, next: NextFunction) => {
    const result = schema.safeParse(req[source]);

    if (!result.success) {
      return res.status(400).json({
        message: "Error de validacion",
        errors: result.error.issues.map((issue) => ({
          field: issue.path.join("."),
          message: issue.message,
        })),
      });
    }

    res.locals.validated = {
      ...(res.locals.validated ?? {}),
      [source]: result.data,
    };
    next();
  };
};
