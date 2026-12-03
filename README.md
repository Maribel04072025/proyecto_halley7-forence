# Sistema Forense de Investigación — Estación Halley-7

Sistema distribuido y multiparadigma para la ingesta, auditoría, deducción lógica y generación de informes forenses sobre el incidente de la **Estación de Investigación Halley-7**.

---

## 1. Arquitectura y Paradigmas Utilizados

El proyecto integra **cuatro paradigmas de programación** y un motor de persistencia relacional blindado para garantizar la cadena de custodia y el procesamiento concurrente:

| Módulo / Carpeta | Lenguaje / Motor | Paradigma | Capacidades que cubre |
| :--- | :--- | :--- | :--- |
| `haskell-ingesta/` | **Haskell** | Funcional Puro | **C1:** Parseo seguro, manejo de registros corruptos y normalización de los 8 archivos base. |
| `prolog-motor/` | **Prolog** | Lógico | **C2:** Motor de inferencia forense, detección de rutas sin ciclos, cortes de energía y deducción de responsabilidades. |
| `java-core/` | **Java 17+** | Orientado a Objetos / Concurrente | **C3, C4, C5:** Recepción en vivo sin pérdida de paquetes, consultas concurrentes aisladas (`REPEATABLE READ`), alertas en tiempo real y auditoría. |
| `servicio-orquestador/` | **OCaml** | Funcional Estáticamente Tipado | **C3, C6:** Simulador de telemetría en vivo y compilación del informe forense oficial mediante tipos algebraicos. |
| `database/` | **PostgreSQL 16** | Relacional / Transaccional | **C5:** Almacenamiento inmutable (`APPEND-ONLY` mediante *triggers*), versionamiento de correcciones y auditoría JSONB. |

---

## 2. Requisitos Previos

Para ejecutar el sistema completo en entorno local (Windows / Linux / macOS) se requiere:
* **Docker Desktop** (para levantar PostgreSQL 16 y compilar/ejecutar OCaml sin dependencias locales).
* **Java JDK 17 o superior** (`javac` y `java` en el `PATH`).
* **GHC / Cabal o Stack** *(para el módulo Haskell — Persona 1)*.
* **SWI-Prolog** *(para el motor lógico — Persona 1)*.

---

## 3. Estructura del Repositorio

```text
proyecto-halley7-forense/
├── arrancar_p2.ps1              # Script automatizado de arranque (BD + Java + OCaml)
├── docker-compose.yml           # Orquestación de PostgreSQL 16
├── database/
│   ├── 01_schema_evidencia.sql  # Tablas maestras y de evidencia (Contrato compartido)
│   └── 02_schema_auditoria.sql  # Triggers de inmutabilidad, versiones y auditoría
├── java-core/
│   ├── lib/postgresql.jar       # Driver JDBC oficial
│   └── src/
│       ├── DatabaseManager.java # Gestión transaccional, snapshots y correcciones
│       └── HalleyCoreServer.java# Servidor TCP multihilo (Puertos 9001 y 9002)
├── servicio-orquestador/
│   └── orquestador.ml           # Simulador en vivo (C3) y generador de informes (C6)
├── haskell-ingesta/             # [Persona 1] Ingesta y normalización pura (C1)
├── prolog-motor/                # [Persona 1] Reglas e inferencia lógica (C2)
└── docs/
    ├── informe.md               # Arquitectura, diagrama UML y análisis técnico
    └── bitacora.md              # Registro cronológico de decisiones técnicas
    