

```markdown
# Bitácora de Decisiones Técnicas — Proyecto Halley-7

Registro cronológico de decisiones de arquitectura, compromisos técnicos (*trade-offs*) y resolución de problemas durante el desarrollo.

---

### Entrada 1: Definición de Arquitectura y División de Responsabilidades
* **Responsables:** Persona 1 y Persona 2
* **Decisión:** Dividir el sistema por capas funcionales y paradigmas: Persona 1 asume el análisis estático y deducción lógica (Haskell + Prolog), mientras Persona 2 asume la infraestructura concurrente, persistencia inmutable y generación de reportes (PostgreSQL + Java + OCaml).
* **Justificación:** Minimiza conflictos de *merge* en Git al separar carpetas por servicio (`haskell-ingesta/`, `prolog-motor/`, `java-core/`, `servicio-orquestador/`, `database/`) y permite desarrollar ambos frentes en paralelo una vez acordado el esquema SQL.

---

### Entrada 2: Elección de PostgreSQL y Blindaje por Triggers (Capacidad C5)
* **Responsable:** Persona 2
* **Decisión:** Desplegar PostgreSQL 16 mediante Docker Compose e implementar un trigger `BEFORE UPDATE OR DELETE` sobre la tabla `evidencia_eventos`, complementado con una tabla `correcciones_evidencia` y una vista consolidada (`vista_evidencia_actual`).
* **Alternativas descartadas:** Controlar la inmutabilidad únicamente desde el código Java (descartado porque un acceso directo a la base de datos o un error en otro módulo podría alterar evidencia histórica).
* **Impacto:** Garantiza cumplimiento estricto de cadena de custodia a nivel de motor de almacenamiento.

---

### Entrada 3: Desacoplamiento de Ingesta en Vivo con `LinkedBlockingQueue` (Capacidad C3)
* **Responsable:** Persona 2
* **Decisión:** En `HalleyCoreServer.java`, separar los hilos que leen sockets TCP (`puerto 9001`) del hilo que ejecuta los `INSERT` en PostgreSQL mediante una cola bloqueante en memoria (`LinkedBlockingQueue` con capacidad de 10,000 eventos).
* **Justificación:** Si la base de datos sufre latencia momentánea o bloqueo por consultas pesadas, los hilos de red siguen recibiendo lecturas de sensores sin bloquear al emisor ni perder paquetes.

---

### Entrada 4: Aislamiento de Instantáneas para Investigadores Concurrentes (Capacidad C4)
* **Responsable:** Persona 2
* **Decisión:** Configurar las consultas de línea de tiempo en `DatabaseManager.java` con transacciones explícitas en nivel `Connection.TRANSACTION_REPEATABLE_READ` y registrar cada ejecución en `auditoria_consultas` con su marca de tiempo exacta (`snapshot_corte`).
* **Justificación:** Evita inconsistencias cuando dos investigadores realizan la misma consulta simultáneamente mientras siguen ingresando eventos en tiempo real desde el simulador OCaml.

---

### Entrada 5: Modelado de Certeza Forense con Tipos Variantes en OCaml (Capacidad C6)
* **Responsable:** Persona 2
* **Decisión:** Representar cada evento del informe forense en `orquestador.ml` mediante el tipo variante `nivel_certeza` con tres constructores disjuntos (`HechoDirecto`, `InferenciaLogica`, `Desconocido`) y compilar el módulo mediante contenedor oficial `ocaml/opam:alpine`.
* **Justificación:** El *pattern matching* exhaustivo de OCaml obliga en tiempo de compilación a distinguir explícitamente entre hechos observados, deducciones de Prolog y vacíos de información. El uso de Docker garantiza reproducibilidad del compilador entre distintos sistemas operativos.

---

### Entrada 6: Parseo Puro y Normalización de Archivos Base (Capacidad C1)
* **Responsable:** Persona 1
* **Decisión:** *(Pendiente de completar por Persona 1 con las decisiones tomadas en Haskell).*

---

### Entrada 7: Motor de Reglas y Prevención de Ciclos en Prolog (Capacidad C2)
* **Responsable:** Persona 1
* **Decisión:** *(Pendiente de completar por Persona 1 con las decisiones tomadas en Prolog).*