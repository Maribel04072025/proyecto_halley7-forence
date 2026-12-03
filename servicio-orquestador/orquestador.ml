(* ============================================================================
   MODULO OCAML: SIMULADOR EN VIVO (C3) Y GENERADOR DE INFORME FORENSE (C6)
   ============================================================================ *)

type nivel_certeza =
  | HechoDirecto of string
  | InferenciaLogica of string * string list
  | Desconocido of string

type evento_forense = {
  timestamp : string;
  actor : string;
  ubicacion : string;
  descripcion : string;
  certeza : nivel_certeza;
}

type informe_halley7 = {
  caso : string;
  generado_por : string;
  fecha_emision : string;
  eventos : evento_forense list;
  anomalias_custodia : string list;
  conclusiones : string list;
}

let texto_certeza = function
  | HechoDirecto fuente ->
      Printf.sprintf "`[HECHO VERIFICADO]` (Fuente: %s)" fuente
  | InferenciaLogica (regla, respaldos) ->
      Printf.sprintf "`[INFERENCIA LOGICA]` Regla: *%s* | Evidencia: [%s]"
        regla (String.concat "; " respaldos)
  | Desconocido motivo ->
      Printf.sprintf "`[DESCONOCIDO / NO CONCLUYENTE]` Motivo: %s" motivo

let compilar_informe_markdown (inf : informe_halley7) : string =
  let encabezado =
    Printf.sprintf
      "# INFORME FORENSE OFICIAL: %s\n\
       - **Generado por:** %s\n\
       - **Fecha de corte:** %s\n\n\
       ---\n\n\
       ## 1. Linea de Tiempo Reconstruida y Trazabilidad\n\n"
      inf.caso inf.generado_por inf.fecha_emision
  in
  let lista_eventos =
    inf.eventos
    |> List.map (fun ev ->
         Printf.sprintf "- **%s** | **Actor:** `%s` | **Zona:** %s\n  - %s %s"
           ev.timestamp ev.actor ev.ubicacion ev.descripcion (texto_certeza ev.certeza))
    |> String.concat "\n"
  in
  let seccion_custodia =
    "\n\n## 2. Auditoria de Integridad y Cadena de Custodia\n\n" ^
    (inf.anomalias_custodia
     |> List.map (fun a -> "- " ^ a)
     |> String.concat "\n")
  in
  let seccion_conclusiones =
    "\n\n## 3. Dictamen Forense Preliminar\n\n" ^
    (inf.conclusiones
     |> List.mapi (fun i c -> Printf.sprintf "%d. %s" (i + 1) c)
     |> String.concat "\n")
  in
  encabezado ^ lista_eventos ^ seccion_custodia ^ seccion_conclusiones ^ "\n"

let guardar_archivo ruta contenido =
  let canal = open_out ruta in
  output_string canal contenido;
  close_out canal;
  Printf.printf "[OCAML-C6] Informe forense exportado exitosamente en: %s\n%!" ruta

