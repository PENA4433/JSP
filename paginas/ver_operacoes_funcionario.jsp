<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\ver_operacoes_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
// Método auxiliar que escapa caracteres especiais HTML (semelhante ao `htmlspecialchars` em PHP)
private String htmlspecialchars(String text) {
    if (text == null || text.isEmpty()) {
        return "";
    }
    StringBuilder sb = new StringBuilder(text.length());
    for (int i = 0; i < text.length(); i++) {
        char c = text.charAt(i);
        switch (c) {
            case '<': sb.append("&lt;"); break;   // Substitui < por &lt;
            case '>': sb.append("&gt;"); break;   // Substitui > por &gt;
            case '&': sb.append("&amp;"); break;  // Substitui & por &amp;
            case '"': sb.append("&quot;"); break; // Substitui " por &quot;
            case '\'': sb.append("&#039;"); break; // Substitui ' por &#039;
            default: sb.append(c);                // Mantém o carácter original
        }
    }
    return sb.toString(); // Retorna o texto escapado
}

// Método auxiliar que gera links de ordenação (semelhante à função PHP link_ordenar)
private String generateSortLink(String col, String label, String currentOrderCol, String currentDirection, String userName) {
    // Determina a nova direção de ordenação (alterna entre ASC e DESC)
    String newDirection = (currentOrderCol.equals(col) && currentDirection.equals("ASC")) ? "DESC" : "ASC";
    String arrow = ""; // Seta a mostrar ordenação atual
    if (currentOrderCol.equals(col)) {
        arrow = currentDirection.equals("ASC") ? " ▲" : " ▼";
    }
    try {
        // Gera o link com parâmetros de ordenação e nome do utilizador codificados em URL
        return "<a href=\"?ordenar=" + URLEncoder.encode(col, "UTF-8") +
               "&direcao=" + URLEncoder.encode(newDirection, "UTF-8") +
               "&nome_utilizador=" + URLEncoder.encode(userName, "UTF-8") + "\">" +
               label + arrow + "</a>";
    } catch (java.io.UnsupportedEncodingException e) {
        return label + arrow; // Fallback se houver erro na codificação
    }
}

// Classe interna para representar um movimento (movimentação de dinheiro)
public static class Movement {
    private double valor;
    private String tipo_movimento;
    private Timestamp data_movimento;

    // Construtor
    public Movement(double valor, String tipo_movimento, Timestamp data_movimento) {
        this.valor = valor;
        this.tipo_movimento = tipo_movimento;
        this.data_movimento = data_movimento;
    }

    // Getters para aceder aos campos da classe
    public double getValor() { return valor; }
    public String getTipo_movimento() { return tipo_movimento; }
    public Timestamp getData_movimento() { return data_movimento; }
}
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Verifica se o utilizador tem sessão iniciada e se é funcionário (tipo 2)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(2)) {
        response.sendRedirect("login.jsp"); // Redireciona para o login se não for funcionário
        return;
    }

    // Lista onde serão guardados os movimentos encontrados
    List<Movement> movimentos = new ArrayList<>();

    // Variáveis auxiliares
    String nome_utilizador = "";
    Integer id_utilizador = null;
    boolean userFound = true; // Flag para indicar se o utilizador foi encontrado

    // Colunas permitidas para ordenação
    HashMap<String, String> colunas = new HashMap<>();
    colunas.put("valor", "valor");
    colunas.put("tipo_movimento", "tipo_movimento");
    colunas.put("data_movimento", "data_movimento");

    // Determina a coluna e direção de ordenação com base nos parâmetros recebidos
    String ordenar = request.getParameter("ordenar") != null && colunas.containsKey(request.getParameter("ordenar")) ? request.getParameter("ordenar") : "data_movimento";
    String direcao = request.getParameter("direcao") != null && request.getParameter("direcao").equalsIgnoreCase("ASC") ? "ASC" : "DESC";

    // Prepara os valores para usar na query SQL
    String ordenar_sql = colunas.get(ordenar);
    String direcao_sql = direcao;

    try {
        // Verifica se foi feita uma pesquisa por POST
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("procurar_utilizador") != null) {
            nome_utilizador = request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador").trim() : "";
            
            // Guarda o nome pesquisado na sessão para persistência na navegação
            session.setAttribute("search_nome_utilizador", nome_utilizador);

            // Redireciona para GET para evitar ressubmissões ao ordenar
            response.sendRedirect("ver_operacoes_funcionario.jsp?nome_utilizador=" + URLEncoder.encode(nome_utilizador, "UTF-8") + "&ordenar=" + URLEncoder.encode(ordenar, "UTF-8") + "&direcao=" + URLEncoder.encode(direcao, "UTF-8"));
            return;

        } else if (request.getParameter("nome_utilizador") != null) {
            // Caso venha por GET, usa o parâmetro
            nome_utilizador = request.getParameter("nome_utilizador").trim();

        } else if (session.getAttribute("search_nome_utilizador") != null) {
            // Usa valor guardado na sessão
            nome_utilizador = (String) session.getAttribute("search_nome_utilizador");
        }

        // Se foi especificado um nome de utilizador
        if (!nome_utilizador.isEmpty()) {
            // Obtém o ID do utilizador com base no nome
            String sql_get_id = "SELECT id_utilizador FROM utilizador WHERE nome_utilizador = ?";
            stmt = conn.prepareStatement(sql_get_id);
            stmt.setString(1, nome_utilizador);
            rs = stmt.executeQuery();

            if (rs.next()) {
                id_utilizador = rs.getInt("id_utilizador"); // Guarda o ID
            } else {
                userFound = false; // Utilizador não encontrado
                session.removeAttribute("search_nome_utilizador"); // Limpa da sessão
            }
            rs.close();
            stmt.close();

            // Se foi encontrado um ID válido
            if (id_utilizador != null) {
                // Obtém os movimentos associados ao utilizador (como origem ou destino)
                String sql_movimentos = "SELECT valor, tipo_movimento, data_movimento " +
                                         "FROM movimento " +
                                         "WHERE carteira_origem = ? OR carteira_destino = ? " +
                                         "ORDER BY " + ordenar_sql + " " + direcao_sql;
                stmt = conn.prepareStatement(sql_movimentos);
                stmt.setInt(1, id_utilizador);
                stmt.setInt(2, id_utilizador);
                rs = stmt.executeQuery();

                // Guarda cada registo na lista de movimentos
                while (rs.next()) {
                    movimentos.add(new Movement(
                        rs.getDouble("valor"),
                        rs.getString("tipo_movimento"),
                        rs.getTimestamp("data_movimento")
                    ));
                }
                rs.close();
                stmt.close();
            }
        }
