# Security Service

Actualmente este servicio implementa hardening HTTP y rate limiting basico. En el estado actual del repositorio, ese es su alcance real.

Si el proyecto va a conectarse a WhatsApp usando Evolution API, este servicio puede servir como base del punto de entrada HTTP del chatbot, pero eso todavia seria trabajo pendiente. Esta documentacion describe lo que existe hoy y lo que faltaria construir, sin implicar que ya este implementado.

## Responsabilidades Actuales

- Aplicar cabeceras seguras con `helmet`
- Limitar tamano del body JSON a `10kb`
- Restringir frecuencia de mensajes por remitente o por IP
- Exponer un endpoint simple para validar si una solicitud debe ser permitida

## Endpoints

### Healthcheck

`GET /`

Respuesta:

```json
{
  "service": "security-service",
  "status": "ok"
}
```

### Validacion De Frecuencia

`POST /check/message-rate`

Este endpoint evalua si el origen ha excedido el limite de solicitudes.

Comportamiento actual del rate limit:

- Ventana de tiempo: 10 segundos
- Maximo: 5 solicitudes por ventana
- Identificador principal: `req.body.from` si existe
- Fallback: IP del request

Respuesta permitida:

```json
{
  "allowed": true,
  "message": "Solicitud permitida"
}
```

Respuesta cuando excede el limite:

```json
{
  "allowed": false,
  "reason": "Haz realizado demasiadas solicitudes en un corto periodo de tiempo. Intentalo de nuevo mas tarde.",
  "message": "El usuario esta mandando demasiados mensajes en un corto periodo de tiempo. Intentalo de nuevo mas tarde."
}
```

## Recomendacion De Payload

Para que el rate limit se aplique por usuario y no solo por IP, el body debe incluir:

```json
{
  "from": "5215512345678"
}
```

Si `from` no existe o llega vacio, el servicio usara la IP como clave del limitador.

## Posible Rol En La Arquitectura

Si vamos a usar Evolution API para conectarnos con WhatsApp, este servicio podria evolucionar hacia un gateway de conversacion con responsabilidades como estas:

- Recibir webhooks de mensajes entrantes y eventos de estado desde Evolution API
- Verificar autenticidad o al menos restringir origenes esperados
- Normalizar campos como `botId`, `numberId`, `messageId`, `text`, `timestamp` y metadatos del canal
- Consultar `config-service` para saber si el bot esta activo, en `BOT`, `HUMAN` o `SLEEP`
- Consultar `redis-service` para recuperar contexto reciente de esa conversacion
- Aplicar rate limit, deduplicacion e idempotencia antes de invocar `n8n`
- Reenviar al flujo orquestado que genere la respuesta del chatbot
- Recibir o despachar la respuesta saliente de vuelta hacia Evolution API

En otras palabras: la seguridad sigue importando, pero el servicio probablemente tendria que crecer hacia un adaptador de canal y no quedarse solo como firewall HTTP.

## Que Necesitamos Realmente

Para un chatbot de WhatsApp con Evolution API, lo minimo util de este servicio seria:

- Endpoint webhook para mensajes entrantes
- Validacion del payload de Evolution API
- Normalizacion de identificadores por conversacion
- Rate limiting por remitente
- Deteccion de mensajes duplicados por `messageId`
- Integracion con `config-service` para respetar el estado del bot
- Integracion con `redis-service` para memoria corta
- Forward hacia `n8n` o al orquestador que responda
- Endpoint simple de healthcheck

Lo que hoy existe cubre solo una fraccion de esa lista: healthcheck, `helmet`, body limit y rate limiting basico.

## Tareas Pendientes Recomendadas

- Definir el contrato exacto del webhook que enviara Evolution API
- Decidir si `security-service` sera solo gateway de entrada o tambien despachador de respuestas salientes
- Diseñar el payload normalizado interno que usaran `config-service`, `redis-service` y `n8n`
- Implementar deduplicacion por `messageId`
- Definir reglas para cuando el bot este en estado `BOT`, `HUMAN` o `SLEEP`
- Elegir si el rate limit en produccion seguira en memoria o se movera a Redis
- Definir como se invocara `n8n`: webhook directo, cola o endpoint interno
- Decidir donde se registraran logs, metricas y errores de integracion con WhatsApp

## Estructura Relevante

- `src/index.ts`: configuracion del servidor, helmet y rate limiting

## Variables De Entorno

- `PORT`: puerto HTTP del servicio. Si no existe, usa `3000`

## Scripts

```bash
npm run dev
npm run build
npm run start
npm run typecheck
```

## Consideraciones Tecnicas

- El rate limit actual vive en memoria del proceso
- Si despliegas multiples replicas, el limite no sera compartido entre instancias
- No hay autenticacion, autorizacion ni firma de requests en esta version
- No existe integracion directa con Evolution API en el codigo actual
- No existe normalizacion de mensajes ni manejo de webhooks en el codigo actual
- No existe consulta a `config-service` o `redis-service` en el codigo actual

## Mejoras Sugeridas

- Mover el store del rate limit a Redis para entornos distribuidos
- Agregar endpoint webhook para Evolution API
- Validar explicitamente el payload entrante y su firma si aplica
- Separar middlewares de seguridad, normalizacion y enrutamiento
- Incorporar idempotencia por `messageId`
- Consultar estado del bot antes de disparar automatizaciones
- Reenviar eventos normalizados al flujo de `n8n`