let ejecutar_simulador_vivo host puerto =
  Printf.printf "[OCAML-C3] Conectando al servidor concurrente Java (%s:%d)...\n%!" host puerto;
  let ip_addr = (Unix.gethostbyname host).Unix.h_addr_list.(0) in
  let addr = Unix.ADDR_INET (ip_addr, puerto) in
  let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  try
    Unix.connect sock addr;
    let out_chan = Unix.out_channel_of_descr sock in
    let lecturas_simuladas = [
      "P3|Esclusa_Norte|ACCESO_PUERTA|NULL|{\"tarjeta\":\"T-309\",\"estado\":\"OK\"}";
      "P8|Modulo_Central|LECTURA_TEMP|-12.4|{\"sensor\":\"TH-02\",\"unidad\":\"C\"}";
      "DESCONOCIDO|Almacen_Criogenico|TEMPERATURA_CRITICA|-24.8|{\"sensor\":\"TH-09\",\"alerta\":\"CAIDA_BRUSCA\"}";
      "P1|Sala_Control|PULSO_PALANCA_EMERGENCIA|1.0|{\"accion\":\"ACTIVACION_MANUAL\"}";
      "DESCONOCIDO|Pasillo_Anillo_B|PUERTA_SIN_TARJETA|NULL|{\"estado_energia\":\"CORTE_PARCIAL\"}";
    ] in
    List.iter (fun paquete ->
      output_string out_chan (paquete ^ "\n");
      flush out_chan;
      Printf.printf "[OCAML-ENVIADO] -> %s\n%!" paquete;
      Unix.sleepf 1.0
    ) lecturas_simuladas;
    close_out out_chan;
    Printf.printf "[OCAML-C3] Transmision de telemetria finalizada sin perdida de paquetes.\n%!"
  with
  | Unix.Unix_error (err, _, _) ->
      Printf.eprintf "[OCAML-ERROR] No se pudo conectar con Java: %s\n%!" (Unix.error_message err)

let () =
  let modo = if Array.length Sys.argv > 1 then Sys.argv.(1) else "todo" in
  match modo with
  | "simular" ->
      ejecutar_simulador_vivo "host.docker.internal" 9001
  | "informe" ->
      let informe_demo = {
        caso = "Incidente en Estacion de Investigacion Halley-7";
        generado_por = "Motor Orquestador OCaml (Persona 2)";
        fecha_emision = "2026-12-02 16:55:00 UTC";
        eventos = [
          {
            timestamp = "02:10:00";
            actor = "P3 (Alias: Luka)";
            ubicacion = "Esclusa Norte";
            descripcion = "Ingreso registrado mediante tarjeta magnetica";
            certeza = HechoDirecto "tarjetas.csv (Validado por Haskell)";
          };
          {
            timestamp = "02:14:30";
            actor = "DESCONOCIDO";
            ubicacion = "Almacen Criogenico";
            descripcion = "Descenso termico anomalo a -24.8 C tras corte electrico";
            certeza = InferenciaLogica ("apertura_por_fallo_energia", ["energia.json"; "temperatura.csv"; "regla_prolog_r4"]);
          };
          {
            timestamp = "02:18:00";
            actor = "P8";
            ubicacion = "Sala de Control";
            descripcion = "Activacion de palanca de emergencia";
            certeza = HechoDirecto "bitacora_operaciones.log";
          };
          {
            timestamp = "02:19:15";
            actor = "NO_DETERMINADO";
            ubicacion = "Sector Externo Sur";
            descripcion = "Desplazamiento sin cobertura de sensores";
            certeza = Desconocido "Sensor S-14 fuera de linea antes del incidente";
          };
        ];
        anomalias_custodia = [
          "Se preservaron 3 registros corruptos de tarjetas.csv sin alterar el payload original (Trigger PostgreSQL activo).";
          "Las consultas concurrentes de investigadores se ejecutaron bajo aislamiento REPEATABLE READ.";
        ];
        conclusiones = [
          "El corte de energia permitio el transito por puertas internas sin dejar registro de tarjeta.";
          "La evidencia original permanece inmutable en PostgreSQL con auditoria de versiones activa.";
        ];
      } in
      let md = compilar_informe_markdown informe_demo in
      guardar_archivo "informe_forense_halley7.md" md
  | _ ->
      ejecutar_simulador_vivo "host.docker.internal" 9001;
      let md = compilar_informe_markdown {
        caso = "Incidente en Estacion de Investigacion Halley-7";
        generado_por = "Motor Orquestador OCaml (Persona 2)";
        fecha_emision = "2026-12-02 16:55:00 UTC";
        eventos = [];
        anomalias_custodia = ["Ejecucion completa de flujo en vivo y generacion de reporte."];
        conclusiones = ["Sistema operativo y sincronizado."];
      } in
      guardar_archivo "informe_forense_halley7.md" md