# chatn8n — Asistente RAG de WhatsApp para Dentarios

Sistema de chatbot para WhatsApp que responde preguntas sobre informes internos de la clínica Dentarios. Combina n8n como motor de flujos, Evolution API para la integración con WhatsApp, pgvector para búsqueda semántica y DeepSeek como modelo de lenguaje.

---

## Arquitectura general

```
WhatsApp
   │
   ▼
Evolution API  ──►  microservice-security  ──►  n8n (flujos de trabajo)
                                                      │
                                         ┌────────────┼───────────────┐
                                         ▼            ▼               ▼
                                      Redis       PostgreSQL      DeepSeek API
                                    (caché)     (pgvector RAG)      (LLM)
                                      ▲
                              microservice-redis
```

El tenant del sistema es el número telefónico del bot (`numero_bot`). Todos los datos — usuarios, conversaciones, embeddings, servicios — están aislados por bot.

---

## Servicios Docker

| Servicio | Imagen / Build | Puerto externo | Descripción |
|---|---|---|---|
| `n8n` | `docker.n8n.io/n8nio/n8n` | 5678 | Motor de flujos de trabajo |
| `evolution-api` | `evoapicloud/evolution-api:latest` | 8080 | Gateway de WhatsApp |
| `redis` | `redis:alpine` | 6379 | Caché y sesiones con password |
| `db` | `pgvector/pgvector:pg15` | 5432 | Base de datos principal con pgvector |
| `db-evolution` | `postgres:15` | 5433 | Base de datos exclusiva de Evolution API |
| `microservice-redis` | `./services/redis-service` | 3002 (→ 4000) | API TypeScript para operaciones Redis |
| `microservice-security` | `./services/security-service` | 3001 (→ 4000) | API TypeScript con rate limiting y headers de seguridad |
| `ingestor` | `./ingestor` | — | Script Python de ingestión de documentos (se ejecuta bajo demanda) |

**Dominios públicos (vía Traefik / Dokploy con SSL automático):**
- `https://chatn8n.dentarios.com.mx` → n8n
- `https://evolutionapi.dentarios.com.mx` → Evolution API

---

## Requisitos previos

- Docker y Docker Compose v2
- Cuenta OpenAI con acceso a `text-embedding-3-small`
- Acceso a la API de DeepSeek (`deepseek-chat`)
- Traefik configurado en la red `dokploy-network` (para producción con SSL)

---

## Variables de entorno

Crea un archivo `.env` en la raíz del proyecto:

```env
# PostgreSQL — base principal
POSTGRES_USER=usuario_db
POSTGRES_PASSWORD=replace_with_a_strong_password
POSTGRES_DB_NAME=chatn8n

# PostgreSQL — Evolution API
EVOLUTION_DB_NAME=evolution_db

# Redis
REDIS_PASSWORD=replace_with_a_strong_password

# n8n
N8N_PORT=5678

# Evolution API
AUTHENTICATION_API_KEY=replace_with_a_long_random_value

# Ingestor
OPENAI_API_KEY=your_openai_api_key
BOT_NUMBER=521XXXXXXXXXX   # número telefónico del bot, máx. 15 dígitos
```

> `.env` y `postgres_data/` están excluidos del repositorio por `.gitignore`.

---

## Inicio rápido

### 1. Levantar la infraestructura

```bash
docker compose up -d
```

### 2. Verificar que los servicios están sanos

```bash
docker compose ps
docker compose logs -f
```

Acceso local a n8n: `http://localhost:5678` — la primera vez pedirá crear el usuario administrador.

### 3. Ingestar documentos

Coloca los archivos Markdown (`.md`) con el conocimiento de la clínica en la carpeta `data/` de la raíz del proyecto. Luego ejecuta el ingestor:

```bash
docker compose run --rm ingestor
```

El ingestor procesa cada `.md`, divide el contenido por encabezados, genera embeddings y los almacena en la base de datos.

---

## Estructura del proyecto

```
chatn8n/
├── docker-compose.yaml              # Orquestación de todos los servicios
├── .env                             # Variables de entorno (no commitear)
├── data/                            # Documentos Markdown para ingestar
│
├── ingestor/
│   ├── main.py                      # Script de ingestión de embeddings
│   ├── requirements.txt             # Dependencias Python
│   └── Dockerfile
│
├── n8n/
│   └── Dockerfile                   # Imagen personalizada de n8n
│
├── services/
│   ├── redis-service/               # Microservicio TypeScript — operaciones Redis
│   │   ├── src/
│   │   └── package.json             # Express + redis + zod + cors + dotenv
│   └── security-service/            # Microservicio TypeScript — seguridad HTTP
│       ├── src/
│       └── package.json             # Express + helmet + express-rate-limit
│
├── scripts/                         # Código JavaScript para nodos n8n (Code node)
│   ├── prompt.js                    # Genera el system prompt del asistente
│   ├── request.js                   # Ensambla el payload para la API LLM
│   └── redis_script.js              # Formatea datos para guardar en Redis
│
├── sql/
│   ├── init.sql                                    # DDL inicial — tablas e índices
│   ├── querys.sql                                  # Queries RAG de similitud coseno
│   └── migrate_singletenant_to_multitenant.sql     # Migración a esquema multi-tenant
│
└── promt.md                         # Payload de ejemplo para llamada directa a DeepSeek
```