%>

 <!DOCTYPE html>
 <html lang="pt">

 <head>
     <meta charset="UTF-8">
     <meta name="viewport" content="width=device-width, initial-scale=1.0">
     <title>FelixBus - Ver Operações</title>
     <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
     <link rel="stylesheet" href="ver_operacoes_funcionario.css"> <%-- Ensure this CSS file exists or embed styles --%>
 </head>

 <body>
     <header class="bg-primary text-white py-3">
         <div class="container d-flex justify-content-between align-items-center">
             <h1 class="m-0">FelixBus</h1>
             <nav class="navbar">
                 <ul class="navbar-nav d-flex flex-row align-items-center">
                     <li class="nav-item mx-2"><a class="nav-link menu-link" href="carteira_funcionario.jsp">Voltar</a></li>
                 </ul>
             </nav>
         </div>
     </header>

     <div class="container mt-4">
         <h2 class="mb-4">Procurar Movimentos de um Utilizador</h2>
         <form method="post" class="mb-4">
             <div class="mb-3">
                 <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                 <input type="text" name="nome_utilizador" id="nome_utilizador" class="form-control" value="<%= htmlspecialchars(nome_utilizador) %>" required>
             </div>
             <button type="submit" name="procurar_utilizador" class="btn btn-primary">Procurar</button>
         </form>

         <% if (!nome_utilizador.isEmpty() && !userFound) { %>
             <p class="text-danger">Nome de utilizador não encontrado.</p>
         <% } else if (!movimentos.isEmpty()) { %>
             <h3 class="mb-4">Histórico de Movimentos para: <%= htmlspecialchars(nome_utilizador) %></h3>
             <div class="table-responsive">
                 <table class="table table-bordered table-striped">
                     <thead class="table-primary">
                         <tr>
                             <th><%= generateSortLink("valor", "Valor (€)", ordenar, direcao, nome_utilizador) %></th>
                             <th><%= generateSortLink("tipo_movimento", "Tipo de Movimento", ordenar, direcao, nome_utilizador) %></th>
                             <th><%= generateSortLink("data_movimento", "Data do Movimento", ordenar, direcao, nome_utilizador) %></th>
                         </tr>
                     </thead>
                     <tbody>
                         <% for (Movement movimento : movimentos) { %>
                             <tr>
                                 <td><%= String.format("%.2f", movimento.getValor()) %></td>
                                 <td><%= htmlspecialchars(movimento.getTipo_movimento()) %></td>
                                 <td><%= htmlspecialchars(movimento.getData_movimento().toString()) %></td>
                             </tr>
                         <% } %>
                     </tbody>
                 </table>
             </div>
         <% } else if (!nome_utilizador.isEmpty() && userFound) { %>
             <p class="text-info">Nenhum movimento encontrado para o utilizador especificado.</p>
         <% } %>
     </div>

     <footer class="bg-primary text-white text-center py-3">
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