# Config Service

Microservicio encargado de la configuracion operativa del bot y del estado conversacional por usuario. En este servicio conviven dos dominios relacionados:

- Configuracion del bot por `botNumber`
- Estado actual del bot por `botNumber` + `numberId`

El servicio usa Redis como almacenamiento para el estado del bot y esta organizado con schemas separados para configuracion y estado.

## Responsabilidades

- Definir y validar configuraciones del bot
- Consultar el estado actual del bot por usuario
- Cambiar el estado del bot entre `BOT`, `HUMAN` y `SLEEP`
- Aplicar TTL opcional al estado para expiraciones automaticas

## Estructura Relevante

- `src/schemas/config.schema.ts`: schema de configuracion
- `src/schemas/state.schema.ts`: schemas de cambio y consulta de estado
- `src/controllers/config.controller.ts`: controlador de configuracion
- `src/controllers/state.controller.ts`: controlador de estado
- `src/service/config.service.ts`: logica de configuracion
- `src/service/state.service.ts`: logica de persistencia y lectura del estado
- `src/utils/redisConnection.ts`: cliente compartido de Redis

## Estado Actual Del Codigo

El microservicio ya expone endpoints funcionales para ambos dominios:

- Configuracion del bot
- Estado del bot por usuario

Incluye validacion con Zod, persistencia en Redis y servidor Express listo para ejecutarse.

## Schemas

### Configuracion

`BotConfigSchema`

```json
{
  "botNumber": "5215512345678",
  "features": {
    "sleepMode": true,
    "humanIntervention": false,
    "autoResume": true
  },
  "interventionConfig": {
    "timeoutSecond": 300,
    "type": "Numero",
    "targetNumber": "5215511111111"
  }
}
```

### Cambio De Estado

`BotStateConfigSchema`

```json
{
  "botNumber": "5215512345678",
  "numberId": "5215588888888",
  "state": "HUMAN",
  "ttl": 300
}
```

Estados soportados:

- `BOT`
- `HUMAN`
- `SLEEP`

## Endpoints

### Estado

`GET /state/:botNumber/:numberId`

Obtiene el estado actual del bot para un usuario. Si no existe un valor guardado, el servicio responde con el estado por defecto `BOT`.

Ejemplo de respuesta:

```json
{
  "botState": {
    "state": "BOT"
  }
}
```

`POST /state`

Crea o actualiza el estado del bot para un usuario.

Body:

```json
{
  "botNumber": "5215512345678",
  "numberId": "5215588888888",
  "state": "HUMAN",
  "ttl": 300
}
```

Respuesta esperada:

```json
{
  "message": "Estado del bot actualizado correctamente",
  "botState": "HUMAN",
  "numberId": "5215588888888",
  "state": "HUMAN"
}
```

### Configuracion

`POST /config`

Crea o reemplaza la configuracion completa de un bot.

`GET /config/:botNumber`

Obtiene la configuracion guardada para un bot.

`PUT /config`

Actualiza parcialmente la configuracion existente de un bot.

## Redis

La configuracion se persiste usando una llave con el formato:

```txt
config:{botNumber}
```

El estado se persiste usando una llave con el formato:

```txt
bot:{botNumber}:user{numberId}:state
```

Si se envia `ttl`, la clave se guarda con expiracion en segundos.

## Variables De Entorno

- `REDIS_URL`: URL de conexion a Redis
- `PORT`: puerto HTTP del servicio. Si no existe, usa `3000`

## Scripts

Scripts disponibles:

```bash
npm run dev
npm run build
npm run start
npm run typecheck
```

## Recomendaciones

- Agregar pruebas automatizadas para controllers y services
- Definir autenticacion o autorizacion si el servicio va a exponerse fuera de red interna
- Incorporar healthchecks de Redis si se requiere observabilidad mas fina
