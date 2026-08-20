-- Migracion de esquema single-tenant a multi-tenant sin reingestar datos.
-- Caso soportado por este script:
--   Toda la base existente pertenece a un solo bot y quieres asignarla
--   a un numero_bot concreto.
--
-- Antes de ejecutar:
--   1. Cambia el valor de numero_bot en la tabla temporal _tenant_context.
--   2. Haz respaldo de la base.
--
-- Ejemplo desde el contenedor:
--   psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f /docker-entrypoint-initdb.d/sql/migrate_singletenant_to_multitenant.sql

BEGIN;

CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS bots (
    numero_bot BIGINT PRIMARY KEY
        CHECK (abs(numero_bot) BETWEEN 0 AND 999999999999999),
    nombre_bot VARCHAR(100),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_el TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Cambia este valor por el numero telefonico real del bot.
CREATE TEMP TABLE _tenant_context AS
SELECT 521000000000000::BIGINT AS numero_bot;

INSERT INTO bots (numero_bot)
SELECT numero_bot
FROM _tenant_context
ON CONFLICT (numero_bot) DO NOTHING;

ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS numero_bot BIGINT;
ALTER TABLE conversaciones ADD COLUMN IF NOT EXISTS numero_bot BIGINT;
ALTER TABLE pdf_rag ADD COLUMN IF NOT EXISTS numero_bot BIGINT;
ALTER TABLE respuestas ADD COLUMN IF NOT EXISTS numero_bot BIGINT;
ALTER TABLE metricas_conversacion ADD COLUMN IF NOT EXISTS numero_bot BIGINT;
ALTER TABLE servicios ADD COLUMN IF NOT EXISTS numero_bot BIGINT;
ALTER TABLE paquetes ADD COLUMN IF NOT EXISTS numero_bot BIGINT;
ALTER TABLE servicios_paquetes ADD COLUMN IF NOT EXISTS numero_bot BIGINT;

UPDATE usuarios
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

UPDATE conversaciones
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

UPDATE pdf_rag
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

UPDATE respuestas
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

UPDATE metricas_conversacion
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

UPDATE servicios
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

UPDATE paquetes
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

UPDATE servicios_paquetes
SET numero_bot = (SELECT numero_bot FROM _tenant_context)
WHERE numero_bot IS NULL;

ALTER TABLE usuarios ALTER COLUMN numero_bot SET NOT NULL;
ALTER TABLE conversaciones ALTER COLUMN numero_bot SET NOT NULL;
ALTER TABLE pdf_rag ALTER COLUMN numero_bot SET NOT NULL;
ALTER TABLE respuestas ALTER COLUMN numero_bot SET NOT NULL;
ALTER TABLE metricas_conversacion ALTER COLUMN numero_bot SET NOT NULL;
ALTER TABLE servicios ALTER COLUMN numero_bot SET NOT NULL;
ALTER TABLE paquetes ALTER COLUMN numero_bot SET NOT NULL;
ALTER TABLE servicios_paquetes ALTER COLUMN numero_bot SET NOT NULL;

ALTER TABLE usuarios ALTER COLUMN numero TYPE BIGINT;
ALTER TABLE conversaciones ALTER COLUMN id TYPE BIGINT;
ALTER TABLE conversaciones ALTER COLUMN numero_usuario TYPE BIGINT;
ALTER TABLE pdf_rag ALTER COLUMN id TYPE BIGINT;
ALTER TABLE respuestas ALTER COLUMN id TYPE BIGINT;
ALTER TABLE respuestas ALTER COLUMN id_conversacion TYPE BIGINT;
ALTER TABLE metricas_conversacion ALTER COLUMN id TYPE BIGINT;
ALTER TABLE metricas_conversacion ALTER COLUMN id_conversacion TYPE BIGINT;
ALTER TABLE servicios ALTER COLUMN id TYPE BIGINT;
ALTER TABLE paquetes ALTER COLUMN id TYPE BIGINT;
ALTER TABLE servicios_paquetes ALTER COLUMN id_paquete TYPE BIGINT;
ALTER TABLE servicios_paquetes ALTER COLUMN id_servicio TYPE BIGINT;

-- Si habia duplicados de contenido_chunk, conservamos el primer registro para no bloquear el UNIQUE por tenant.
WITH duplicados AS (
    SELECT ctid
    FROM (
        SELECT ctid,
               ROW_NUMBER() OVER (
                   PARTITION BY numero_bot, contenido_chunk
                   ORDER BY id
               ) AS rn
        FROM pdf_rag
    ) t
    WHERE t.rn > 1
)
DELETE FROM pdf_rag
WHERE ctid IN (SELECT ctid FROM duplicados);

ALTER TABLE conversaciones DROP CONSTRAINT IF EXISTS conversaciones_numero_usuario_fkey;
ALTER TABLE respuestas DROP CONSTRAINT IF EXISTS respuestas_id_conversacion_fkey;
ALTER TABLE metricas_conversacion DROP CONSTRAINT IF EXISTS metricas_conversacion_id_conversacion_fkey;
ALTER TABLE servicios_paquetes DROP CONSTRAINT IF EXISTS servicios_paquetes_id_paquete_fkey;
ALTER TABLE servicios_paquetes DROP CONSTRAINT IF EXISTS servicios_paquetes_id_servicio_fkey;

ALTER TABLE usuarios DROP CONSTRAINT IF EXISTS usuarios_pkey;
ALTER TABLE conversaciones DROP CONSTRAINT IF EXISTS conversaciones_pkey;
ALTER TABLE pdf_rag DROP CONSTRAINT IF EXISTS pdf_rag_pkey;
ALTER TABLE respuestas DROP CONSTRAINT IF EXISTS respuestas_pkey;
ALTER TABLE metricas_conversacion DROP CONSTRAINT IF EXISTS metricas_conversacion_pkey;
ALTER TABLE servicios DROP CONSTRAINT IF EXISTS servicios_pkey;
ALTER TABLE paquetes DROP CONSTRAINT IF EXISTS paquetes_pkey;
ALTER TABLE servicios_paquetes DROP CONSTRAINT IF EXISTS servicios_paquetes_pkey;

ALTER TABLE pdf_rag DROP CONSTRAINT IF EXISTS pdf_rag_numero_bot_contenido_chunk_key;
DROP INDEX IF EXISTS idx_rag_embedding;

ALTER TABLE usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (numero_bot, numero);

ALTER TABLE usuarios
    ADD CONSTRAINT usuarios_numero_bot_fkey
    FOREIGN KEY (numero_bot)
    REFERENCES bots(numero_bot)
    ON DELETE CASCADE;

ALTER TABLE conversaciones
    ADD CONSTRAINT conversaciones_pkey PRIMARY KEY (numero_bot, id);

ALTER TABLE conversaciones
    ADD CONSTRAINT conversaciones_numero_bot_numero_usuario_fkey
    FOREIGN KEY (numero_bot, numero_usuario)
    REFERENCES usuarios(numero_bot, numero)
    ON DELETE CASCADE;

ALTER TABLE pdf_rag
    ADD CONSTRAINT pdf_rag_pkey PRIMARY KEY (numero_bot, id);

ALTER TABLE pdf_rag
    ADD CONSTRAINT pdf_rag_numero_bot_fkey
    FOREIGN KEY (numero_bot)
    REFERENCES bots(numero_bot)
    ON DELETE CASCADE;

ALTER TABLE pdf_rag
    ADD CONSTRAINT pdf_rag_numero_bot_contenido_chunk_key
    UNIQUE (numero_bot, contenido_chunk);

ALTER TABLE respuestas
    ADD CONSTRAINT respuestas_pkey PRIMARY KEY (numero_bot, id);

ALTER TABLE respuestas
    ADD CONSTRAINT respuestas_numero_bot_id_conversacion_fkey
    FOREIGN KEY (numero_bot, id_conversacion)
    REFERENCES conversaciones(numero_bot, id)
    ON DELETE CASCADE;

ALTER TABLE metricas_conversacion
    ADD CONSTRAINT metricas_conversacion_pkey PRIMARY KEY (numero_bot, id);

ALTER TABLE metricas_conversacion
    ADD CONSTRAINT metricas_conversacion_numero_bot_id_conversacion_fkey
    FOREIGN KEY (numero_bot, id_conversacion)
    REFERENCES conversaciones(numero_bot, id)
    ON DELETE CASCADE;

ALTER TABLE servicios
    ADD CONSTRAINT servicios_pkey PRIMARY KEY (numero_bot, id);

ALTER TABLE servicios
    ADD CONSTRAINT servicios_numero_bot_fkey
    FOREIGN KEY (numero_bot)
    REFERENCES bots(numero_bot)
    ON DELETE CASCADE;

ALTER TABLE paquetes
    ADD CONSTRAINT paquetes_pkey PRIMARY KEY (numero_bot, id);

ALTER TABLE paquetes
    ADD CONSTRAINT paquetes_numero_bot_fkey
    FOREIGN KEY (numero_bot)
    REFERENCES bots(numero_bot)
    ON DELETE CASCADE;

ALTER TABLE servicios_paquetes
    ADD CONSTRAINT servicios_paquetes_pkey PRIMARY KEY (numero_bot, id_paquete, id_servicio);

ALTER TABLE servicios_paquetes
    ADD CONSTRAINT servicios_paquetes_numero_bot_id_paquete_fkey
    FOREIGN KEY (numero_bot, id_paquete)
    REFERENCES paquetes(numero_bot, id)
    ON DELETE CASCADE;

ALTER TABLE servicios_paquetes
    ADD CONSTRAINT servicios_paquetes_numero_bot_id_servicio_fkey
    FOREIGN KEY (numero_bot, id_servicio)
    REFERENCES servicios(numero_bot, id)
    ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_pdf_rag_embedding
    ON pdf_rag USING hnsw (embedding vector_cosine_ops);

CREATE INDEX IF NOT EXISTS idx_conversaciones_usuario
    ON conversaciones (numero_bot, numero_usuario, creado_el DESC);

CREATE INDEX IF NOT EXISTS idx_respuestas_conversacion
    ON respuestas (numero_bot, id_conversacion, creado_el DESC);

CREATE INDEX IF NOT EXISTS idx_metricas_conversacion
    ON metricas_conversacion (numero_bot, id_conversacion);

COMMIT;
