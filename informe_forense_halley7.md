# INFORME FORENSE OFICIAL: Incidente en Estacion de Investigacion Halley-7
- **Generado por:** Motor Orquestador OCaml + Java Snapshot (Persona 2)
- **Fecha de corte:** 2026-12-02 (Consulta en tiempo real)

---

## 1. Linea de Tiempo Reconstruida desde PostgreSQL (Snapshot Aislado)

- **2026-12-02 22:57:38.901584** | **Actor:** `Actor: P3` | **Zona:** Lugar: Esclusa_Norte
  - ACCESO_PUERTA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 22:57:39.074717** | **Actor:** `Actor: P8` | **Zona:** Lugar: Modulo_Central
  - LECTURA_TEMP [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 22:57:39.528683** | **Actor:** `Actor: DESCONOCIDO` | **Zona:** Lugar: Almacen_Criogenico
  - TEMPERATURA_CRITICA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 22:57:40.525364** | **Actor:** `Actor: P1` | **Zona:** Lugar: Sala_Control
  - PULSO_PALANCA_EMERGENCIA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 22:57:41.529188** | **Actor:** `Actor: DESCONOCIDO` | **Zona:** Lugar: Pasillo_Anillo_B
  - PUERTA_SIN_TARJETA [VALIDO] `[INFERENCIA LOGICA]` Regla: *actividad_sin_identificacion* | Evidencia: [vista_evidencia_actual; #5]
- **2026-12-02 23:21:30.259388** | **Actor:** `Actor: P3` | **Zona:** Lugar: Esclusa_Norte
  - ACCESO_PUERTA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 23:21:30.820106** | **Actor:** `Actor: P8` | **Zona:** Lugar: Modulo_Central
  - LECTURA_TEMP [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 23:21:31.784663** | **Actor:** `Actor: DESCONOCIDO` | **Zona:** Lugar: Almacen_Criogenico
  - TEMPERATURA_CRITICA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 23:21:32.765509** | **Actor:** `Actor: P1` | **Zona:** Lugar: Sala_Control
  - PULSO_PALANCA_EMERGENCIA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-02 23:21:33.786158** | **Actor:** `Actor: DESCONOCIDO` | **Zona:** Lugar: Pasillo_Anillo_B
  - PUERTA_SIN_TARJETA [VALIDO] `[INFERENCIA LOGICA]` Regla: *actividad_sin_identificacion* | Evidencia: [vista_evidencia_actual; #10]
- **2026-12-03 00:39:02.0243** | **Actor:** `Actor: P3` | **Zona:** Lugar: Esclusa_Norte
  - ACCESO_PUERTA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-03 00:39:02.868175** | **Actor:** `Actor: P8` | **Zona:** Lugar: Modulo_Central
  - LECTURA_TEMP [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-03 00:39:06.926317** | **Actor:** `Actor: DESCONOCIDO` | **Zona:** Lugar: Almacen_Criogenico
  - TEMPERATURA_CRITICA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-03 00:39:07.330469** | **Actor:** `Actor: P1` | **Zona:** Lugar: Sala_Control
  - PULSO_PALANCA_EMERGENCIA [VALIDO] `[DESCONOCIDO / NO CONCLUYENTE]` Motivo: Registro marcado como CORRUPTO en ingesta
- **2026-12-03 00:39:07.943738** | **Actor:** `Actor: DESCONOCIDO` | **Zona:** Lugar: Pasillo_Anillo_B
  - PUERTA_SIN_TARJETA [VALIDO] `[INFERENCIA LOGICA]` Regla: *actividad_sin_identificacion* | Evidencia: [vista_evidencia_actual; #15]

## 2. Auditoria de Integridad y Cadena de Custodia

- Total de eventos consolidados desde vista_evidencia_actual: 15 registros.
- Trigger PostgreSQL activo: 0 modificaciones destructivas permitidas sobre evidencia_eventos.
- Consulta auditada automaticamente en la tabla auditoria_consultas bajo aislamiento REPEATABLE READ.

## 3. Dictamen Forense Preliminar

1. Los eventos con actor DESCONOCIDO o estado CORRUPTO fueron clasificados automaticamente mediante tipos algebraicos de OCaml.
2. Toda correccion posterior queda trazada por version en correcciones_evidencia sin alterar la fuente original.
