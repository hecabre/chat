-- Habilitar extensión de vectores
CREATE EXTENSION IF NOT EXISTS vector;

CREATE TYPE tipo_motivo AS ENUM ('Duda', 'Cita', 'Queja', 'Precios', 'Ubicacion');
CREATE TYPE tipo_finalizacion AS ENUM ('Abandono', 'Transitorio', 'Resolvio');
CREATE TYPE tipo_modalidad AS ENUM ('Online', 'Presencial', 'Ambas');
CREATE TYPE tipo_estado_cita AS ENUM ('Programada', 'Confirmada', 'Cancelada', 'Completada');

-- El tenant del sistema es el número telefónico del bot.
CREATE TABLE bots (
    numero_bot BIGINT PRIMARY KEY
        CHECK (abs(numero_bot) BETWEEN 0 AND 999999999999999),
    nombre_bot VARCHAR(100),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_el TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Usuarios por tenant.
CREATE TABLE usuarios (
    numero_bot BIGINT NOT NULL,
    numero BIGINT NOT NULL
        CHECK (abs(numero) BETWEEN 0 AND 999999999999999),
    lada INTEGER CHECK (abs(lada) BETWEEN 0 AND 99999),
    nombre_cliente VARCHAR(100),
    clinica VARCHAR(100),
    nuevo_cliente BOOLEAN NOT NULL DEFAULT TRUE,
    fecha_ultima TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (numero_bot, numero),
    FOREIGN KEY (numero_bot) REFERENCES bots(numero_bot) ON DELETE CASCADE
);

-- Conversaciones por tenant.
CREATE TABLE conversaciones (
    numero_bot BIGINT NOT NULL,
    id BIGINT GENERATED ALWAYS AS IDENTITY,
    numero_usuario BIGINT NOT NULL,
    motivo tipo_motivo,
    creado_el TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (numero_bot, id),
    FOREIGN KEY (numero_bot, numero_usuario)
        REFERENCES usuarios(numero_bot, numero)
        ON DELETE CASCADE
);

-- Base RAG aislada por tenant.
CREATE TABLE pdf_rag (
    numero_bot BIGINT NOT NULL,
    id BIGINT GENERATED ALWAYS AS IDENTITY,
    nombre_archivo VARCHAR(200),
    contenido_chunk TEXT NOT NULL,
    embedding VECTOR(1024),
    numero_pagina INT,
    creado_el TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (numero_bot, id),
    FOREIGN KEY (numero_bot) REFERENCES bots(numero_bot) ON DELETE CASCADE,
    UNIQUE (numero_bot, contenido_chunk)
);

-- Respuestas por conversación y tenant.
CREATE TABLE respuestas (
    numero_bot BIGINT NOT NULL,
    id BIGINT GENERATED ALWAYS AS IDENTITY,
    id_conversacion BIGINT NOT NULL,
    contenido_respuesta TEXT,
    prompt_sistema TEXT,
    supo_responder BOOLEAN,
    token_respuesta INT,
    creado_el TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (numero_bot, id),
    FOREIGN KEY (numero_bot, id_conversacion)
        REFERENCES conversaciones(numero_bot, id)
        ON DELETE CASCADE
);

-- Métricas por conversación y tenant.
CREATE TABLE metricas_conversacion (
    numero_bot BIGINT NOT NULL,
    id BIGINT GENERATED ALWAYS AS IDENTITY,
    id_conversacion BIGINT NOT NULL,
    tokens_pregunta INT,
    tiempo_respuesta_ms INT,
    num_mensajes_total INT,
    escalo_humano BOOLEAN NOT NULL DEFAULT FALSE,
    motivo_cierre tipo_finalizacion,
    creado_el TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (numero_bot, id),
    FOREIGN KEY (numero_bot, id_conversacion)
        REFERENCES conversaciones(numero_bot, id)
        ON DELETE CASCADE
);

-- Catálogo de servicios por bot.
CREATE TABLE servicios (
    numero_bot BIGINT NOT NULL,
    id BIGINT GENERATED ALWAYS AS IDENTITY,
    nombre TEXT NOT NULL,
    modalidad tipo_modalidad,
    precio NUMERIC(10, 2),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (numero_bot, id),
    FOREIGN KEY (numero_bot) REFERENCES bots(numero_bot) ON DELETE CASCADE
);

-- Catálogo de paquetes por bot.
CREATE TABLE paquetes (
    numero_bot BIGINT NOT NULL,
    id BIGINT GENERATED ALWAYS AS IDENTITY,
    nombre_paquete TEXT,
    precio_paquete NUMERIC(10, 2),
    PRIMARY KEY (numero_bot, id),
    FOREIGN KEY (numero_bot) REFERENCES bots(numero_bot) ON DELETE CASCADE
);

-- Relación servicios-paquetes por tenant.
CREATE TABLE servicios_paquetes (
    numero_bot BIGINT NOT NULL,
    id_paquete BIGINT NOT NULL,
    id_servicio BIGINT NOT NULL,
    PRIMARY KEY (numero_bot, id_paquete, id_servicio),
    FOREIGN KEY (numero_bot, id_paquete)
        REFERENCES paquetes(numero_bot, id)
        ON DELETE CASCADE,
    FOREIGN KEY (numero_bot, id_servicio)
        REFERENCES servicios(numero_bot, id)
        ON DELETE CASCADE
);

-- Índices
CREATE INDEX idx_pdf_rag_embedding ON pdf_rag USING hnsw (embedding vector_cosine_ops);
CREATE INDEX idx_conversaciones_usuario ON conversaciones (numero_bot, numero_usuario, creado_el DESC);
CREATE INDEX idx_respuestas_conversacion ON respuestas (numero_bot, id_conversacion, creado_el DESC);
CREATE INDEX idx_metricas_conversacion ON metricas_conversacion (numero_bot, id_conversacion);
