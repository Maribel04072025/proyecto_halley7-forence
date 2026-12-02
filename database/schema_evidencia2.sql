
CREATE OR REPLACE FUNCTION bloquear_modificacion_evidencia()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'VIOLACION DE CUSTODIA: La tabla evidencia_eventos es inmutable (% no permitido). Registre una correccion versionada.', TG_OP;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_inmutabilidad_evidencia ON evidencia_eventos;
CREATE TRIGGER trg_inmutabilidad_evidencia
BEFORE UPDATE OR DELETE ON evidencia_eventos
FOR EACH ROW EXECUTE FUNCTION bloquear_modificacion_evidencia();

CREATE TABLE IF NOT EXISTS correcciones_evidencia (
    id_correccion BIGSERIAL PRIMARY KEY,
    id_evento_original BIGINT NOT NULL REFERENCES evidencia_eventos(id_evento),
    version INT NOT NULL,
    campo_corregido VARCHAR(50) NOT NULL,
    valor_anterior TEXT,
    valor_nuevo TEXT NOT NULL,
    investigador VARCHAR(80) NOT NULL,
    justificacion TEXT NOT NULL,
    timestamp_correccion TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (id_evento_original, campo_corregido, version)
);

CREATE OR REPLACE VIEW vista_evidencia_actual AS
SELECT 
    e.id_evento,
    e.fuente,
    e.timestamp_evento,
    e.timestamp_ingesta,
    COALESCE(
        (SELECT c.valor_nuevo FROM correcciones_evidencia c 
         WHERE c.id_evento_original = e.id_evento AND c.campo_corregido = 'actor_id' 
         ORDER BY c.version DESC LIMIT 1),
        e.actor_id
    ) AS actor_id_efectivo,
    e.ubicacion,
    e.tipo_evento,
    e.valor_numerico,
    e.estado_integridad,
    e.payload_crudo
FROM evidencia_eventos e;
CREATE TABLE IF NOT EXISTS auditoria_consultas (
    id_consulta BIGSERIAL PRIMARY KEY,
    investigador VARCHAR(80) NOT NULL,
    pregunta TEXT NOT NULL,
    snapshot_corte TIMESTAMPTZ NOT NULL,
    respuesta_json JSONB NOT NULL,
    timestamp_consulta TIMESTAMPTZ NOT NULL DEFAULT NOW()
);