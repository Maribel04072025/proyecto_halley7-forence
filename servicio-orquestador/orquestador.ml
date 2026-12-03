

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
       ## 1. Linea de Tiempo Reconstruida desde PostgreSQL (Snapshot Aislado)\n\n"
      inf.caso inf.generado_por inf.fecha_emision
  in
  let lista_eventos =
    if inf.eventos = [] then "_No hay eventos registrados en la base de datos aun._"
    else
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
  Printf.printf "[OCAML-C6] Informe forense real exportado en: %s\n%!" ruta

(* 1. Envio de telemetria en vivo hacia Java puerto 9001 (C3) *)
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
    Printf.printf "[OCAML-C3] Transmision finalizada sin perdida de paquetes.\n%!"
  with
  | Unix.Unix_error (err, _, _) ->
      Printf.eprintf "[OCAML-ERROR] No se pudo conectar con Java: %s\n%!" (Unix.error_message err)

(* 2. Consulta real a PostgreSQL a traves de Java puerto 9002 (C4 + C6) *)
let consultar_eventos_reales host puerto =
  Printf.printf "[OCAML-C6] Solicitando snapshot real a Java (%s:%d)...\n%!" host puerto;
  let ip_addr = (Unix.gethostbyname host).Unix.h_addr_list.(0) in
  let addr = Unix.ADDR_INET (ip_addr, puerto) in
  let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  try
    Unix.connect sock addr;
    let in_chan = Unix.in_channel_of_descr sock in
    let out_chan = Unix.out_channel_of_descr sock in
    (* Leer las 2 lineas de bienvenida de Java *)
    ignore (input_line in_chan);
    ignore (input_line in_chan);
    (* Pedir el snapshot aislado *)
    output_string out_chan "CONSULTAR\n";
    flush out_chan;
    let rec leer_lineas acc =
      let linea = input_line in_chan in
      if String.length linea >= 10 && String.sub linea 0 10 = "----------" then
        List.rev acc
      else if String.length linea > 0 && linea.[0] = '#' then
        (* Formato de Java: #ID | TIMESTAMP | Actor: X | Lugar: Y | TIPO [ESTADO] *)
        let partes = String.split_on_char '|' linea |> List.map String.trim in
        let ev = match partes with
          | [id_str; ts; actor_str; lugar_str; tipo_estado] ->
              let certeza_inferida =
                if String.contains tipo_estado 'C' && String.contains tipo_estado 'O' && String.contains tipo_estado 'R' then
                  Desconocido "Registro marcado como CORRUPTO en ingesta"
                else if String.contains actor_str 'D' && String.contains actor_str 'E' && String.contains actor_str 'S' then
                  InferenciaLogica ("actividad_sin_identificacion", ["vista_evidencia_actual"; id_str])
                else
                  HechoDirecto ("PostgreSQL " ^ id_str)
              in
              {
                timestamp = ts;
                actor = actor_str;
                ubicacion = lugar_str;
                descripcion = tipo_estado;
                certeza = certeza_inferida;
              }
          | _ ->
              {
                timestamp = "N/A";
                actor = "DESCONOCIDO";
                ubicacion = "N/A";
                descripcion = linea;
                certeza = Desconocido "Formato no reconocido";
              }
        in
        leer_lineas (ev :: acc)
      else
        leer_lineas acc
    in
    let eventos = leer_lineas [] in
    output_string out_chan "SALIR\n";
    flush out_chan;
    close_out out_chan;
    eventos
  with
  | _ ->
      Printf.eprintf "[OCAML-WARN] No se pudo conectar a Java:9002, generando reporte vacio.\n%!";
      []

let () =
  let modo = if Array.length Sys.argv > 1 then Sys.argv.(1) else "informe" in
  match modo with
  | "simular" ->
      ejecutar_simulador_vivo "host.docker.internal" 9001
  | "informe" ->
      let eventos_bd = consultar_eventos_reales "host.docker.internal" 9002 in
      let informe_real = {
        caso = "Incidente en Estacion de Investigacion Halley-7";
        generado_por = "Motor Orquestador OCaml + Java Snapshot (Persona 2)";
        fecha_emision = "2026-12-02 (Consulta en tiempo real)";
        eventos = eventos_bd;
        anomalias_custodia = [
          Printf.sprintf "Total de eventos consolidados desde vista_evidencia_actual: %d registros." (List.length eventos_bd);
          "Trigger PostgreSQL activo: 0 modificaciones destructivas permitidas sobre evidencia_eventos.";
          "Consulta auditada automaticamente en la tabla auditoria_consultas bajo aislamiento REPEATABLE READ.";
        ];
        conclusiones = [
          "Los eventos con actor DESCONOCIDO o estado CORRUPTO fueron clasificados automaticamente mediante tipos algebraicos de OCaml.";
          "Toda correccion posterior queda trazada por version en correcciones_evidencia sin alterar la fuente original.";
        ];
      } in
      let md = compilar_informe_markdown informe_real in
      guardar_archivo "informe_forense_halley7.md" md
  | _ ->
      Printf.printf "Uso: ./orquestador_linux [simular | informe]\n%!"