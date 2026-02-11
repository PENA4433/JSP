<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\editar_rotas.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.Map" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Inicializar variáveis para pesquisa, obtendo os parâmetros do pedido HTTP, se existirem
    String local_origem = request.getParameter("local_origem") != null ? request.getParameter("local_origem") : "";
    String local_destino = request.getParameter("local_destino") != null ? request.getParameter("local_destino") : "";

    // Listas para guardar as rotas e os IDs dos autocarros
    List<Map<String, Object>> rotas = new ArrayList<>();
    List<Integer> autocarros = new ArrayList<>();

    try {
        // Controlo de acesso: só permite acesso se o utilizador estiver autenticado e for administrador (tipo_utilizador == 3)
        if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
            response.sendRedirect("login.jsp"); // Redireciona para login se não for admin ou não estiver autenticado
            return; // Interrompe execução posterior
        }

        // Processar ações enviadas via POST: apagar ou editar rota
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            if (request.getParameter("apagar") != null) {
                // Apagar rota selecionada
                int id_rota = Integer.parseInt(request.getParameter("id_rota"));

                // Apaga a rota da base de dados (assume que ON DELETE CASCADE remove bilhetes e horários associados)
                stmt = conn.prepareStatement("DELETE FROM rota WHERE id_rota = ?");
                stmt.setInt(1, id_rota);
                if (stmt.executeUpdate() > 0) {
                    // Sucesso: alerta e recarrega a página de edição de rotas
                    out.println("<script>alert('Rota apagada com sucesso!'); window.location.href = 'editar_rotas.jsp';</script>");
                } else {
                    // Falha na operação de apagar rota, mostra mensagem de erro
                    out.println("<script>alert('Erro ao apagar a rota: " + stmt.getWarnings() + "');</script>");
                }
                stmt.close();

            } else if (request.getParameter("editar") != null) {
                // Atualizar o autocarro associado a uma rota
                int id_rota = Integer.parseInt(request.getParameter("id_rota"));
                int id_autocarro = Integer.parseInt(request.getParameter("id_autocarro"));

                // Atualiza apenas o campo id_autocarro na tabela rota
                stmt = conn.prepareStatement("UPDATE rota SET id_autocarro = ? WHERE id_rota = ?");
                stmt.setInt(1, id_autocarro);
                stmt.setInt(2, id_rota);
                if (stmt.executeUpdate() > 0) {
                    // Sucesso na atualização
                    out.println("<script>alert('Autocarro atualizado com sucesso!'); window.location.href = 'editar_rotas.jsp';</script>");
                } else {
                    // Falha na atualização, mostra erro
                    out.println("<script>alert('Erro ao atualizar o autocarro: " + stmt.getWarnings() + "');</script>");
                }
                stmt.close();
            }
        }

        // Consulta para obter todas as rotas que correspondem aos critérios de pesquisa (origem e destino)
        String query = "SELECT r.id_rota, r.local_origem, r.local_destino, r.id_autocarro, a.id_bus " +
                       "FROM rota r " +
                       "LEFT JOIN autocarro a ON r.id_autocarro = a.id_bus " +
                       "WHERE r.local_origem LIKE ? AND r.local_destino LIKE ?";
        stmt = conn.prepareStatement(query);

        // Usar o operador LIKE com % para procurar substrings dentro dos locais
        String search_origem = "%" + local_origem + "%";
        String search_destino = "%" + local_destino + "%";
        stmt.setString(1, search_origem);
        stmt.setString(2, search_destino);

        // Executar query e preencher a lista de rotas com os resultados
        rs = stmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> rota = new HashMap<>();
            rota.put("id_rota", rs.getInt("id_rota"));
            rota.put("local_origem", rs.getString("local_origem"));
            rota.put("local_destino", rs.getString("local_destino"));
            rota.put("id_autocarro", rs.getInt("id_autocarro"));
            rotas.add(rota);
        }
        rs.close();
        stmt.close();

        // Obter todos os IDs dos autocarros para preencher opções num dropdown, por exemplo
        stmt = conn.prepareStatement("SELECT id_bus FROM autocarro");
        rs = stmt.executeQuery();
        while (rs.next()) {
            autocarros.add(rs.getInt("id_bus"));
        }
        rs.close();
        stmt.close();

    } catch (Exception e) {
        // Se ocorrer algum erro na ligação ou consulta à base de dados, mostra alerta com a mensagem
        out.println("<script>alert('Falha na conexão ou operação com a base de dados: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } finally {
        // Garantir que os recursos JDBC são fechados para evitar leaks
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Gerir Rotas</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="editar_rotas.css">
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="gerir_rotas.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-5">
        <h1 class="mb-4">Gerir Rotas</h1>

        <form method="get" class="mb-4">
            <div class="row">
                <div class="col-md-5">
                    <input type="text" name="local_origem" class="form-control" placeholder="Pesquisar Local de Origem" value="<%= local_origem %>">
                </div>
                <div class="col-md-5">
                    <input type="text" name="local_destino" class="form-control" placeholder="Pesquisar Local de Destino" value="<%= local_destino %>">
                </div>
                <div class="col-md-2">
                    <button type="submit" class="btn btn-primary w-100">Pesquisar</button>
                </div>
            </div>
        </form>

        <table class="table table-striped">
            <thead>
                <tr>
                    <th>ID Rota</th>
                    <th>Local de Origem</th>
                    <th>Local de Destino</th>
                    <th>Autocarro</th>
                    <th>Ações</th>
                </tr>
            </thead>
            <tbody>
                <% if (rotas.size() > 0) { %>
                    <% for (Map<String, Object> rota : rotas) { %>
                        <tr>
                            <td><%= rota.get("id_rota") %></td>
                            <td><%= rota.get("local_origem") %></td>
                            <td><%= rota.get("local_destino") %></td>
                            <td>
                                <form method="post" class="d-inline">
                                    <input type="hidden" name="id_rota" value="<%= rota.get("id_rota") %>">
                                    <select name="id_autocarro" class="form-select form-select-sm d-inline" required>
                                        <% for (Integer id_bus : autocarros) { %>
                                            <option value="<%= id_bus %>" <%= (id_bus.equals(rota.get("id_autocarro"))) ? "selected" : "" %>>
                                                <%= id_bus %>
                                            </option>
                                        <% } %>
                                    </select>
                                    <button type="submit" name="editar" class="btn btn-warning btn-sm">Alterar</button>
                                </form>
                            </td>
                            <td>
                                <form method="post" class="d-inline">
                                    <input type="hidden" name="id_rota" value="<%= rota.get("id_rota") %>">
                                    <button type="submit" name="apagar" class="btn btn-danger btn-sm" onclick="return confirm('Tem certeza que deseja apagar esta rota? Esta ação é irreversível.');">Apagar</button>
                                </form>
                            </td>
                        </tr>
                    <% } %>
                <% } else { %>
                    <tr>
                        <td colspan="5" class="text-center">Nenhuma rota encontrada.</td>
                    </tr>
                <% } %>
            </tbody>
        </table>
    </div>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha-1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>