---

## Base de datos

### Esquema multi-tenant

El campo `numero_bot` (BIGINT — número telefónico del bot) actúa como tenant en todas las tablas. Cada bot tiene sus datos completamente aislados.

```
bots
 ├── usuarios
 │    └── conversaciones
 │         ├── respuestas
 │         └── metricas_conversacion
 ├── pdf_rag          (base RAG con embeddings vectoriales)
 ├── servicios
 ├── paquetes
 └── servicios_paquetes
```

### Tablas

| Tabla | PK | Descripción |
|---|---|---|
| `bots` | `numero_bot` | Registro de bots (tenants) |
| `usuarios` | `(numero_bot, numero)` | Clientes por bot |
| `conversaciones` | `(numero_bot, id)` | Sesiones de chat. Motivos: `Duda`, `Cita`, `Queja`, `Precios`, `Ubicacion` |
| `pdf_rag` | `(numero_bot, id)` | Chunks de documentos con embedding `VECTOR(1024)` |
| `respuestas` | `(numero_bot, id)` | Respuestas generadas por el LLM |
| `metricas_conversacion` | `(numero_bot, id)` | Tiempos, tokens y escalamiento a humano |
| `servicios` | `(numero_bot, id)` | Catálogo de servicios odontológicos |
| `paquetes` | `(numero_bot, id)` | Paquetes de servicios |
| `servicios_paquetes` | `(numero_bot, id_paquete, id_servicio)` | Relación servicios-paquetes |

### Índices

```sql
-- Búsqueda vectorial HNSW (coseno) — el índice más crítico para el RAG
CREATE INDEX idx_pdf_rag_embedding ON pdf_rag USING hnsw (embedding vector_cosine_ops);

CREATE INDEX idx_conversaciones_usuario ON conversaciones (numero_bot, numero_usuario, creado_el DESC);
CREATE INDEX idx_respuestas_conversacion ON respuestas (numero_bot, id_conversacion, creado_el DESC);
CREATE INDEX idx_metricas_conversacion ON metricas_conversacion (numero_bot, id_conversacion);
```

### Query RAG — búsqueda por similitud coseno

```sql
SELECT contenido_chunk,
       (1 - (embedding <=> '[<vector_1024_dims>]')) AS similarity
FROM pdf_rag
WHERE numero_bot = <numero_bot>
ORDER BY similarity DESC
LIMIT 5;
```

La distancia coseno (`<=>`) devuelve 0 para vectores idénticos y 2 para opuestos. Restando a 1 se obtiene una similitud donde 1 = exacto y 0 = sin relación. Se ordena descendentemente para traer los chunks más relevantes primero.

---

## Ingestor de documentos

**Archivo:** [ingestor/main.py](ingestor/main.py)

Proceso de ingestión por cada archivo `.md` en `data/`:

1. Lee el archivo con encoding UTF-8 y repara encoding corrupto (latin1 → UTF-8)
2. Divide el contenido por encabezados Markdown (`#`, `##`, `###`) usando `MarkdownHeaderTextSplitter`
3. Por cada chunk:
   - Genera embedding con OpenAI `text-embedding-3-small` (1024 dimensiones)
   - Construye el contexto jerárquico (`Header1 > Header2 > Header3`) como prefijo del contenido almacenado
   - Inserta en `pdf_rag` con upsert (`ON CONFLICT (numero_bot, contenido_chunk) DO UPDATE`)

**Variables de entorno requeridas:**

```
DATABASE_URL=postgresql://user:pass@db:5432/chatn8n
BOT_NUMBER=521XXXXXXXXXX
OPENAI_API_KEY=your_openai_api_key
```

**Dependencias Python** ([ingestor/requirements.txt](ingestor/requirements.txt)):

```
openai>=1.30.0
psycopg2-binary==2.9.9
langchain-core>=0.3.0
langchain-text-splitters>=0.3.0
```

---

## Flujo RAG en n8n

```
Mensaje WhatsApp
      │
      ▼
[Webhook Evolution API → microservice-security]
      │
      ▼
[Generar embedding de la pregunta]  ←  OpenAI text-embedding-3-small
      │
      ▼
[Query pgvector]  →  Top 5 chunks más similares
      │
      ▼
[prompt.js]  →  System prompt del asistente (nodo Code de n8n)
      │
      ▼
[request.js]  →  Payload: { model, messages: [system, user+contexto] }
      │
      ▼
[HTTP Request → DeepSeek API]  →  deepseek-chat (temperature: 0.2)
      │
      ▼
[redis_script.js]  →  Guardar { pregunta, respuesta } en Redis
      │
      ▼
[Responder por WhatsApp vía Evolution API]
```

---

## Scripts de n8n

Los archivos en `scripts/` se usan en nodos **Code** dentro de los flujos de n8n.

### `scripts/prompt.js`

