# Informe Técnico: Sistema Forense de Investigación — Estación Halley-7

## 1. Arquitectura General del Sistema

El sistema implementa una arquitectura desacoplada por capas y paradigmas de programación, diseñada para garantizar la inmutabilidad de la evidencia, el procesamiento concurrente en tiempo real y la trazabilidad lógica de las deducciones forenses.

```text
+-------------------+       +------------------------+       +-----------------------+
|  Archivos Crudos  |       |   Telemetría en Vivo   |       |     Investigadores    |
| (8 fuentes base)  |       |   (Simulador OCaml)    |       |  (Clientes Concurrentes)|
+---------+---------+       +-----------+------------+       +-----------+-----------+
          |                             |                                |
          v                             | TCP :9001                      | TCP :9002
+-------------------+                   v                                v
|  Ingesta Pura     |       +--------------------------------------------------------+
|     (Haskell)     |       |          Núcleo Concurrente y Custodia (Java)          |
|  - Parseo seguro  |       |  - LinkedBlockingQueue (Ingesta sin pérdida - C3)      |
|  - Normalización  |       |  - Transacciones REPEATABLE READ (Snapshots - C4)      |
+---------+---------+       |  - Bus de Alertas en Tiempo Real (CopyOnWriteArrayList) |
          |                 +-----------+--------------------------------+-----------+
          |                             |                                |
          +--------------+--------------+                                |
                         | JDBC / SQL (APPEND-ONLY)                      |
                         v                                               v
          +-----------------------------------+            +-------------------------+
          |       PostgreSQL 16 (Docker)      |            |  Motor Lógico (Prolog)  |
          |  - evidencia_eventos (Inmutable)  |<---------->|  - Inferencia espacial  |
          |  - correcciones_evidencia (v1..N) |            |  - Reglas de energía    |
          |  - auditoria_consultas (JSONB)    |            |  - Detección de ciclos  |
          +-----------------------------------+            +------------+------------+
                                                                        |
                                                                        v
                                                           +-------------------------+
                                                           |  Orquestador y Reportes |
                                                           |         (OCaml)         |
                                                           |  - Tipos Algebraicos    |
                                                           |  - Informe Final (C6)   |
                                                           +-------------------------+

```

   ### 1.2 Diagrama de Clases y Estructuras de Dominio (UML)

El siguiente diagrama modela las clases del núcleo concurrente en **Java**, las entidades persistentes en **PostgreSQL** y los tipos algebraicos de dominio en **OCaml**:

```mermaid
classDiagram
    class HalleyCoreServer {
        -BlockingQueue~String~ colaIngestaVivo
        -List~PrintWriter~ suscriptoresAlertas
        -ExecutorService poolHilos
        +main(String[] args) void
        -iniciarServidorPuerto(int puerto, String nombre, Consumer handler) void
        -manejarSensor(Socket socket) void
        -procesarPaqueteSensor(String paquete) void
        -manejarInvestigador(Socket socket) void
    }

    class DatabaseManager {
        -String URL
        -String USER
        -String PASS
        +getConnection() Connection
        +insertarEventoVivo(...) void
        +consultarLineaTiempoAislada(String investigador, String pregunta) List~String~
        +registrarCorreccion(long idEvento, String campo, String valorNuevo, String investigador, String justificacion) void
        -registrarAuditoria(Connection conn, String investigador, String pregunta, Instant snapshot, int totalFilas) void
    }

    class EvidenciaEvento {
        <<Tabla Inmutable>>
        +Long id_evento
        +String fuente
        +Timestamp timestamp_evento
        +Timestamp timestamp_ingesta
        +String actor_id
        +String ubicacion
        +String tipo_evento
        +Double valor_numerico
        +String payload_crudo
        +String estado_integridad
    }

    class CorreccionEvidencia {
        <<Tabla Versionada>>
        +Long id_correccion
        +Long id_evento_original
        +Int version
        +String campo_corregido
        +String valor_anterior
        +String valor_nuevo
        +String investigador
        +String justificacion
    }

    class AuditoriaConsulta {
        <<Tabla Auditoria>>
        +Long id_consulta
        +String investigador
        +String pregunta
        +Timestamp snapshot_corte
        +JSONB respuesta_json
    }

    class InformeHalley7 {
        <<OCaml Record>>
        +string caso
        +string generado_por
        +string fecha_emision
        +evento_forense list eventos
        +string list anomalias_custodia
        +string list conclusiones
        +compilar_informe_markdown() string
    }

    class EventoForense {
        <<OCaml Record>>
        +string timestamp
        +string actor
        +string ubicacion
        +string descripcion
        +nivel_certeza certeza
    }

    class NivelCerteza {
        <<OCaml Variant>>
        +HechoDirecto(string fuente)
        +InferenciaLogica(string regla, string list respaldos)
        +Desconocido(string motivo)
    }

    HalleyCoreServer --> DatabaseManager : invoca persistencia y consultas
    DatabaseManager ..> EvidenciaEvento : inserta (APPEND-ONLY)
    DatabaseManager ..> CorreccionEvidencia : versiona enmiendas
    DatabaseManager ..> AuditoriaConsulta : registra snapshots
    CorreccionEvidencia "0..*" --> "1" EvidenciaEvento : corrige (FK)
    InformeHalley7 "1" *-- "1..*" EventoForense : contiene
    EventoForense "1" *-- "1" NivelCerteza : clasifica certeza     
    ```                                                   