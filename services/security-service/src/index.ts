import express, { Request, Response } from "express";
import helmet from "helmet";
import rateLimit, { ipKeyGenerator } from "express-rate-limit";
import cors from "cors";

const app = express();
const port = Number(process.env.PORT) || 4000;

app.use(cors({ origin: "*" }));
app.use(helmet());
app.use(express.json({ limit: "10kb" }));

const limiter = rateLimit({
  windowMs: 10 * 1000,
  max: 5,
  standardHeaders: true,
  legacyHeaders: false,
  keyGenerator: (req: Request) => {
    const from =
      typeof req.body?.from === "string" && req.body.from.trim().length > 0
        ? req.body.from.trim()
        : null;

    return from ?? ipKeyGenerator(req.ip || "");
  },
  handler: (_req: Request, res: Response) => {
    return res.status(200).json({
      allowed: false,
      reason:
        "Haz realizado demasiadas solicitudes en un corto periodo de tiempo. Intentalo de nuevo mas tarde.",
      message:
        "El usuario esta mandando demasiados mensajes en un corto periodo de tiempo. Intentalo de nuevo mas tarde.",
    });
  },
});

app.get("/", (_req: Request, res: Response) => {
  return res.status(200).json({
    service: "security-service",
    status: "ok",
  });
});

app.post("/check/message-rate", limiter, (_req: Request, res: Response) => {
  return res.status(200).json({
    allowed: true,
    message: "Solicitud permitida",
  });
});

app.listen(port, () => {
  console.log(`Security service listening on port ${port}`);
});
