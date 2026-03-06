-- ================================================================
-- CRUD: audit_logs
-- Función segura para registrar auditoría desde el backend.
-- El backend llama: SELECT fn_log_audit(...) en lugar de hacer
-- un INSERT directo, eliminando la necesidad de permisos de escritura
-- directa sobre la tabla audit_logs.
-- ================================================================
-- ================================================================
-- Función: generate_audit_id
-- Propósito: Generar un identificador único para los registros de auditoría.
-- Esto evita errores al ser llamado desde triggers y otras funciones.
-- ================================================================

CREATE OR REPLACE FUNCTION generate_audit_id()
RETURNS TEXT AS $$
BEGIN
    -- Retorna 'AUD_' seguido de la marca de tiempo actual en formato Unix (Epoch)
    -- Ejemplo: 'AUD_1709683476'
    RETURN 'AUD_' || TRUNC(EXTRACT(EPOCH FROM NOW()));
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION fn_log_audit(
    p_table_name  VARCHAR(100),
    p_record_id   VARCHAR(50),
    p_action      VARCHAR(20),
    p_notes       TEXT
)
RETURNS VOID AS $$
DECLARE
    v_audit_id TEXT;
BEGIN
    -- Llamar a la función que genera el ID de auditoría
    v_audit_id := generate_audit_id();

    INSERT INTO audit_logs (
        audit_id,
        table_name,
        record_id,
        action,
        new_values,
        changed_at
    ) VALUES (
        v_audit_id,
        p_table_name,
        p_record_id,
        p_action,
        json_build_object('notes', p_notes),
        CURRENT_TIMESTAMP
    );

EXCEPTION
    WHEN OTHERS THEN
        -- La auditoría nunca debe bloquear la operación principal
        RAISE WARNING 'fn_log_audit: error al registrar auditoría para tabla %, id %: %',
            p_table_name, p_record_id, SQLERRM;
END;
$$ LANGUAGE plpgsql;

-- Comentario de seguridad:
-- GRANT EXECUTE ON FUNCTION fn_log_audit TO converlang_api;
-- REVOKE INSERT, UPDATE, DELETE ON audit_logs FROM converlang_api;
