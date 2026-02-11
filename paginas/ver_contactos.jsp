<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\ver_contactos.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
// Método auxiliar para escapar caracteres especiais HTML (semelhante ao `htmlspecialchars` em PHP)
private String htmlspecialchars(String text) {
    if (text == null || text.isEmpty()) {
        return "";
    }
    StringBuilder sb = new StringBuilder(text.length());
    for (int i = 0; i < text.length(); i++) {
        char c = text.charAt(i);
        switch (c) {
            case '<':
                sb.append("&lt;"); // Substitui < por &lt;
                break;
            case '>':
                sb.append("&gt;"); // Substitui > por &gt;
                break;
            case '&':
                sb.append("&amp;"); // Substitui & por &amp;
                break;
            case '"':
                sb.append("&quot;"); // Substitui " por &quot;
                break;
            case '\'':
                sb.append("&#039;"); // Substitui ' por &#039;
                break;
            default:
                sb.append(c); // Mantém o caractere original
        }
    }
    return sb.toString(); // Devolve a string tratada
}

// Método auxiliar que simula o `nl2br` do PHP (converte quebras de linha em <br>)
private String nl2br(String text) {
    if (text == null || text.isEmpty()) {
        return "";
    }
    return text.replace("\n", "<br>"); // Substitui \n por <br>
}
%>

<%
    // Declaração de objetos para executar queries e armazenar resultados
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Apenas administradores (tipo_utilizador == 3) podem aceder
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Redireciona para login se não for admin
        return; // Interrompe execução da página
    }

    try {
        //Class.forName("com.mysql.cj.jdbc.Driver");
        //conn = DriverManager.getConnection(host + dbname, user, pass);

        // Processa pedido de apagar contacto (caso o formulário tenha sido submetido por POST)
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("apagar_contacto") != null && request.getParameter("id_contacto") != null) {
            try {
                // Tenta converter o ID recebido para inteiro
                int id_contacto = Integer.parseInt(request.getParameter("id_contacto"));

                // Cria a query de eliminação
                String deleteSql = "DELETE FROM contacto WHERE id_contacto = ?";
                stmt = conn.prepareStatement(deleteSql);
                stmt.setInt(1, id_contacto);
                stmt.executeUpdate(); // Executa a eliminação

                // Redireciona após eliminar para evitar reenvio do formulário
                response.sendRedirect("ver_contactos.jsp");
                return; // Interrompe execução para evitar duplicação
            } catch (NumberFormatException e) {
                // Se o ID não for válido (ex: não for número), mostra erro no servidor
                System.err.println("Invalid contact ID: " + request.getParameter("id_contacto"));
            }
        }

        // Busca todos os contactos ordenados pela data de envio (mais recentes primeiro)
        String sql = "SELECT id_contacto, nome, email_contacto, mensagem, data_envio FROM contacto ORDER BY data_envio DESC";
        stmt = conn.prepareStatement(sql);
        rs = stmt.executeQuery(); // Executa a consulta e armazena os resultados

%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Visualizar Contactos</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="ver_contactos.css"> <%-- Ensure this CSS file exists or embed styles --%>
</head>

<body>

    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="menu_admin.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <main class="container my-5">
        <h2 class="mb-4">Contactos Recebidos</h2>
        <div class="table-responsive">
            <table class="table table-bordered table-striped">
                <thead class="table-primary">
                    <tr>
                        <th>ID</th>
                        <th>Nome</th>
                        <th>Email</th>
                        <th>Data de Envio</th>
                        <th>Mensagem</th>
                        <th>Ações</th>
                    </tr>
                </thead>
                <tbody>
                    <% boolean hasContacts = false; %>
                    <% if (rs.isBeforeFirst()) { // Check if ResultSet has any rows %>
                        <% hasContacts = true; %>
                        <% while(rs.next()) { %>
                            <tr>
                                <td><%= htmlspecialchars(String.valueOf(rs.getInt("id_contacto"))) %></td>
                                <td><%= htmlspecialchars(rs.getString("nome")) %></td>
                                <td><%= htmlspecialchars(rs.getString("email_contacto")) %></td>
                                <td><%= htmlspecialchars(String.valueOf(rs.getTimestamp("data_envio"))) %></td>
                                <td><%= nl2br(htmlspecialchars(rs.getString("mensagem"))) %></td>
                                <td>
                                    <form method="post" action="ver_contactos.jsp" style="display:inline;" onsubmit="return confirm('Tem a certeza que deseja apagar este contacto?');">
                                        <input type="hidden" name="id_contacto" value="<%= rs.getInt("id_contacto") %>">
                                        <button type="submit" name="apagar_contacto" class="btn btn-danger btn-sm">Apagar</button>
                                    </form>
                                </td>
                            </tr>
                        <% } %>
                    <% } %>
                    <% if (!hasContacts) { %>
                        <tr>
                            <td colspan="6" class="text-center">Nenhum contacto encontrado.</td>
                        </tr>
                    <% } %>
                </tbody>
            </table>
        </div>
    </main>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>
</body>

<%
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor ao carregar contactos.</div>");
    } finally {
        // Close resources in a finally block
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>
</html>