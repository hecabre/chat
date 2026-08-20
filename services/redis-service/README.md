# Redis Service

Microservicio HTTP para guardar y consultar historial corto de preguntas y respuestas por bot y numero telefonico usando Redis.

Su enfoque actual es mantener contexto reciente de conversacion para una combinacion `botId + numberId`, almacenando pares `question` y `answer` en una lista de Redis.

## Responsabilidades

- Registrar nuevas entradas de historial
- Mantener solo las ultimas 20 entradas de cada conversacion
- Consultar historial por `botId` y `numberId`
- Validar payloads y query params con Zod

## Endpoints

### Healthcheck

`GET /`

Respuesta:

```json
{
  "service": "redis-service",
  "status": "ok",
  "endpoints": {
    "createQuestionHistoryEntry": "POST /api/redis/questions",
    "listQuestionsByBotAndNumber": "GET /api/redis/questions?botId=bot-01&numberId=5215512345678"
  }
}
```

### Crear Historial

`POST /api/redis/questions`

Body:

```json
{
  "botId": "bot-01",
  "numberId": "5215512345678",
  "question": "Cual es el horario?",
  "answer": "Estamos disponibles de 9 a 18 horas."
}
```

Comportamiento:

- Hace `RPUSH` sobre la lista asociada a la conversacion
- Inserta `question` y `answer` como dos elementos consecutivos
- Ejecuta `LTRIM` para conservar solo los ultimos 20 elementos de la lista

La clave Redis usada actualmente tiene este formato:

```txt
bot:{botId}:number:{numberId}:questions
```

Respuesta:

```json
{
  "message": "Historial de preguntas actualizado correctamente",
  "botId": "bot-01",
  "numberId": "5215512345678"
}
```

### Consultar Historial

`GET /api/redis/questions?botId=bot-01&numberId=5215512345678`

Respuesta exitosa:

```json
{
  "message": "Historial obtenido correctamente",
  "botId": "bot-01",
  "numberId": "5215512345678",
  "count": 4,
  "questions": [
    "Cual es el horario?",
    "Estamos disponibles de 9 a 18 horas.",
    "Hacen envios?",
    "Si, hacemos envios nacionales."
  ]
}
```

Si no hay datos para esa combinacion de bot y numero, responde `404`.

## Validaciones

El servicio usa Zod en `src/zod/redis.ts`.

### Body Para Crear Historial

- `botId`: string, requerido
- `numberId`: string, minimo 10 caracteres
- `question`: string, requerido
- `answer`: string, requerido

### Query Para Consultar Historial

- `botId`: string, requerido
- `numberId`: string, requerido

## Estructura Relevante

- `src/index.ts`: servidor Express
- `src/routes/redis.routes.ts`: rutas bajo `/api/redis`
- `src/controllers/redis.controller.ts`: operaciones de lectura y escritura
- `src/middlewares/validateSchema.ts`: middleware de validacion
- `src/zod/redis.ts`: schemas y tipos
- `src/utils/redisConnection.ts`: cliente Redis compartido
- `src/config/env.ts`: parseo de variables de entorno

## Variables De Entorno

- `PORT`: puerto HTTP del servicio. Default `3000`
- `REDIS_URL`: URL de Redis. Es opcional en el schema, pero necesaria para conectarse en entornos reales
- `NODE_ENV`: `development`, `test` o `production`

## Scripts

```bash
npm run dev
npm run build
npm run start
npm run typecheck
```

## Consideraciones Tecnicas

- El historial se almacena por conversacion usando una clave compuesta `botId + numberId`
- El limite actual es de 20 elementos de lista, no 20 pares pregunta-respuesta
- La respuesta de consulta devuelve una lista plana, no objetos `{ question, answer }`

## Mejoras Sugeridas

- Guardar cada interaccion como objeto serializado en lugar de una lista plana
- Diferenciar claramente el limite entre mensajes y conversaciones
- Agregar expiracion opcional por conversacion
- Incluir autenticacion o aislamiento por tenant si varios bots compartirán Redis
