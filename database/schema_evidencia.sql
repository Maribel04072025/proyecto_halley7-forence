
CREATE TABLE IF NOT EXISTS personal_estacion (
    actor_id VARCHAR(20) PRIMARY KEY,      
    nombre_real VARCHAR(100) NOT NULL,
    rol VARCHAR(80) NOT NULL,
    nivel_acceso INT NOT NULL
);
CREATE TABLE IF NOT EXISTS evidencia_eventos (
    id_evento BIGSERIAL PRIMARY KEY,
    fuente VARCHAR(50) NOT NULL,          
    timestamp_evento TIMESTAMPTZ,         
    timestamp_ingesta TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    actor_id VARCHAR(50),                
    ubicacion VARCHAR(80),
    tipo_evento VARCHAR(80) NOT NULL,      
    valor_numerico DOUBLE PRECISION,       
    payload_crudo TEXT NOT NULL,          
    estado_integridad VARCHAR(20) NOT NULL CHECK (estado_integridad IN ('VALIDO', 'CORRUPTO', 'AMBIGUO'))
);

CREATE INDEX idx_eventos_timestamp ON evidencia_eventos(timestamp_evento);
CREATE INDEX idx_eventos_actor ON evidencia_eventos(actor_id);
CREATE INDEX idx_eventos_fuente ON evidencia_eventos(fuente);