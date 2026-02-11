<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\menu_admin.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres HTML, equivalente à função htmlspecialchars do PHP
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return ""; // Se o texto for nulo ou vazio, retorna string vazia
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;");  // Substitui '<' por &lt;
                    break;
                case '>':
                    sb.append("&gt;");  // Substitui '>' por &gt;
                    break;
                case '&':
                    sb.append("&amp;"); // Substitui '&' por &amp;
                    break;
                case '"':
                    sb.append("&quot;"); // Substitui '"' por &quot;
                    break;
                case '\'':
                    sb.append("&#039;"); // Substitui apóstrofo por &#039; (ou &apos; para HTML5)
                    break;
                default:
                    sb.append(c); // Caracter normal, acrescenta diretamente
            }
        }
        return sb.toString(); // Retorna o texto já escapado
    }
%>

<%
    PreparedStatement stmt = null; // PreparedStatement para executar queries parametrizadas
    ResultSet rs = null;           // ResultSet para guardar resultados das queries

    // Garantir que o utilizador está autenticado e é administrador (tipo_utilizador == 3)
    if (session.getAttribute("id_utilizador") == null || 
        session.getAttribute("tipo_utilizador") == null || 
        !session.getAttribute("tipo_utilizador").equals(3)) {
        
        response.sendRedirect("login.jsp"); // Redireciona para login
        return; // Interrompe a execução do resto da página
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Menu Administrador</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="login.css"> <%-- Ensure this CSS file exists or embed styles --%>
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
            box-shadow: 0 2px 8px rgba(0, 0, 0, 0.07);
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
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="gerir_rotas.jsp">Rotas</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="gerir_horarios.jsp">Horários</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="gerir_utilizadores_admin.jsp">Utilizadores</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="editar_carteira.jsp">Carteiras</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="alertas.jsp">Alertas</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="valida_registo.jsp">Registos</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="autocarros.jsp">Autocarros</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="ver_contactos.jsp">Contactos</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="meu_perfil_admin.jsp">Meu Perfil</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="logout.jsp">Logout</a></li>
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

        }  catch (SQLException e) {
            System.err.println("Database error: " + e.getMessage());
            // Optionally, display a user-friendly error message
            // out.println("<div class='container mt-3 alert alert-danger'>Erro ao carregar alertas: falha na conexão ou consulta à base de dados.</div>");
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