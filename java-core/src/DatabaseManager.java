import java.sql.*;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

public class DatabaseManager {
    private static final String URL = "jdbc:postgresql://localhost:5432/halley7_forense";
    private static final String USER = "forense_admin";
    private static final String PASS = "halley7_secret_password";

    public static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(URL, USER, PASS);
    }

    public static void insertarEventoVivo(String fuente, String actorId, String ubicacion,
                                          String tipoEvento, Double valorNumerico,
                                          String payloadCrudo, String estadoIntegridad) {
        String sql = "INSERT INTO evidencia_eventos " +
                     "(fuente, timestamp_evento, actor_id, ubicacion, tipo_evento, valor_numerico, payload_crudo, estado_integridad) " +
                     "VALUES (?, NOW(), ?, ?, ?, ?, ?, ?)";

        try (Connection conn = getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setString(1, fuente);
            pstmt.setString(2, actorId);
            pstmt.setString(3, ubicacion);
            pstmt.setString(4, tipoEvento);
            if (valorNumerico != null) {
                pstmt.setDouble(5, valorNumerico);
            } else {
                pstmt.setNull(5, Types.DOUBLE);
            }
            pstmt.setString(6, payloadCrudo);
            pstmt.setString(7, estadoIntegridad);

            pstmt.executeUpdate();
        } catch (SQLException e) {
            System.err.println("[DB-ERROR] Fallo al insertar evento: " + e.getMessage());
        }
    }

    public static List<String> consultarLineaTiempoAislada(String investigador, String pregunta) {
        List<String> resultados = new ArrayList<>();
        String sqlConsulta = "SELECT id_evento, timestamp_evento, actor_id_efectivo, ubicacion, tipo_evento, estado_integridad " +
                             "FROM vista_evidencia_actual ORDER BY timestamp_evento ASC";

        try (Connection conn = getConnection()) {
           
            conn.setAutoCommit(false);
            conn.setTransactionIsolation(Connection.TRANSACTION_REPEATABLE_READ);
            Instant snapshotCorte = Instant.now();

            try (Statement stmt = conn.createStatement();
                 ResultSet rs = stmt.executeQuery(sqlConsulta)) {

                while (rs.next()) {
                    String fila = String.format("#%d | %s | Actor: %s | Lugar: %s | %s [%s]",
                            rs.getLong("id_evento"),
                            rs.getTimestamp("timestamp_evento"),
                            rs.getString("actor_id_efectivo"),
                            rs.getString("ubicacion"),
                            rs.getString("tipo_evento"),
                            rs.getString("estado_integridad"));
                    resultados.add(fila);
                }
            }

            registrarAuditoria(conn, investigador, pregunta, snapshotCorte, resultados.size());
            conn.commit();

        } catch (SQLException e) {
            System.err.println("[DB-ERROR] Fallo en consulta aislada: " + e.getMessage());
        }
        return resultados;
    }

    private static void registrarAuditoria(Connection conn, String investigador, String pregunta,
                                           Instant snapshot, int totalFilas) throws SQLException {
        String sqlAudit = "INSERT INTO auditoria_consultas (investigador, pregunta, snapshot_corte, respuesta_json) " +
                          "VALUES (?, ?, ?, ?::jsonb)";
        try (PreparedStatement pstmt = conn.prepareStatement(sqlAudit)) {
            pstmt.setString(1, investigador);
            pstmt.setString(2, pregunta);
            pstmt.setTimestamp(3, Timestamp.from(snapshot));
            pstmt.setString(4, "{\"eventos_evaluados\": " + totalFilas + ", \"estado\": \"COMPLETADO\"}");
            pstmt.executeUpdate();
        }
    }

    public static void registrarCorreccion(long idEventoOriginal, String campo, String valorNuevo,
                                           String investigador, String justificacion) {
        String sqlVersion = "SELECT COALESCE(MAX(version), 0) + 1 FROM correcciones_evidencia " +
                            "WHERE id_evento_original = ? AND campo_corregido = ?";
        String sqlInsert = "INSERT INTO correcciones_evidencia " +
                           "(id_evento_original, version, campo_corregido, valor_nuevo, investigador, justificacion) " +
                           "VALUES (?, ?, ?, ?, ?, ?)";

        try (Connection conn = getConnection()) {
            int siguienteVersion = 1;
            try (PreparedStatement psVer = conn.prepareStatement(sqlVersion)) {
                psVer.setLong(1, idEventoOriginal);
                psVer.setString(2, campo);
                ResultSet rs = psVer.executeQuery();
                if (rs.next()) siguienteVersion = rs.getInt(1);
            }

            try (PreparedStatement psIns = conn.prepareStatement(sqlInsert)) {
                psIns.setLong(1, idEventoOriginal);
                psIns.setInt(2, siguienteVersion);
                psIns.setString(3, campo);
                psIns.setString(4, valorNuevo);
                psIns.setString(5, investigador);
                psIns.setString(6, justificacion);
                psIns.executeUpdate();
                System.out.println("[CUSTODIA] Correccion v" + siguienteVersion + " registrada para evento #" + idEventoOriginal);
            }
        } catch (SQLException e) {
            System.err.println("[DB-ERROR] Error registrando correccion: " + e.getMessage());
        }
    }
}