<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\gerir_bilhete_cliente.jsp --%>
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
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Lista para guardar os bilhetes do utilizador, cada bilhete é um mapa de strings
    List<Map<String, String>> bilhetes = new ArrayList<>();

    try {
        // Apenas permite acesso se utilizador estiver autenticado e for cliente (tipo_utilizador = 1)
        if (session.getAttribute("id_utilizador") == null 
            || session.getAttribute("tipo_utilizador") == null 
            || !session.getAttribute("tipo_utilizador").equals(1)) {
            response.sendRedirect("login.jsp"); // Redireciona para login se não estiver autorizado
            return; // Para execução da página
        }

        // Obtém o id do utilizador da sessão
        int id_utilizador = (Integer) session.getAttribute("id_utilizador");

        // Se o método for POST, processa pedidos de cancelamento ou alteração de data
        if ("POST".equalsIgnoreCase(request.getMethod())) {

            // CANCELAMENTO DE BILHETE
            if (request.getParameter("cancelar") != null) {
                int id_bilhete_to_cancel = 0;

                try {
                    // Tenta obter o ID do bilhete a cancelar, vindo do formulário
                    id_bilhete_to_cancel = Integer.parseInt(request.getParameter("id_bilhete"));
                } catch (NumberFormatException e) {
                    // Se ID inválido, mostra alerta
                    out.println("<script>alert('ID de bilhete inválido para cancelamento.');</script>");
                }

                if (id_bilhete_to_cancel > 0) {
                    // Variáveis para armazenar preço e cliente do bilhete
                    Double preco = null;
                    Integer id_cliente_ticket = null;

                    // Consulta para obter preço e cliente do bilhete a cancelar
                    stmt = conn.prepareStatement("SELECT preco, cliente FROM bilhete WHERE id_bilhete = ?");
                    stmt.setInt(1, id_bilhete_to_cancel);
                    rs = stmt.executeQuery();
                    if (rs.next()) {
                        preco = rs.getDouble("preco"); // Preço do bilhete
                        id_cliente_ticket = rs.getInt("cliente"); // ID do cliente dono do bilhete
                    }
                    rs.close();
                    stmt.close();

                    // Verifica se dados válidos e preço positivo
                    if (preco != null && id_cliente_ticket != null && preco > 0) {
                        // Verifica se o bilhete pertence ao utilizador autenticado
                        if (id_cliente_ticket.equals(id_utilizador)) {
                            // Atualiza saldo da carteira do cliente, adicionando o preço (reembolso)
                            stmt = conn.prepareStatement("UPDATE carteira SET saldo = saldo + ? WHERE id_carteira = ?");
                            stmt.setDouble(1, preco);
                            stmt.setInt(2, id_cliente_ticket);
                            stmt.executeUpdate();
                            stmt.close();

                            // Atualiza saldo da carteira do admin (id 3), retirando o valor do reembolso
                            stmt = conn.prepareStatement("UPDATE carteira SET saldo = saldo - ? WHERE id_carteira = 3");
                            stmt.setDouble(1, preco);
                            stmt.executeUpdate();
                            stmt.close();

                            // Regista o movimento do reembolso no histórico
                            String tipo_movimento = "Reembolso";
                            stmt = conn.prepareStatement(
                                "INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) VALUES (?, ?, ?, ?, NOW())"
                            );
                            stmt.setInt(1, 3); // Admin como origem
                            stmt.setInt(2, id_cliente_ticket); // Cliente como destino
                            stmt.setDouble(3, preco);
                            stmt.setString(4, tipo_movimento);
                            stmt.executeUpdate();
                            stmt.close();

                            // Remove o bilhete da tabela
                            stmt = conn.prepareStatement("DELETE FROM bilhete WHERE id_bilhete = ?");
                            stmt.setInt(1, id_bilhete_to_cancel);
                            stmt.executeUpdate();
                            stmt.close();

                            // Mostra alerta de sucesso e redireciona para a mesma página
                            out.println("<script>alert('Bilhete cancelado com sucesso!'); window.location.href = 'gerir_bilhete_cliente.jsp';</script>");
                            return; // Interrompe execução após cancelamento
                        } else {
                            // Bilhete não pertence ao utilizador
                            out.println("<script>alert('Este bilhete não pertence à sua conta.');</script>");
                        }
                    } else {
                        // Dados do bilhete inválidos ou não encontrados
                        out.println("<script>alert('Não foi possível obter os detalhes do bilhete ou o preço é inválido.');</script>");
                    }
                }

            // ALTERAÇÃO DE DATA DO BILHETE
            } else if (request.getParameter("alterar") != null) {
                int id_bilhete_to_alter = 0;
                String nova_data_str = request.getParameter("nova_data"); // Nova data recebida do formulário

                try {
                    // Tenta obter o ID do bilhete a alterar
                    id_bilhete_to_alter = Integer.parseInt(request.getParameter("id_bilhete"));
                } catch (NumberFormatException e) {
                    out.println("<script>alert('ID de bilhete inválido para alteração.');</script>");
                }

                // Validação básica: ID válido e nova data preenchida
                if (id_bilhete_to_alter > 0 && nova_data_str != null && !nova_data_str.isEmpty()) {
                    // Obter a hora da viagem e o cliente do bilhete para validar
                    String hora_viagem = null;
                    Integer id_cliente_ticket = null;

                    stmt = conn.prepareStatement("SELECT hora_viagem, cliente FROM bilhete WHERE id_bilhete = ?");
                    stmt.setInt(1, id_bilhete_to_alter);
                    rs = stmt.executeQuery();
                    if (rs.next()) {
                        hora_viagem = rs.getString("hora_viagem");
                        id_cliente_ticket = rs.getInt("cliente");
                    }
                    rs.close();
                    stmt.close();

                    // Confirma que a hora da viagem foi obtida e o bilhete pertence ao utilizador
                    if (hora_viagem != null && id_cliente_ticket != null && id_cliente_ticket.equals(id_utilizador)) {
                        // Junta a nova data com a hora original da viagem para comparação
                        LocalDateTime nova_data_hora = LocalDateTime.parse(nova_data_str + " " + hora_viagem, DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
                        LocalDateTime agora = LocalDateTime.now();

                        // Verifica se a nova data/hora é anterior ao momento atual (não permitido)
                        if (nova_data_hora.isBefore(agora)) {
                            out.println("<script>alert('Não é permitido alterar para datas e horários anteriores à atual!'); window.location.href = 'gerir_bilhete_cliente.jsp';</script>");
                            return; // Para execução após alerta
                        }

                        // Atualiza a data do bilhete na BD
                        stmt = conn.prepareStatement("UPDATE bilhete SET data_bilhete = ? WHERE id_bilhete = ?");
                        stmt.setString(1, nova_data_str);
                        stmt.setInt(2, id_bilhete_to_alter);
                        stmt.executeUpdate();
                        stmt.close();

                        // Alerta sucesso e redireciona para a página de gestão
                        out.println("<script>alert('Data do bilhete alterada com sucesso!'); window.location.href = 'gerir_bilhete_cliente.jsp';</script>");
                        return; // Para execução após alteração
                    } else if (id_cliente_ticket != null && !id_cliente_ticket.equals(id_utilizador)) {
                        // Bilhete não pertence ao utilizador
                        out.println("<script>alert('Este bilhete não pertence à sua conta.');</script>");
                    } else {
                        // Não foi possível obter a hora da viagem
                        out.println("<script>alert('Não foi possível obter a hora da viagem do bilhete.');</script>");
                    }
                } else {
                    // Dados para alteração inválidos ou incompletos
                    out.println("<script>alert('Dados de alteração de data inválidos.');</script>");
                }
            }
        }

        // Consulta os bilhetes do utilizador, juntando informação da rota (origem e destino)
        stmt = conn.prepareStatement(
            "SELECT b.id_bilhete, b.data_bilhete, b.hora_viagem, r.local_origem, r.local_destino " +
            "FROM bilhete b JOIN rota r ON b.rota = r.id_rota WHERE b.cliente = ? " +
            "ORDER BY b.data_bilhete DESC, b.hora_viagem DESC"
        );
        stmt.setInt(1, id_utilizador);
        rs = stmt.executeQuery();

        // Itera pelos resultados e guarda-os na lista bilhetes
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

    } catch (SQLException e) {
        // Em caso de erro na BD, mostra alerta e imprime stacktrace para debugging
        out.println("<script>alert('Falha na conexão ou operação com a base de dados: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } finally {
        // Fecha recursos abertos para evitar leaks
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Gerir Bilhetes</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="gerir_bilhete_cliente.css"> <%-- Ensure this CSS file exists --%>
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
        <h2>Gerir Bilhetes</h2>
        <% if (bilhetes.size() > 0) { %>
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
                                    <button type="submit" name="cancelar" class="btn btn-danger btn-sm" onclick="return confirm('Tem certeza que deseja cancelar este bilhete? O valor será reembolsado para sua carteira.')">Cancelar</button>
                                </form>
                                <form method="post" class="d-inline">
                                    <input type="hidden" name="id_bilhete" value="<%= bilhete.get("id_bilhete") %>">
                                    <input type="date" name="nova_data" class="form-control form-control-sm d-inline" required min="<%= today %>">
                                    <button type="submit" name="alterar" class="btn btn-warning btn-sm" onclick="return confirm('Tem certeza que deseja alterar a data deste bilhete?')">Alterar Data</button>
                                </form>
                            </td>
                        </tr>
                    <% } %>
                </tbody>
            </table>
        <% } else { %>
            <p>Não há bilhetes disponíveis para gerir.</p>
        <% } %>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-4">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>