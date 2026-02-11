<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\ver_operacoes.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.LinkedHashMap" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar que faz escape de caracteres especiais para HTML
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return ""; // Retorna string vazia se o texto for nulo ou vazio
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;"); // Substitui '<' por &lt;
                    break;
                case '>':
                    sb.append("&gt;"); // Substitui '>' por &gt;
                    break;
                case '&':
                    sb.append("&amp;"); // Substitui '&' por &amp;
                    break;
                case '"':
                    sb.append("&quot;"); // Substitui aspas duplas por &quot;
                    break;
                case '\'':
                    sb.append("&#039;"); // Substitui aspas simples por &#039;
                    break;
                default:
                    sb.append(c); // Mantém o carácter original se não for especial
            }
        }
        return sb.toString(); // Retorna o texto escapado para evitar XSS
    }
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Apenas permite acesso se o utilizador estiver autenticado e for do tipo cliente (tipo_utilizador == 1)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(1)) {
        response.sendRedirect("login.jsp"); // Redireciona para login se não for cliente ou não estiver autenticado
        return; // Termina a execução para evitar acesso indevido
    }

    // Obtém o ID do utilizador da sessão para filtrar os movimentos deste cliente
    int id_utilizador = (Integer) session.getAttribute("id_utilizador");

    // Definição das colunas permitidas para ordenação (LinkedHashMap mantém a ordem inserida)
    LinkedHashMap<String, String> colunas_permitidas = new LinkedHashMap<>();
    colunas_permitidas.put("valor", "valor");
    colunas_permitidas.put("tipo_movimento", "tipo_movimento");
    colunas_permitidas.put("data_movimento", "data_movimento");

    // Recebe o parâmetro da coluna para ordenar, valida se está na lista permitida
    String coluna = request.getParameter("coluna");
    if (coluna == null || !colunas_permitidas.containsKey(coluna)) {
        coluna = "data_movimento"; // Valor padrão caso o parâmetro seja inválido ou ausente
    }

    // Recebe a ordem da ordenação (ascendente ou descendente), valida o valor
    String ordem = request.getParameter("ordem");
    if (ordem == null || (!ordem.equals("asc") && !ordem.equals("desc"))) {
        ordem = "desc"; // Valor padrão (descendente) caso parâmetro inválido ou ausente
    }

    // Obtem o nome da coluna na base de dados para construir a query
    String coluna_sql = colunas_permitidas.get(coluna);

    // Determina a nova ordem que será usada no link de ordenação (inverte o valor atual)
    String nova_ordem = ordem.equals("asc") ? "desc" : "asc";

    try {
        // Prepara a query SQL para obter os movimentos do utilizador
        // Pesquisa movimentos onde a carteira origem ou destino seja o id do utilizador
        // Ordena pelo critério escolhido (coluna_sql) e direção (ordem)
        String sql = "SELECT valor, tipo_movimento, data_movimento FROM movimento WHERE carteira_origem = ? OR carteira_destino = ? ORDER BY " + coluna_sql + " " + ordem;
        stmt = conn.prepareStatement(sql);
        stmt.setInt(1, id_utilizador); // Define o primeiro parâmetro da query (carteira_origem)
        stmt.setInt(2, id_utilizador); // Define o segundo parâmetro da query (carteira_destino)
        rs = stmt.executeQuery(); // Executa a query e guarda o resultado no ResultSet
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Ver Operações</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="fazer_operacao.css"> <%-- Ensure this CSS file exists or embed styles --%>
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="carteira_cliente.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <h2 class="mb-4">Histórico de Movimentos</h2>
        <div class="table-responsive">
            <table class="table table-bordered table-striped">
                <thead class="table-primary">
                    <tr>
                        <th>
                            <a href="?coluna=valor&ordem=<%= nova_ordem %>">
                                Valor (€)<%= coluna.equals("valor") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                            </a>
                        </th>
                        <th>
                            <a href="?coluna=tipo_movimento&ordem=<%= nova_ordem %>">
                                Tipo de Movimento<%= coluna.equals("tipo_movimento") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                            </a>
                        </th>
                        <th>
                            <a href="?coluna=data_movimento&ordem=<%= nova_ordem %>">
                                Data do Movimento<%= coluna.equals("data_movimento") ? (ordem.equals("asc") ? " ▲" : " ▼") : "" %>
                            </a>
                        </th>
                    </tr>
                </thead>
                <tbody>
                    <% if (rs.isBeforeFirst()) { // Check if ResultSet has any rows %>
                        <% while (rs.next()) { %>
                            <tr>
                                <td><%= String.format("%.2f", rs.getDouble("valor")) %></td>
                                <td><%= htmlspecialchars(rs.getString("tipo_movimento")) %></td>
                                <td><%= htmlspecialchars(rs.getTimestamp("data_movimento").toString()) %></td>
                            </tr>
                        <% } %>
                    <% } else { %>
                        <tr>
                            <td colspan="3" class="text-center">Nenhum movimento encontrado.</td>
                        </tr>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <footer class="bg-primary text-white text-center py-3" style = "position: relative; margin-top: 20px; bottom: 0;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>
</body>

<%
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor ao carregar movimentos: " + e.getMessage() + "</div>");
    } finally {
        // Close JDBC resources in a finally block
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>
</html>