-- Contrato de aulaQuiz para una base vacía. No es una migración de despliegue.
BEGIN;

CREATE TABLE tenants (
    tenant_id text PRIMARY KEY CHECK (tenant_id <> ''),
    name text NOT NULL CHECK (name <> '')
);

CREATE TABLE quizzes (
    tenant_id text NOT NULL REFERENCES tenants (tenant_id),
    id uuid NOT NULL,
    title text NOT NULL CHECK (title <> ''),
    version integer NOT NULL CHECK (version = 1),
    file_hash text NOT NULL CHECK (file_hash ~ '^[0-9a-f]{64}$'),
    PRIMARY KEY (tenant_id, id),
    UNIQUE (tenant_id, file_hash)
);

CREATE TABLE game_sessions (
    tenant_id text NOT NULL,
    id uuid NOT NULL,
    quiz_id uuid NOT NULL,
    started_at timestamptz NOT NULL,
    finished_at timestamptz NOT NULL,
    participants integer NOT NULL CHECK (participants >= 0),
    PRIMARY KEY (tenant_id, id),
    FOREIGN KEY (tenant_id, quiz_id) REFERENCES quizzes (tenant_id, id),
    CHECK (finished_at >= started_at)
);

-- Una entrada por opción, incluidas las opciones sin votos.
CREATE FUNCTION valid_option_counts(counts jsonb, expected integer)
RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$
    SELECT CASE WHEN jsonb_typeof(counts) = 'object' THEN (
        SELECT count(*) BETWEEN 2 AND 4
           AND bool_and(jsonb_typeof(value) = 'number' AND value::text ~ '^[0-9]+$')
           AND sum(CASE WHEN jsonb_typeof(value) = 'number' THEN value::numeric END) = expected
        FROM jsonb_each(counts)
    ) ELSE false END
$$;

CREATE TABLE question_stats (
    tenant_id text NOT NULL,
    session_id uuid NOT NULL,
    question_index integer NOT NULL CHECK (question_index >= 0),
    question_id text NOT NULL,
    correct_count integer NOT NULL,
    total_answers integer NOT NULL CHECK (total_answers >= 0),
    avg_elapsed_ms integer CHECK (avg_elapsed_ms BETWEEN 0 AND 120000),
    option_counts jsonb NOT NULL,
    PRIMARY KEY (tenant_id, session_id, question_index),
    UNIQUE (tenant_id, session_id, question_id),
    FOREIGN KEY (tenant_id, session_id) REFERENCES game_sessions (tenant_id, id)
        ON DELETE CASCADE,
    CHECK (correct_count BETWEEN 0 AND total_answers),
    CHECK ((total_answers = 0) = (avg_elapsed_ms IS NULL)),
    CHECK (valid_option_counts(option_counts, total_answers))
);

COMMIT;
