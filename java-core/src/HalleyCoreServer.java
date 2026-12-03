import java.io.*;
import java.net.*;
import java.time.Instant;
import java.util.List;
import java.util.concurrent.*;

public class HalleyCoreServer {

    private static final BlockingQueue<String> colaIngestaVivo = new LinkedBlockingQueue<>(10_000);
    private static final List<PrintWriter> suscriptoresAlertas = new CopyOnWriteArrayList<>();
    private static final ExecutorService poolHilos = Executors.newCachedThreadPool();

    public static void main(String[] args) {
        poolHilos.submit(() -> {
            while (!Thread.currentThread().isInterrupted()) {
                try {
                    String paquete = colaIngestaVivo.take();
                    procesarPaqueteSensor(paquete);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                }
            }
        });

        // Servidor de Telemetria en Vivo (Puerto 9001 - C3)
        poolHilos.submit(() -> iniciarServidorPuerto(9001, "TELEMETRIA-VIVO", HalleyCoreServer::manejarSensor));

        // Servidor de Investigadores Concurrentes y Motor Logico (Puerto 9002 - C2 + C4 + C5)
        iniciarServidorPuerto(9002, "INVESTIGADORES-CLI", HalleyCoreServer::manejarInvestigador);
    }

    private static void iniciarServidorPuerto(int puerto, String nombre, java.util.function.Consumer<Socket> handler) {
        try (ServerSocket server = new ServerSocket(puerto)) {
            System.out.println("[JAVA-CORE] Servicio " + nombre + " activo en puerto " + puerto);
            while (true) {
                Socket cliente = server.accept();
                poolHilos.submit(() -> handler.accept(cliente));
            }
        } catch (IOException e) {
            System.err.println("[FATAL] Error en puerto " + puerto + ": " + e.getMessage());
        }
    }

    private static void manejarSensor(Socket socket) {
        try (BufferedReader in = new BufferedReader(new InputStreamReader(socket.getInputStream()))) {
            String linea;
            while ((linea = in.readLine()) != null) {
                if (!colaIngestaVivo.offer(linea)) {
                    System.err.println("[ALERTA] Cola de ingesta llena!");
                }
            }
        } catch (IOException e) {
            System.out.println("[TELEMETRIA] Sensor desconectado: " + e.getMessage());
        }
    }

    private static void procesarPaqueteSensor(String paquete) {
        String[] partes = paquete.split("\\|", 5);
        if (partes.length < 5) {
            DatabaseManager.insertarEventoVivo("sensor_vivo", "DESCONOCIDO", "DESCONOCIDA",
                    "PAQUETE_MALFORMADO", null, paquete, "CORRUPTO");
            return;
        }

        String actor = partes[0];
        String ubicacion = partes[1];
        String tipo = partes[2];
        Double valor = partes[3].equals("NULL") ? null : Double.parseDouble(partes[3]);
        String payload = partes[4];

        DatabaseManager.insertarEventoVivo("sensor_vivo", actor, ubicacion, tipo, valor, payload, "VALIDO");
        System.out.println("[INGESTA-OK] " + tipo + " en " + ubicacion + " (" + actor + ")");

        if (tipo.contains("CRITICA") || tipo.contains("SIN_TARJETA") || (valor != null && valor < -15.0)) {
            String alerta = "\n>>> [ALERTA EN VIVO " + Instant.now() + "] " + tipo + " en " + ubicacion + " | Actor: " + actor + " <<<";
            for (PrintWriter out : suscriptoresAlertas) {
                out.println(alerta);
                out.flush();
            }
        }
    }

    // Puente de comunicacion automatico hacia SWI-Prolog (Capacidad C2)
    private static String consultarProlog(String goalProlog) {
        StringBuilder salida = new StringBuilder();
        try {
            ProcessBuilder pb = new ProcessBuilder(
                "swipl", "-q", "-s", "forense.pl", "-g", goalProlog, "-t", "halt"
            );
            pb.directory(new File("prolog-motor"));
            pb.redirectErrorStream(true);
            Process proceso = pb.start();

            try (BufferedReader reader = new BufferedReader(new InputStreamReader(proceso.getInputStream()))) {
                String linea;
                while ((linea = reader.readLine()) != null) {
                    salida.append(linea).append("\n");
                }
            }
            proceso.waitFor(5, TimeUnit.SECONDS);
        } catch (Exception e) {
            return "[PROLOG-ERROR] No se pudo ejecutar el motor logico: " + e.getMessage();
        }
        String res = salida.toString().trim();
        return res.isEmpty() ? "[PROLOG] Sin soluciones / Falso segun la evidencia disponible." : res;
    }

