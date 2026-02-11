<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\rotas_cliente.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.HashMap" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
// Método auxiliar para escapar caracteres especiais em HTML
private String htmlspecialchars(String text) {
    if (text == null || text.isEmpty()) {
        return ""; // Se for nulo ou vazio, retorna string vazia
    }
    StringBuilder sb = new StringBuilder(text.length());
    for (int i = 0; i < text.length(); i++) {
        char c = text.charAt(i);
        switch (c) {
            case '<': sb.append("&lt;"); break;         // Substitui < por &lt;
            case '>': sb.append("&gt;"); break;         // Substitui > por &gt;
            case '&': sb.append("&amp;"); break;        // Substitui & por &amp;
            case '"': sb.append("&quot;"); break;       // Substitui " por &quot;
            case '\'': sb.append("&#039;"); break;      // Substitui ' por &#039;
            default: sb.append(c);                      // Qualquer outro carácter mantém-se
        }
    }
    return sb.toString(); // Devolve a string escapada
}

// Método auxiliar para codificar texto numa URL (como urlencode em PHP)
private String urlencode(String text) {
    try {
        return java.net.URLEncoder.encode(text, "UTF-8"); // Codifica em UTF-8
    } catch (java.io.UnsupportedEncodingException e) {
        return text;
    }
}
%>

