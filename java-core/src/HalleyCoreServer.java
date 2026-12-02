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

        // 2. Servidor de Telemetría en Vivo (Puerto 9001)
        poolHilos.submit(() -> iniciarServidorPuerto(9001, "TELEMETRIA-VIVO", HalleyCoreServer::manejarSensor));

        // 3. Servidor de Investigadores Concurrentes y Alertas (Puerto 9002)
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
        // Formato esperado desde OCaml: ACTOR|UBICACION|TIPO|VALOR|PAYLOAD_JSON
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

        // Disparo de alertas tempranas (C4)
        if (tipo.contains("CRITICA") || tipo.contains("SIN_TARJETA") || (valor != null && valor < -15.0)) {
            String alerta = "\n>>> [ALERTA EN VIVO " + Instant.now() + "] " + tipo + " en " + ubicacion + " | Actor: " + actor + " <<<";
            for (PrintWriter out : suscriptoresAlertas) {
                out.println(alerta);
                out.flush();
            }
        }
    }

    private static void manejarInvestigador(Socket socket) {
        try (BufferedReader in = new BufferedReader(new InputStreamReader(socket.getInputStream()));
             PrintWriter out = new PrintWriter(socket.getOutputStream(), true)) {

            out.println("=== TERMINAL FORENSE HALLEY-7 (CONEXION CONCURRENTE) ===");
            out.println("Comandos: CONSULTAR | SUSCRIBIR | CORREGIR <id> <nuevo_actor> <motivo> | SALIR");

            String cmd;
            while ((cmd = in.readLine()) != null) {
                if (cmd.equalsIgnoreCase("SALIR")) {
                    suscriptoresAlertas.remove(out);
                    break;
                } else if (cmd.equalsIgnoreCase("SUSCRIBIR")) {
                    suscriptoresAlertas.add(out);
                    out.println("[OK] Suscrito a alertas en tiempo real. Esperando eventos...");
                } else if (cmd.equalsIgnoreCase("CONSULTAR")) {
                    List<String> eventos = DatabaseManager.consultarLineaTiempoAislada("Investigador_CLI", "Linea de tiempo general");
                    out.println("--- SNAPSHOT AISLADO (" + eventos.size() + " eventos) ---");
                    eventos.forEach(out::println);
                    out.println("---------------------------------------");
                } else if (cmd.toUpperCase().startsWith("CORREGIR ")) {
                    String[] p = cmd.split(" ", 4);
                    if (p.length == 4) {
                        DatabaseManager.registrarCorreccion(Long.parseLong(p[1]), "actor_id", p[2], "Investigador_CLI", p[3]);
                        out.println("[OK] Correccion versionada registrada en auditoria.");
                    } else {
                        out.println("[ERROR] Uso: CORREGIR <id_evento> <nuevo_actor> <justificacion>");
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