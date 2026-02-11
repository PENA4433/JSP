<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\gerir_bilhetes_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="java.time.LocalDateTime" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null; // Declaração do prepared statement para executar queries seguras
    ResultSet rs = null; // Result set para guardar resultados das queries

    String erro = ""; // String para guardar mensagens de erro que possam ocorrer
    List<Map<String, String>> bilhetes = null; // Lista para guardar dados dos bilhetes encontrados, cada bilhete é um Map
    String pesquisa_utilizador = ""; // String para guardar o nome do utilizador pesquisado

    try {
        // Apenas permite acesso se o utilizador estiver autenticado E for funcionário (tipo_utilizador == 2)
        if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(2)) {
            response.sendRedirect("login.jsp"); // Redireciona para login caso não esteja autorizado
            return; // Termina a execução do JSP aqui
        }

        // Processa o pedido de pesquisa se for método POST e o botão de pesquisa for pressionado
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("pesquisar") != null) {
            // Obtém o nome do utilizador a pesquisar e elimina espaços em branco no início/fim
            pesquisa_utilizador = request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador").trim() : "";

            if (pesquisa_utilizador.isEmpty()) {
                erro = "Por favor, insira um nome de utilizador."; // Mensagem de erro se nome estiver vazio
            } else {
                // Verifica se o utilizador existe na base de dados
                stmt = conn.prepareStatement("SELECT id_utilizador FROM utilizador WHERE nome_utilizador = ?");
                stmt.setString(1, pesquisa_utilizador);
                rs = stmt.executeQuery();

                if (!rs.next()) { // Se não encontrou nenhum utilizador com esse nome
                    erro = "Utilizador não encontrado.";
                    rs.close();
                    stmt.close();
                } else {
                    rs.close();
                    stmt.close();

                    // Inicializa a lista de bilhetes para o utilizador encontrado
                    bilhetes = new ArrayList<>();
                    // Busca os bilhetes associados ao utilizador pesquisado
                    stmt = conn.prepareStatement(
                        "SELECT b.id_bilhete, b.data_bilhete, b.hora_viagem, r.local_origem, r.local_destino " +
                        "FROM bilhete b " +
                        "JOIN rota r ON b.rota = r.id_rota " +
                        "JOIN utilizador u ON b.cliente = u.id_utilizador " +
                        "WHERE u.nome_utilizador = ?"
                    );
                    stmt.setString(1, pesquisa_utilizador);
                    rs = stmt.executeQuery();

                    // Preenche a lista bilhetes com os resultados da query
                    while (rs.next()) {
                        Map<String, String> bilhete = new HashMap<>();
                        bilhete.put("id_bilhete", String.valueOf(rs.getInt("id_bilhete")));
                        bilhete.put("data_bilhete", rs.getString("data_bilhete"));
                        bilhete.put("hora_viagem", rs.getString("hora_viagem"));
                        bilhete.put("local_origem", rs.getString("local_origem"));
                        bilhete.put("local_destino", rs.getString("local_destino"));
                        bilhetes.add(bilhete);
                    }
                    rs.close();
                    stmt.close();

                    if (bilhetes.isEmpty()) {
                        erro = "Nenhum bilhete encontrado para o utilizador."; // Mensagem se não houver bilhetes para o utilizador
                    }
                }
            }
        }

        // Processa ações de apagar ou editar bilhetes se o método for POST e os parâmetros estiverem definidos
        if ("POST".equalsIgnoreCase(request.getMethod()) && (request.getParameter("apagar") != null || request.getParameter("editar") != null)) {
            int id_bilhete_op = 0;
            try {
                id_bilhete_op = Integer.parseInt(request.getParameter("id_bilhete")); // Obtém o ID do bilhete da requisição
            } catch (NumberFormatException e) {
                erro = "ID de bilhete inválido."; // Mensagem caso o ID não seja um número válido
            }

            if (id_bilhete_op > 0) {
                if (request.getParameter("apagar") != null) {
                    // Passos para apagar bilhete:
                    // 1. Obter preço e cliente do bilhete
                    Double preco = null;
                    Integer id_cliente_ticket = null;

                    stmt = conn.prepareStatement("SELECT preco, cliente FROM bilhete WHERE id_bilhete = ?");
                    stmt.setInt(1, id_bilhete_op);
                    rs = stmt.executeQuery();
                    if (rs.next()) {
                        preco = rs.getDouble("preco");
                        id_cliente_ticket = rs.getInt("cliente");
                    }
                    rs.close();
                    stmt.close();

                    if (preco != null && id_cliente_ticket != null && preco > 0) {
                        // 2. Atualizar saldo da carteira do cliente (devolver valor do bilhete)
                        stmt = conn.prepareStatement("UPDATE carteira SET saldo = saldo + ? WHERE id_carteira = ?");
                        stmt.setDouble(1, preco);
                        stmt.setInt(2, id_cliente_ticket);
                        stmt.executeUpdate();
                        stmt.close();

                        // Atualizar saldo da carteira do administrador (diminuir valor do reembolso)
                        stmt = conn.prepareStatement("UPDATE carteira SET saldo = saldo - ? WHERE id_carteira = 3");
                        stmt.setDouble(1, preco);
                        stmt.executeUpdate();
                        stmt.close();

                        // 3. Registar o movimento financeiro de reembolso na tabela movimento
                        String tipo_movimento = "Reembolso";
                        stmt = conn.prepareStatement(
                            "INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) " +
                            "VALUES (?, ?, ?, ?, NOW())"
                        );
                        stmt.setInt(1, 3); // carteira do admin como origem
                        stmt.setInt(2, id_cliente_ticket); // carteira do cliente como destino
                        stmt.setDouble(3, preco);
                        stmt.setString(4, tipo_movimento);
                        stmt.executeUpdate();
                        stmt.close();

                        // 4. Apagar o bilhete da base de dados
                        stmt = conn.prepareStatement("DELETE FROM bilhete WHERE id_bilhete = ?");
                        stmt.setInt(1, id_bilhete_op);
                        stmt.executeUpdate();
                        stmt.close();

                        // Mostrar alerta e redirecionar para a página de gestão com o parâmetro de pesquisa
                        out.println("<script>alert('Bilhete apagado e valor devolvido com sucesso!'); window.location.href = 'gerir_bilhetes_funcionario.jsp?pesquisa_utilizador_param=" + pesquisa_utilizador + "';</script>");
                        return; // Terminar execução para evitar continuar a processar
                    } else {
                        erro = "Erro: O valor do bilhete é inválido ou cliente não encontrado.";
                    }
                } else if (request.getParameter("editar") != null) {
                    // Editar data do bilhete
                    String nova_data_str = request.getParameter("nova_data");

                    // 1. Obter a hora da viagem do bilhete
                    String hora_viagem = null;
                    stmt = conn.prepareStatement("SELECT hora_viagem FROM bilhete WHERE id_bilhete = ?");
                    stmt.setInt(1, id_bilhete_op);
                    rs = stmt.executeQuery();
                    if (rs.next()) {
                        hora_viagem = rs.getString("hora_viagem");
                    }
                    rs.close();
                    stmt.close();

                    if (hora_viagem != null && nova_data_str != null && !nova_data_str.isEmpty()) {
                        // 2. Combinar nova data e hora para verificar se é futura
                        LocalDateTime nova_data_hora = LocalDateTime.parse(nova_data_str + " " + hora_viagem, DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
                        LocalDateTime agora = LocalDateTime.now();

                        // 3. Se a nova data/hora for futura, atualiza a data do bilhete
                        if (nova_data_hora.isAfter(agora)) {
                            stmt = conn.prepareStatement("UPDATE bilhete SET data_bilhete = ? WHERE id_bilhete = ?");
                            stmt.setString(1, nova_data_str);
                            stmt.setInt(2, id_bilhete_op);
                            stmt.executeUpdate();
                            stmt.close();

                            out.println("<script>alert('Data do bilhete atualizada com sucesso!'); window.location.href = 'gerir_bilhetes_funcionario.jsp?pesquisa_utilizador_param=" + pesquisa_utilizador + "';</script>");
                            return;
                        } else {
                            erro = "Só pode alterar para uma data e hora futuras!";
                        }
                    } else {
                        erro = "Erro ao obter hora da viagem ou nova data inválida.";
                    }
                }
            }
        }

        // Se a página for carregada com o parâmetro de pesquisa, atualiza a lista de bilhetes
        if (request.getParameter("pesquisa_utilizador_param") != null) {
            pesquisa_utilizador = request.getParameter("pesquisa_utilizador_param");
            if (!pesquisa_utilizador.isEmpty()) {
                bilhetes = new ArrayList<>();
                stmt = conn.prepareStatement(
                    "SELECT b.id_bilhete, b.data_bilhete, b.hora_viagem, r.local_origem, r.local_destino " +
                    "FROM bilhete b " +
                    "JOIN rota r ON b.rota = r.id_rota " +
                    "JOIN utilizador u ON b.cliente = u.id_utilizador " +
                    "WHERE u.nome_utilizador = ?"
                );
                stmt.setString(1, pesquisa_utilizador);
                rs = stmt.executeQuery();

                while (rs.next()) {
                    Map<String, String> bilhete = new HashMap<>();
                    bilhete.put("id_bilhete", String.valueOf(rs.getInt("id_bilhete")));
                    bilhete.put("data_bilhete", rs.getString("data_bilhete"));
                    bilhete.put("hora_viagem", rs.getString("hora_viagem"));
                    bilhete.put("local_origem", rs.getString("local_origem"));
                    bilhete.put("local_destino", rs.getString("local_destino"));
                    bilhetes.add(bilhete);
                }
                rs.close();
                stmt.close();

                if (bilhetes.isEmpty()) {
                    erro = "Nenhum bilhete encontrado para o utilizador.";
                }
            }
        }

    } catch (SQLException e) {
        // Captura erros de SQL e exibe alerta com mensagem
        out.println("<script>alert('Falha na conexão ou operação com a base de dados: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } finally {
        // Garante o fecho do result set e do statement para evitar leaks
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

 <!DOCTYPE html>
 <html lang="pt">

 <head>
     <meta charset="UTF-8">
     <meta name="viewport" content="width=device-width, initial-scale=1.0">
     <title>FelixBus - Gerir Bilhetes (Funcionário)</title>
     <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
     <link rel="stylesheet" href="gerir_bilhetes_funcionario.css"> <%-- Ensure this CSS file exists --%>
 </head>

 <body>
     <header class="bg-primary text-white py-3">
         <div class="container d-flex justify-content-between align-items-center">
             <h1 class="m-0">FelixBus</h1>
             <nav class="navbar">
                 <ul class="navbar-nav d-flex flex-row align-items-center">
                     <li class="nav-item mx-2"><a class="nav-link menu-link" href="perfil_funcionario.jsp">Voltar</a></li>
                 </ul>
             </nav>
         </div>
     </header>

     <div class="container mt-4">
         <h2>Pesquisar Bilhetes</h2>
         <form method="post" class="mb-4">
             <div class="input-group">
                 <input type="text" name="nome_utilizador" class="form-control" placeholder="Nome de Utilizador" value="<%= htmlspecialchars(pesquisa_utilizador) %>" required>
                 <button type="submit" name="pesquisar" class="btn btn-primary">Pesquisar</button>
             </div>
         </form>

         <% if (!erro.isEmpty()) { %>
             <div class="alert alert-danger"><%= erro %></div>
         <% } %>

         <% if (bilhetes != null && !bilhetes.isEmpty()) { %>
             <h2>Lista de Bilhetes para <%= htmlspecialchars(pesquisa_utilizador) %></h2>
             <table class="table table-striped">
                 <thead>
                     <tr>
                         <th>Origem</th>
                         <th>Destino</th>
                         <th>Data</th>
                         <th>Hora</th>
                         <th>Ações</th>
                     </tr>
                 </thead>
                 <tbody>
                     <%
                     // Get today's date for the min attribute of date input
                     String today = LocalDate.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd"));
                     %>
                     <% for (Map<String, String> bilhete : bilhetes) { %>
                         <tr>
                             <td><%= bilhete.get("local_origem") %></td>
                             <td><%= bilhete.get("local_destino") %></td>
                             <td><%= bilhete.get("data_bilhete") %></td>
                             <td><%= bilhete.get("hora_viagem") %></td>
                             <td>
                                 <form method="post" class="d-inline">
                                     <input type="hidden" name="id_bilhete" value="<%= bilhete.get("id_bilhete") %>">
                                     <input type="hidden" name="nome_utilizador" value="<%= htmlspecialchars(pesquisa_utilizador) %>"> <%-- Preserve search term --%>
                                     <button type="submit" name="apagar" class="btn btn-danger btn-sm" onclick="return confirm('Tem certeza que deseja apagar este bilhete? O valor será reembolsado para a carteira do cliente.')">Apagar</button>
                                 </form>
                                 <form method="post" class="d-inline">
                                     <input type="hidden" name="id_bilhete" value="<%= bilhete.get("id_bilhete") %>">
                                     <input type="hidden" name="nome_utilizador" value="<%= htmlspecialchars(pesquisa_utilizador) %>"> <%-- Preserve search term --%>
                                     <input type="date" name="nova_data" class="form-control form-control-sm d-inline" required min="<%= today %>">
                                     <button type="submit" name="editar" class="btn btn-warning btn-sm" onclick="return confirm('Tem certeza que deseja alterar a data deste bilhete?')">Editar Data</button>
                                 </form>
                             </td>
                         </tr>
                     <% } %>
                 </tbody>
             </table>
         <% } %>
     </div>

     <footer class="bg-primary text-white text-center py-3" style="position: fixed; bottom: 0; width: 100%;">
         <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
     </footer>

     <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>

     <%! // Helper method for HTML escaping, equivalent to htmlspecialchars
     private String htmlspecialchars(String text) {
         if (text == null || text.isEmpty()) {
             return "";
         }
         StringBuilder sb = new StringBuilder(text.length());
         for (int i = 0; i < text.length(); i++) {
             char c = text.charAt(i);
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
                     sb.append("&#039;"); // or &apos; for HTML5
                     break;
                 default:
                     sb.append(c);
             }
         }
         return sb.toString();
     }
     %>
 </body>

 </html>