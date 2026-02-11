<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\index.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres especiais em HTML,
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            // Se o texto for nulo ou vazio, retorna string vazia para evitar erros.
            return "";
        }
        // StringBuilder para construir o texto escapado de forma eficiente.
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            // Substitui caracteres especiais por suas entidades HTML correspondentes.
            switch (c) {
                case '<':
                    sb.append("&lt;");   // Menor que
                    break;
                case '>':
                    sb.append("&gt;");   // Maior que
                    break;
                case '&':
                    sb.append("&amp;");  // E comercial
                    break;
                case '"':
                    sb.append("&quot;"); // Aspas duplas
                    break;
                case '\'':
                    sb.append("&#039;"); // Aspas simples (alternativamente &apos;)
                    break;
                default:
                    sb.append(c);        // Caracteres normais mantêm-se iguais
            }
        }
        return sb.toString(); // Retorna o texto já escapado
    }
%>

<%  
    // Declaração das variáveis usadas para preparar e executar queries SQL
    PreparedStatement stmt = null;  // Para instruções SQL parametrizadas (mais seguro)
    ResultSet rs = null;            // Para guardar o resultado de consultas SQL
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Felix Bus - Página Inicial</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="index.css"> <%-- Ensure this CSS file exists or embed its styles --%>
    <style>
        .alert-felixbus {
            background: #0d6efd;
            color: #fff;
            font-size: 1.5em;
            font-weight: bold;
            text-align: center;
            border-radius: 8px;
            margin: 20px auto;
            max-width: 700px;
            box-shadow: 0 2px 8px rgba(0,0,0,0.07);
            border: none;
            letter-spacing: 1px;
        }
    </style>
</head>

<body>

    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="inicia_sessao.jsp">Iniciar Sessão</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="contactos.jsp">Contactos</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <%
        try {
            // Load the JDBC driver
            //Class.forName("com.mysql.cj.jdbc.Driver");
            // Establish connection
            //conn = DriverManager.getConnection(host + dbname, user, pass);

            if (conn == null) {
                out.println("<div class='container mt-3 alert alert-danger'>Erro ao conectar à base de dados. Verifique as configurações.</div>");
            } else {

                // Query to fetch alerts
                String query = "SELECT mensagem FROM alertas ORDER BY data_criado DESC";
                stmt = conn.prepareStatement(query);
                rs = stmt.executeQuery();

                if (rs.next()) { // Check if there's at least one row
                    out.println("<div class=\"container mt-3\">");
                    do {
                        out.println("<div class=\"alert-felixbus\">" + htmlspecialchars(rs.getString("mensagem")) + "</div>");
                    } while (rs.next());
                    out.println("</div>");
                }
            }

        }  catch (SQLException e) {
            System.err.println("Database error: " + e.getMessage());
            // Optionally, display a user-friendly error message
            out.println("<div class='container mt-3 alert alert-danger'>Erro ao carregar alertas: falha na conexão ou consulta à base de dados.</div>");
        } finally {
            // Close resources in a finally block
            try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
            try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
            //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
        }
    %>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>

</body>

</html>