    private static void manejarInvestigador(Socket socket) {
        try (BufferedReader in = new BufferedReader(new InputStreamReader(socket.getInputStream()));
             PrintWriter out = new PrintWriter(socket.getOutputStream(), true)) {

            out.println("=== TERMINAL FORENSE HALLEY-7 (CONEXION CONCURRENTE) ===");
            out.println("Comandos: CONSULTAR | SUSCRIBIR | CORREGIR <id> <actor> <motivo> | ANOMALIAS | TERMICA | RUTA <ori> <dest> <min> | PRESENCIA <id> <mod> <ts> | SALIR");

            String cmd;
            while ((cmd = in.readLine()) != null) {
                String cTrim = cmd.trim();
                if (cTrim.equalsIgnoreCase("SALIR")) {
                    suscriptoresAlertas.remove(out);
                    break;
                } else if (cTrim.equalsIgnoreCase("SUSCRIBIR")) {
                    suscriptoresAlertas.add(out);
                    out.println("[OK] Suscrito a alertas en tiempo real. Esperando eventos...");
                } else if (cTrim.equalsIgnoreCase("CONSULTAR")) {
                    List<String> eventos = DatabaseManager.consultarLineaTiempoAislada("Investigador_CLI", "Linea de tiempo general");
                    out.println("--- SNAPSHOT AISLADO (" + eventos.size() + " eventos) ---");
                    eventos.forEach(out::println);
                    out.println("---------------------------------------");
                } else if (cTrim.toUpperCase().startsWith("CORREGIR ")) {
                    String[] p = cTrim.split(" ", 4);
                    if (p.length == 4) {
                        DatabaseManager.registrarCorreccion(Long.parseLong(p[1]), "actor_id", p[2], "Investigador_CLI", p[3]);
                        out.println("[OK] Correccion versionada registrada en auditoria.");
                    } else {
                        out.println("[ERROR] Uso: CORREGIR <id_evento> <nuevo_actor> <justificacion>");
                    }
                } else if (cTrim.equalsIgnoreCase("ANOMALIAS")) {
                    String goal = "forall(anomalia_ingesta(F, T, E), format('[~w | ~w] ~w~n', [F, T, E]))";
                    out.println("--- DEDUCCION PROLOG: ANOMALIAS DE INGESTA ---");
                    out.println(consultarProlog(goal));
                } else if (cTrim.equalsIgnoreCase("TERMICA")) {
                    String goal = "forall(anomalia_termica_almacen(TS, Temp, Ev), format('Hora: ~w | Temp ALM: ~w C | Evidencia: ~w~n', [TS, Temp, Ev]))";
                    out.println("--- DEDUCCION PROLOG: ANOMALIA TERMICA ALMACEN ---");
                    out.println(consultarProlog(goal));
                } else if (cTrim.toUpperCase().startsWith("RUTA ")) {
                    String[] p = cTrim.split(" ");
                    if (p.length == 4) {
                        String goal = String.format("forall(recorrido_viable(%s, %s, %s, R, T), format('Ruta viable: ~w (~w min)~n', [R, T]))", p[1].toLowerCase(), p[2].toLowerCase(), p[3]);
                        out.println("--- DEDUCCION PROLOG: VIABILIDAD DE RUTA ---");
                        out.println(consultarProlog(goal));
                    } else {
                        out.println("[ERROR] Uso: RUTA <origen> <destino> <max_minutos> (ej: RUTA gen ext 4)");
                    }
                } else if (cTrim.toUpperCase().startsWith("PRESENCIA ")) {
                    String[] p = cTrim.split(" ");
                    if (p.length == 4) {
                        String goal = String.format("forall(estado_presencia(%s, %s, '%s', Est, Ev), format('Estado: ~w | Sostén: ~w~n', [Est, Ev]))", p[1].toLowerCase(), p[2].toLowerCase(), p[3]);
                        out.println("--- DEDUCCION PROLOG: PRESENCIA Y HONESTIDAD EPISTEMICA ---");
                        out.println(consultarProlog(goal));
                    } else {
                        out.println("[ERROR] Uso: PRESENCIA <persona> <modulo> <timestamp_utc>");
                    }
                } else {
                    out.println("[ERROR] Comando no reconocido.");
                }
            }
        } catch (IOException e) {
            System.out.println("[CLI] Investigador desconectado.");
        }
    }
}
