<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\visualizar_bilhetes_cliente.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.LinkedHashMap" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para fazer escape de caracteres especiais em HTML
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return ""; // Se texto for nulo ou vazio, retorna string vazia
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;"); // Substitui '<' por entidade HTML &lt;
                    break;
                case '>':
                    sb.append("&gt;"); // Substitui '>' por entidade HTML &gt;
                    break;
                case '&':
                    sb.append("&amp;"); // Substitui '&' por entidade HTML &amp;
                    break;
                case '"':
                    sb.append("&quot;"); // Substitui aspas duplas por &quot;
                    break;
                case '\'':
                    sb.append("&#039;"); // Substitui aspas simples por &#039;
                    break;
                default:
                    sb.append(c); // Mantém o caractere original
            }
        }
        return sb.toString(); // Retorna o texto escapado para uso seguro em HTML
    }

    // Método auxiliar para gerar links de ordenação para as colunas da tabela
    private String generateSortLink(String col, String label, String currentOrderCol, String currentDirection) {
        // Alterna direção da ordenação: se já estiver ascendente na coluna, muda para descendente, e vice-versa
        String newDirection = (currentOrderCol.equals(col) && currentDirection.equals("asc")) ? "desc" : "asc";
        String arrow = "";
        if (currentOrderCol.equals(col)) {
            // Adiciona uma seta para cima ou para baixo conforme a direção atual
            arrow = currentDirection.equals("asc") ? " &#9650;" : " &#9660;"; // ▲ para asc, ▼ para desc
        }
        // Retorna o link HTML com os parâmetros da coluna e direção para o GET
        return "<a href=\"?ordenar=" + col + "&direcao=" + newDirection + "\">" + label + arrow + "</a>";
    }
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Só permite acesso se o utilizador estiver autenticado e for do tipo cliente (tipo_utilizador == 1)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(1)) {
        response.sendRedirect("login.jsp"); // Redireciona para a página de login se não for cliente ou não estiver autenticado
        return; // Interrompe a execução da página para evitar acesso não autorizado
    }

    // Obtém o ID do utilizador a partir da sessão para filtrar os bilhetes do cliente
    int id_utilizador = (Integer) session.getAttribute("id_utilizador");

    // Define as colunas permitidas para ordenação com a respetiva referência na tabela SQL
    LinkedHashMap<String, String> colunas = new LinkedHashMap<>();
    colunas.put("id_bilhete", "b.id_bilhete"); // ID do bilhete
    colunas.put("local_origem", "r.local_origem"); // Local de origem da rota
    colunas.put("local_destino", "r.local_destino"); // Local de destino da rota
    colunas.put("data_bilhete", "b.data_bilhete"); // Data do bilhete
    colunas.put("hora_viagem", "b.hora_viagem"); // Hora da viagem

    // Obtém a coluna para ordenação a partir do parâmetro GET "ordenar"
    // Se não existir ou não for válida, define o padrão como "id_bilhete"
    String ordenar = request.getParameter("ordenar");
    if (ordenar == null || !colunas.containsKey(ordenar)) {
        ordenar = "id_bilhete"; // Coluna padrão para ordenação
    }

    // Obtém a direção da ordenação a partir do parâmetro GET "direcao"
    // Se não existir ou for inválido, define o padrão como "ASC"
    String direcao = request.getParameter("direcao");
    if (direcao == null || (!direcao.equals("asc") && !direcao.equals("desc"))) {
        direcao = "ASC"; // Direção padrão ascendente
    }

    // Converte para a coluna SQL e direção já validados para construção da query
    String ordenar_sql = colunas.get(ordenar);
    String direcao_sql = direcao.toUpperCase(); // Para garantir que fica em maiúsculas (ASC ou DESC)

    try {
        // Query SQL para obter os bilhetes do cliente, juntando a tabela de rotas para mostrar locais
        // Ordena conforme a coluna e direção escolhidas pelo utilizador
        String sql = "SELECT b.id_bilhete, b.data_bilhete, b.hora_viagem, r.local_origem, r.local_destino " +
                     "FROM bilhete b " +
                     "JOIN rota r ON b.rota = r.id_rota " +
                     "WHERE b.cliente = ? " +
                     "ORDER BY " + ordenar_sql + " " + direcao_sql;

        // Preparar a declaração SQL para evitar injeção SQL
        stmt = conn.prepareStatement(sql);
        stmt.setInt(1, id_utilizador); // Define o parâmetro para o ID do cliente na query

        // Executar a query e obter os resultados
        rs = stmt.executeQuery();
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Visualizar Bilhetes</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="visualizar_bilhetes_cliente.css"> <%-- Ensure this CSS file exists or embed styles --%>
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="bilhetes_cliente.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <h2 class="mb-4">Histórico de Bilhetes</h2>
        <div class="table-responsive">
            <table class="table table-bordered table-striped">
                <thead class="table-primary">
                    <tr>
                        <th><%= generateSortLink("id_bilhete", "Número do Bilhete", ordenar, direcao) %></th>
                        <th>
                            <%= generateSortLink("local_origem", "Origem", ordenar, direcao) %> -
                            <%= generateSortLink("local_destino", "Destino", ordenar, direcao) %>
                        </th>
                        <th><%= generateSortLink("data_bilhete", "Data do Bilhete", ordenar, direcao) %></th>
                        <th><%= generateSortLink("hora_viagem", "Hora da Viagem", ordenar, direcao) %></th>
                    </tr>
                </thead>
                <tbody>
                    <% if (rs.isBeforeFirst()) { // Check if ResultSet has any rows %>
                        <% while (rs.next()) { %>
                            <tr>
                                <td><%= htmlspecialchars(String.valueOf(rs.getInt("id_bilhete"))) %></td>
                                <td><%= htmlspecialchars(rs.getString("local_origem") + " - " + rs.getString("local_destino")) %></td>
                                <td><%= htmlspecialchars(rs.getDate("data_bilhete").toString()) %></td>
                                <td><%= htmlspecialchars(rs.getTime("hora_viagem").toString()) %></td>
                            </tr>
                        <% } %>
                    <% } else { %>
                        <tr>
                            <td colspan="4" class="text-center text-danger">Nenhum bilhete encontrado.</td>
                        </tr>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-4">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <%-- <script src="script.js"></script> --%> <%-- Include if you have a custom script.js --%>
</body>

<%
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor ao carregar bilhetes: " + e.getMessage() + "</div>");
    } finally {
        // Close JDBC resources in a finally block
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>
</html>