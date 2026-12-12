-- Ejecutar en una base descartable después de schema.expected.sql.
BEGIN;

INSERT INTO tenants VALUES ('default', 'Piloto'), ('other', 'Prueba');
INSERT INTO quizzes VALUES
    ('default', '00000000-0000-0000-0000-000000000001', 'Quiz', 1, repeat('a', 64)),
    ('other',   '00000000-0000-0000-0000-000000000002', 'Quiz', 1, repeat('a', 64));
INSERT INTO game_sessions VALUES
    ('default', '00000000-0000-0000-0000-000000000003',
     '00000000-0000-0000-0000-000000000001', '2026-12-12 10:00Z', '2026-12-12 10:05Z', 2);
INSERT INTO question_stats VALUES
    ('default', '00000000-0000-0000-0000-000000000003', 0, 'q1', 1, 2, 750, '{"a":1,"b":1}'),
    ('default', '00000000-0000-0000-0000-000000000003', 1, 'q2', 0, 0, NULL, '{"a":0,"b":0}');

DO $tests$
DECLARE
    sid constant uuid := '00000000-0000-0000-0000-000000000003';
    bad jsonb;
BEGIN
    BEGIN
        INSERT INTO game_sessions VALUES ('other', sid,
            '00000000-0000-0000-0000-000000000001', now(), now(), 2);
        RAISE EXCEPTION 'Se aceptó un quiz de otro tenant';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO question_stats VALUES ('other', sid, 0, 'q1', 0, 0, NULL, '{"a":0,"b":0}');
        RAISE EXCEPTION 'Se aceptó una sesión de otro tenant';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO game_sessions SELECT * FROM game_sessions WHERE tenant_id = 'default' AND id = sid;
        RAISE EXCEPTION 'Se duplicó el cierre';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO question_stats VALUES ('default', sid, 0, 'q3', 0, 0, NULL, '{"a":0,"b":0}');
        RAISE EXCEPTION 'Se duplicó el índice';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO question_stats VALUES ('default', sid, 2, 'q1', 0, 0, NULL, '{"a":0,"b":0}');
        RAISE EXCEPTION 'Se duplicó la pregunta';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    FOREACH bad IN ARRAY ARRAY[
        '[]'::jsonb, 'null', '{}', '{"a":2}', '{"a":2,"b":0,"c":0,"d":0,"e":0}',
        '{"a":1,"b":0}', '{"a":-1,"b":3}', '{"a":1.5,"b":0.5}',
        '{"a":2,"b":"0"}', '{"a":2,"b":null}'
    ] LOOP
        BEGIN
            UPDATE question_stats SET option_counts = bad
            WHERE tenant_id = 'default' AND session_id = sid AND question_index = 0;
            RAISE EXCEPTION 'Distribución inválida aceptada: %', bad;
        EXCEPTION WHEN check_violation THEN NULL;
        END;
    END LOOP;
    BEGIN
        UPDATE question_stats SET correct_count = 3 WHERE tenant_id = 'default' AND session_id = sid;
        RAISE EXCEPTION 'Se aceptaron aciertos en exceso';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE question_stats SET avg_elapsed_ms = 0
        WHERE tenant_id = 'default' AND session_id = sid AND question_index = 1;
        RAISE EXCEPTION 'Se aceptó un promedio sin respuestas';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE game_sessions SET finished_at = started_at - interval '1 second'
        WHERE tenant_id = 'default' AND id = sid;
        RAISE EXCEPTION 'Se aceptó una duración negativa';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    IF (SELECT count(*) FROM question_stats WHERE tenant_id = 'default' AND session_id = sid) <> 2 THEN
        RAISE EXCEPTION 'Faltan preguntas en el reporte';
    END IF;
    DELETE FROM game_sessions WHERE tenant_id = 'default' AND id = sid;
    IF EXISTS (SELECT 1 FROM question_stats WHERE tenant_id = 'default' AND session_id = sid) THEN
        RAISE EXCEPTION 'Falló el borrado en cascada';
    END IF;
END
$tests$;

ROLLBACK;
