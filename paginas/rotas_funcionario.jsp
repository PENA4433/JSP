<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\rotas_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
// Método auxiliar para escapar caracteres HTML perigosos
private String htmlspecialchars(String text) {
    // Verifica se o texto é nulo ou vazio e retorna uma string vazia
    if (text == null || text.isEmpty()) {
        return "";
    }

    // Usa um StringBuilder para construir a versão escapada do texto
    StringBuilder sb = new StringBuilder(text.length());
    for (int i = 0; i < text.length(); i++) {
        char c = text.charAt(i);
        // Substitui cada carácter especial pelo respetivo código HTML
        switch (c) {
            case '<':
                sb.append("&lt;");
                break;
            case '>':
                sb.append("&gt;");
                break;
            case '&':
                sb.append("&amp;");
                break;
            case '"':
                sb.append("&quot;");
                break;
            case '\'':
                sb.append("&#039;"); // Também se pode usar &apos; em HTML5
                break;
            default:
                sb.append(c); // Caracteres normais são adicionados tal como estão
        }
    }
    // Devolve o texto escapado
    return sb.toString();
}

// Método auxiliar para gerar links de ordenação das colunas da tabela
private String generateSortLink(String col, String label, String currentOrderCol, String currentDirection, String origem, String destino) {
    // Determina a nova direção de ordenação (se já for ASC, passa para DESC, e vice-versa)
    String newDirection = (currentOrderCol.equals(col) && currentDirection.equals("ASC")) ? "DESC" : "ASC";

    // Define a seta a mostrar consoante a direção atual
    String arrow = "";
    if (currentOrderCol.equals(col)) {
        arrow = currentDirection.equals("ASC") ? " ▲" : " ▼";
    }

    try {
        // Retorna o link HTML com os parâmetros codificados em URL (para segurança)
        return "<a href=\"?ordenar=" + URLEncoder.encode(col, "UTF-8") +
               "&direcao=" + URLEncoder.encode(newDirection, "UTF-8") +
               "&origem=" + URLEncoder.encode(origem, "UTF-8") +
               "&destino=" + URLEncoder.encode(destino, "UTF-8") + "\">" +
               label + arrow + "</a>";
    } catch (java.io.UnsupportedEncodingException e) {
        // Se der erro na codificação, devolve apenas o texto e a seta
        return label + arrow;
    }
}
%>

<%
    // Declaração de variáveis para consultas SQL
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Só permite o acesso se o utilizador estiver autenticado como funcionário (tipo_utilizador == 2)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(2)) {
        // Redireciona para a página de login se o utilizador não tiver sessão válida ou não for funcionário
        response.sendRedirect("login.jsp");
        return;
    }

    // Inicialização dos parâmetros de pesquisa de origem e destino (se forem fornecidos)
    String origem = request.getParameter("origem") != null ? request.getParameter("origem").trim() : "";
    String destino = request.getParameter("destino") != null ? request.getParameter("destino").trim() : "";

    // Definição das colunas permitidas para ordenação, com respetiva correspondência para SQL
    HashMap<String, String> colunas = new HashMap<>();
    colunas.put("id_rota", "r.id_rota");
    colunas.put("local_origem", "r.local_origem");
    colunas.put("local_destino", "r.local_destino");
    colunas.put("id_autocarro", "r.id_autocarro");
    colunas.put("preco", "v.preco");
    colunas.put("horario", "v.horario");

    // Validação do parâmetro de ordenação: só aceita se estiver na lista de colunas permitidas
    String ordenar = request.getParameter("ordenar") != null && colunas.containsKey(request.getParameter("ordenar")) ? request.getParameter("ordenar") : "id_rota";

    // Validação da direção da ordenação: se for "DESC" usa DESC, caso contrário assume ASC
    String direcao = request.getParameter("direcao") != null && request.getParameter("direcao").equalsIgnoreCase("DESC") ? "DESC" : "ASC";

    // Obtenção do nome da coluna SQL e da direção com base na ordenação validada
    String ordenar_sql = colunas.get(ordenar);
    String direcao_sql = direcao;

    try {
        // Criação da query SQL com JOIN entre "rota" e "viagens", aplicação de filtros e ordenação dinâmica
        String query = "SELECT r.id_rota, r.local_origem, r.local_destino, r.id_autocarro, v.horario, v.preco " +
                       "FROM rota r " +
                       "JOIN viagens v ON r.id_rota = v.id_rota " +
                       "WHERE (r.local_origem LIKE ? OR ? = '') AND (r.local_destino LIKE ? OR ? = '') " +
                       "ORDER BY " + ordenar_sql + " " + direcao_sql;

        // Prepara a query SQL
        stmt = conn.prepareStatement(query);

        // Define os parâmetros de pesquisa com LIKE (para permitir pesquisa parcial)
        String search_origem_param = "%" + origem + "%";
        String search_destino_param = "%" + destino + "%";
        stmt.setString(1, search_origem_param); // Local de origem LIKE
        stmt.setString(2, origem);              // OU origem = ''
        stmt.setString(3, search_destino_param);// Local de destino LIKE
        stmt.setString(4, destino);             // OU destino = ''

        // Executa a consulta e guarda o resultado
        rs = stmt.executeQuery();
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Rotas</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="rotas_funcionario.css"> <%-- Ensure this CSS file exists or embed styles --%>
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="menu_funcionario.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <h2 class="mb-4">Rotas Disponíveis</h2>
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
                    <th><%= generateSortLink("id_rota", "Nº Rota", ordenar, direcao, origem, destino) %></th>
                    <th><%= generateSortLink("local_origem", "Local de Origem", ordenar, direcao, origem, destino) %></th>
                    <th><%= generateSortLink("local_destino", "Local de Destino", ordenar, direcao, origem, destino) %></th>
                    <th><%= generateSortLink("id_autocarro", "Nº Autocarro", ordenar, direcao, origem, destino) %></th>
                    <th><%= generateSortLink("preco", "Preço (€)", ordenar, direcao, origem, destino) %></th>
                    <th><%= generateSortLink("horario", "Horário", ordenar, direcao, origem, destino) %></th>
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

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

<%
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor ao carregar rotas.</div>");
    } finally {
        // Close JDBC resources in a finally block
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
 %>
 </html>