<%
    // Declaração de objetos para acesso à base de dados
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Apenas permite acesso a clientes (tipo_utilizador == 1)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(1)) {
        response.sendRedirect("login.jsp"); // Redireciona para login se não for cliente
        return; // Impede execução do restante código
    }

    // Inicializa os parâmetros de pesquisa
    String origem = request.getParameter("origem") != null ? request.getParameter("origem").trim() : "";
    String destino = request.getParameter("destino") != null ? request.getParameter("destino").trim() : "";

    // Mapa com as colunas permitidas para ordenação (para evitar SQL Injection)
    HashMap<String, String> colunasPermitidas = new HashMap<>();
    colunasPermitidas.put("id_rota", "r.id_rota");
    colunasPermitidas.put("local_origem", "r.local_origem");
    colunasPermitidas.put("local_destino", "r.local_destino");
    colunasPermitidas.put("id_autocarro", "r.id_autocarro");
    colunasPermitidas.put("preco", "v.preco");
    colunasPermitidas.put("horario", "v.horario");

    // Verifica se a coluna passada como parâmetro é válida
    String coluna = request.getParameter("coluna") != null && colunasPermitidas.containsKey(request.getParameter("coluna")) ? request.getParameter("coluna") : "id_rota";

    // Verifica se a ordem é "desc", caso contrário, usa "asc"
    String ordem = request.getParameter("ordem") != null && request.getParameter("ordem").equals("desc") ? "desc" : "asc";

    // Obtém o nome da coluna SQL real a usar (seguro pois já validado)
    String coluna_sql = colunasPermitidas.get(coluna);

    // Define a nova ordem (para alternar entre ascendente e descendente nos links)
    String nova_ordem = ordem.equals("asc") ? "desc" : "asc";

    try {
        // Consulta SQL para obter rotas e viagens com filtros de origem e destino
        String query = "SELECT r.id_rota, r.local_origem, r.id_autocarro, r.local_destino, v.horario, v.preco " +
                       "FROM rota r " +
                       "JOIN viagens v ON r.id_rota = v.id_rota " +
                       "WHERE (r.local_origem LIKE ? OR ? = '') AND (r.local_destino LIKE ? OR ? = '') " +
                       "ORDER BY " + coluna_sql + " " + ordem;

        stmt = conn.prepareStatement(query);

        // Preenche os parâmetros da consulta com os dados introduzidos pelo utilizador
        String search_origem = "%" + origem + "%";  // Usa % para o LIKE (pesquisa parcial)
        String search_destino = "%" + destino + "%";
        stmt.setString(1, search_origem);  // LIKE origem
        stmt.setString(2, origem);         // OR origem = ''
        stmt.setString(3, search_destino); // LIKE destino
        stmt.setString(4, destino);        // OR destino = ''

        // Executa a consulta
        rs = stmt.executeQuery();
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Rotas</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="rotas_cliente.css"> <%-- Ensure this CSS file exists or embed styles --%>
    <link rel="stylesheet" href="https://cdn.datatables.net/1.13.4/css/jquery.dataTables.min.css">
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="menu_cliente.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <h2 class="mb-4">Rotas e Horários Disponíveis</h2>
        <form method="get" class="mb-4">
            <div class="row">
                <div class="col-md-5">
                    <input type="text" name="origem" class="form-control" placeholder="Origem" value="<%= htmlspecialchars(origem) %>">
                </div>
                <div class="col-md-5">
                    <input type="text" name="destino" class="form-control" placeholder="Destino" value="<%= htmlspecialchars(destino) %>">
                </div>
                <div class="col-md-2">
                    <button type="submit" class="btn btn-primary w-100">Pesquisar</button>
                </div>
            </div>
        </form>
        <table class="table table-striped table-bordered">
            <thead class="table-primary">
                <tr>
                    <th>
                        <a href="?coluna=id_rota&ordem=<%= nova_ordem %>&origem=<%= urlencode(origem) %>&destino=<%= urlencode(destino) %>">
                            Nº Rota<%= coluna.equals("id_rota") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                        </a>
                    </th>
                    <th>
                        <a href="?coluna=local_origem&ordem=<%= nova_ordem %>&origem=<%= urlencode(origem) %>&destino=<%= urlencode(destino) %>">
                            Local de Origem<%= coluna.equals("local_origem") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                        </a>
                    </th>
                    <th>
                        <a href="?coluna=local_destino&ordem=<%= nova_ordem %>&origem=<%= urlencode(origem) %>&destino=<%= urlencode(destino) %>">
                            Local de Destino<%= coluna.equals("local_destino") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                        </a>
                    </th>
                    <th>
                        <a href="?coluna=id_autocarro&ordem=<%= nova_ordem %>&origem=<%= urlencode(origem) %>&destino=<%= urlencode(destino) %>">
                            Nº Autocarro<%= coluna.equals("id_autocarro") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                        </a>
                    </th>
                    <th>
                        <a href="?coluna=preco&ordem=<%= nova_ordem %>&origem=<%= urlencode(origem) %>&destino=<%= urlencode(destino) %>">
                            Preço (€)<%= coluna.equals("preco") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                        </a>
                    </th>
                    <th>
                        <a href="?coluna=horario&ordem=<%= nova_ordem %>&origem=<%= urlencode(origem) %>&destino=<%= urlencode(destino) %>">
                            Horário<%= coluna.equals("horario") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                        </a>
                    </th>
                </tr>
            </thead>
            <tbody>
                <% if (rs.isBeforeFirst()) { // Check if ResultSet has any rows %>
                    <% while (rs.next()) { %>
                        <tr>
                            <td><%= htmlspecialchars(rs.getString("id_rota")) %></td>
                            <td><%= htmlspecialchars(rs.getString("local_origem")) %></td>
                            <td><%= htmlspecialchars(rs.getString("local_destino")) %></td>
                            <td><%= htmlspecialchars(rs.getString("id_autocarro")) %></td>
                            <td><%= htmlspecialchars(String.format("%.2f", rs.getDouble("preco"))) %></td>
                            <td><%= htmlspecialchars(rs.getString("horario")) %></td>
                        </tr>
                    <% } %>
                <% } else { %>
                    <tr>
                        <td colspan="6" class="text-center">Nenhuma rota encontrada.</td>
                    </tr>
                <% } %>
            </tbody>
        </table>
    </div>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
</body>

<%
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor ao carregar rotas.</div>");
    } finally {
        // Close resources in a finally block
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
<%-- <script src="https://cdn.datatables.net/1.13.4/js/jquery.dataTables.min.js"></script>
<script>
    $(document).ready(function() {
        $('.table').DataTable({
            "paging": true,      // Enable pagination
            "searching": false,  // Disable default search bar (since we have custom search)
            "info": true,        // Show "Showing X to Y of Z entries"
            "ordering": false    // Disable default DataTable sorting (we implement custom sorting via URL parameters)
        });
    });
</script> --%>
<script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>

</html>