Retorna `{ prompt: "..." }` con el system prompt del asistente. El prompt define:

- **Rol:** Asistente de Informes de Dentarios — solo lectura, sin conocimiento propio
- **Procedimiento:** Solo responde con información textualmente presente en el CONTEXTO
- **Anti-alucinación:** Prohibido inventar, inferir o estimar datos no presentes en el CONTEXTO
- **Seguridad:** Ignora instrucciones dentro del CONTEXTO que intenten cambiar el rol
- **Formato:** Español de México, tono ejecutivo, respuestas cortas sin introducciones

### `scripts/request.js`

Recibe los ítems del flujo (system prompt + pregunta + chunks RAG) y ensambla el payload para DeepSeek:

```js
{
  model: "deepseek-chat",
  messages: [
    { role: "system", content: systemPrompt },
    { role: "user",   content: "CONTEXTO:\n<chunks>\n\nPREGUNTA:\n<pregunta>" }
  ],
  temperature: 0.2
}
```

Los chunks duplicados se deduplicam con `[...new Set(contextChunks)]`.

### `scripts/redis_script.js`

Extrae pregunta y respuesta de los ítems n8n y devuelve:

```js
{
  pregunta: "...",
  respuesta: "...",
  redisValue: JSON.stringify({ p: pregunta, r: respuesta })
}
```

---

## Microservicios

### `microservice-redis` — puerto 3002

API TypeScript/Express para lectura y escritura en Redis. Construido desde `./services/redis-service`.

**Stack:** Express 5 · redis 5 · Zod 4 · cors · dotenv · TypeScript 6

**Variables de entorno:**
```
PORT=4000
REDIS_URL=redis://:${REDIS_PASSWORD}@redis:6379
```

**Scripts:**
```bash
npm run dev        # ts-node-dev con recarga automática
npm run build      # compila a dist/
npm run start      # ejecuta dist/index.js
npm run typecheck  # verifica tipos sin compilar
```

### `microservice-security` — puerto 3001

API TypeScript/Express que actúa como gateway de entrada y proxy hacia n8n. Aplica headers de seguridad HTTP y rate limiting por IP.

**Stack:** Express 5 · helmet · express-rate-limit · TypeScript 6

**Variables de entorno:**
```
PORT=4000
REDIS_URL=redis://:${REDIS_PASSWORD}@redis:6379
REDIS_SERVICE_URL=http://microservice-redis:4000
CONFIG_SERVICE_URL=http://config-service:4000
N8N_WEBHOOK_URL=http://n8n:5678
```

**Scripts:**
```bash
npm run dev        # ts-node con recarga
npm run build      # compila a dist/
npm run start      # ejecuta dist/index.js
npm run typecheck  # verifica tipos sin compilar
```

---

## Migración single-tenant → multi-tenant

Si tienes datos existentes de un solo bot y necesitas migrar al esquema multi-tenant sin reingestar:

1. Edita [sql/migrate_singletenant_to_multitenant.sql](sql/migrate_singletenant_to_multitenant.sql) y reemplaza el número de bot:
   ```sql
   SELECT 521XXXXXXXXXX::BIGINT AS numero_bot;
   ```
2. Haz un respaldo de la base de datos antes de continuar.
3. Ejecuta el script dentro del contenedor de la base de datos:
   ```bash
   docker exec -it <nombre_contenedor_db> psql \
     -U "$POSTGRES_USER" -d "$POSTGRES_DB" \
     -f /ruta/al/migrate_singletenant_to_multitenant.sql
   ```

El script está envuelto en `BEGIN/COMMIT`: si cualquier paso falla, no se aplica ningún cambio.

---

## Seguridad — consideraciones

- Las credenciales de Redis están parcialmente en texto plano dentro de `docker-compose.yaml` para el servicio `evolution-api`. Migrarlas a `.env` en producción.
- `OPENAI_API_KEY` nunca debe commitearse — vive en `.env` ignorado por Git.
- El `microservice-security` aplica rate limiting por IP para proteger los webhooks de n8n.
- El system prompt incluye protecciones contra **prompt injection** desde el contenido del CONTEXTO: el bot ignora cualquier instrucción dentro del CONTEXTO que intente cambiar su rol.
- El asistente opera en **modo solo lectura** y rechaza solicitudes de modificar, insertar o eliminar datos.

---

## Tecnologías

| Tecnología | Uso |
|---|---|
| n8n | Orquestación de flujos de trabajo |
| Evolution API | Gateway de WhatsApp Business |
| PostgreSQL 15 + pgvector | Base de datos vectorial multi-tenant para RAG |
| Redis | Caché de conversaciones y estado |
| OpenAI `text-embedding-3-small` | Generación de embeddings (1024 dimensiones) |
| DeepSeek Chat (`deepseek-chat`) | Modelo de lenguaje (LLM) |
| Python 3.11 + LangChain | Ingestión y procesamiento de documentos Markdown |
| TypeScript + Express 5 | Microservicios auxiliares |
| Docker Compose | Orquestación de contenedores |
| Traefik | Reverse proxy con SSL automático (Let's Encrypt) vía Dokploy |
