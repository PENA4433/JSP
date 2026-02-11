<%@ page import="java.sql.*" %> <%-- Importação de classes SQL para acesso à base de dados --%>
<%@ page import="javax.servlet.http.HttpSession" %> <%-- Importação para gestão da sessão do utilizador --%>
<%@ page import="java.util.List" %> <%-- Importação de listas genéricas --%>
<%@ page import="java.util.ArrayList" %> <%-- Implementação concreta de listas --%>
<%@ page import="java.util.Map" %> <%-- Importação de mapas genéricos --%>
<%@ page import="java.util.HashMap" %> <%-- Implementação concreta de mapas --%>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%> <%-- Definições da página JSP --%>
<%@include file="../basedados/basedados.h" %> <%-- Inclusão do ficheiro que estabelece a ligação à base de dados (ex: conn) --%>

<%!
// Função auxiliar para escapar caracteres especiais HTML (semelhante a htmlspecialchars em PHP)
private String htmlspecialchars(String text) {
    if (text == null || text.isEmpty()) {
        return "";
    }
    StringBuilder sb = new StringBuilder(text.length());
    for (int i = 0; i < text.length(); i++) {
        char c = text.charAt(i);
        switch (c) {
            case '<': sb.append("&lt;"); break;
            case '>': sb.append("&gt;"); break;
            case '&': sb.append("&amp;"); break;
            case '"': sb.append("&quot;"); break;
            case '\'': sb.append("&#039;"); break;
            default: sb.append(c);
        }
    }
    return sb.toString();
}
%>

<%
    // Declaração de variáveis para usar na base de dados
    PreparedStatement stmt = null;
    ResultSet rs = null;
    String msg = ""; // Variável para armazenar mensagens de sucesso/erro

    // Verificação de sessão: apenas utilizadores autenticados e com tipo de utilizador 3 (admin) podem aceder
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Redireciona para login caso não tenha permissões
        return;
    }

    try {
        // Verifica se o pedido HTTP é do tipo POST (envio de formulário)
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            
            // Tratamento da ação de adicionar um novo autocarro
            if (request.getParameter("adicionar") != null) {
                int capacidade = 0;
                try {
                    capacidade = Integer.parseInt(request.getParameter("capacidade"));
                } catch (NumberFormatException e) {
                    msg = "<div class='alert alert-danger'>Capacidade inválida. Deve ser um número inteiro.</div>";
                }

                if (capacidade > 0) {
                    String insertSql = "INSERT INTO autocarro (capacidade) VALUES (?)";
                    stmt = conn.prepareStatement(insertSql);
                    stmt.setInt(1, capacidade);
                    if (stmt.executeUpdate() > 0) {
                        msg = "<div class='alert alert-success'>Autocarro adicionado com sucesso!</div>";
                    } else {
                        msg = "<div class='alert alert-danger'>Erro ao adicionar autocarro: " + 
                            htmlspecialchars(stmt.getWarnings() != null ? stmt.getWarnings().getMessage() : "Erro desconhecido") + "</div>";
                    }
                    stmt.close();
                } else if (msg.isEmpty()) {
                    msg = "<div class='alert alert-danger'>A capacidade deve ser maior que zero.</div>";
                }
            }

            // Tratamento da ação de editar a capacidade de um autocarro existente
            else if (request.getParameter("editar") != null) {
                int id_bus = 0;
                int nova_capacidade = 0;
                try {
                    id_bus = Integer.parseInt(request.getParameter("id_bus"));
                    nova_capacidade = Integer.parseInt(request.getParameter("nova_capacidade"));
                } catch (NumberFormatException e) {
                    msg = "<div class='alert alert-danger'>ID do autocarro ou capacidade inválida.</div>";
                }

                if (id_bus > 0 && nova_capacidade > 0) {
                    String updateSql = "UPDATE autocarro SET capacidade = ? WHERE id_bus = ?";
                    stmt = conn.prepareStatement(updateSql);
                    stmt.setInt(1, nova_capacidade);
                    stmt.setInt(2, id_bus);
                    if (stmt.executeUpdate() > 0) {
                        msg = "<div class='alert alert-success'>Capacidade alterada com sucesso!</div>";
                    } else {
                        msg = "<div class='alert alert-danger'>Erro ao alterar capacidade: " + 
                            htmlspecialchars(stmt.getWarnings() != null ? stmt.getWarnings().getMessage() : "Erro desconhecido") + "</div>";
                    }
                    stmt.close();
                } else if (msg.isEmpty()) {
                    msg = "<div class='alert alert-danger'>ID do autocarro e capacidade devem ser maiores que zero.</div>";
                }
            }

            // Tratamento da ação de eliminar um autocarro
            else if (request.getParameter("eliminar") != null) {
                int id_bus = 0;
                try {
                    id_bus = Integer.parseInt(request.getParameter("id_bus"));
                } catch (NumberFormatException e) {
                    msg = "<div class='alert alert-danger'>ID do autocarro inválido.</div>";
                }

                if (id_bus > 0) {
                    String deleteSql = "DELETE FROM autocarro WHERE id_bus = ?";
                    stmt = conn.prepareStatement(deleteSql);
                    stmt.setInt(1, id_bus);
                    if (stmt.executeUpdate() > 0) {
                        msg = "<div class='alert alert-success'>Autocarro eliminado com sucesso!</div>";
                    } else {
                        msg = "<div class='alert alert-danger'>Erro ao eliminar autocarro: " + 
                            htmlspecialchars(stmt.getWarnings() != null ? stmt.getWarnings().getMessage() : "Erro desconhecido ou autocarro não encontrado.") + "</div>";
                    }
                    stmt.close();
                } else if (msg.isEmpty()) {
                    msg = "<div class='alert alert-danger'>ID do autocarro deve ser maior que zero.</div>";
                }
            }

            // Redirecionamento com mensagem em popup para evitar reenvio do formulário ao atualizar a página
            String safeMsg = msg.replace("<div class='alert alert-success'>", "")
                                .replace("<div class='alert alert-danger'>", "")
                                .replace("</div>", "")
                                .replace("'", "\\'");
            out.println("<script>alert('" + safeMsg + "'); window.location.href = 'autocarros.jsp';</script>");
            return;
        }

        // Caso o pedido seja GET (ou após POST e redirecionamento)
        // Permite filtrar a lista de autocarros por ID (via parâmetro URL)
        int filtro_id = 0;
        String filtro_id_param = request.getParameter("filtro_id");
        if (filtro_id_param != null && !filtro_id_param.isEmpty()) {
            try {
                filtro_id = Integer.parseInt(filtro_id_param);
            } catch (NumberFormatException e) {
                // Ignora filtro inválido (não numérico)
            }
        }

        // Declaração da lista de autocarros para preencher a tabela no HTML
        List<Map<String, Object>> autocarros = new ArrayList<>();
        String selectSql;
        if (filtro_id > 0) {
            // Consulta com filtro de ID
            selectSql = "SELECT id_bus, capacidade FROM autocarro WHERE id_bus = ? ORDER BY id_bus";
            stmt = conn.prepareStatement(selectSql);
            stmt.setInt(1, filtro_id);
        } else {
            // Consulta geral (todos os autocarros)
            selectSql = "SELECT id_bus, capacidade FROM autocarro ORDER BY id_bus";
            stmt = conn.prepareStatement(selectSql);
        }

        rs = stmt.executeQuery();
        // Preenchimento da lista de autocarros com os dados da base de dados
        while (rs.next()) {
            Map<String, Object> autocarro = new HashMap<>();
            autocarro.put("id_bus", rs.getInt("id_bus"));
            autocarro.put("capacidade", rs.getInt("capacidade"));
            autocarros.add(autocarro);
        }
        rs.close();
        stmt.close();
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Gerir Autocarros</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="perfil_cliente.css"> <%-- Adjust path if necessary --%>
</head>
<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="menu_admin.jsp">Voltar</a></li> <%-- Assuming menu_admin.jsp --%>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-5">
        <h2 class="mb-4">Gerir Autocarros</h2>
        <% if (!msg.isEmpty()) { %>
            <%= msg %>
        <% } %>

        <h4>Adicionar Novo Autocarro</h4>
        <form method="post" class="row g-3 mb-4">
            <div class="col-md-8">
                <input type="number" name="capacidade" class="form-control" placeholder="Capacidade" min="1" required>
            </div>
            <div class="col-md-4">
                <button type="submit" name="adicionar" class="btn btn-success w-100" style="padding: 0.25rem;">Adicionar</button>
            </div>
        </form>

        <h4>Procurar Autocarro</h4>
        <form method="get" class="row g-3 mb-4">
            <div class="col-md-8">
                <input type="number" name="filtro_id" class="form-control" placeholder="ID do Autocarro" min="1" value="<%= filtro_id > 0 ? filtro_id : "" %>">
            </div>
            <div class="col-md-4">
                <button type="submit" class="btn btn-primary w-100" style="padding: 0.25rem;">Procurar</button>
            </div>
        </form>

        <h4>Lista de Autocarros</h4>
        <table class="table table-striped">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Capacidade</th>
                    <th>Ações</th>
                </tr>
            </thead>
            <tbody>
                <% if (autocarros.isEmpty()) { %>
                    <tr>
                        <td colspan="3">Nenhum autocarro encontrado.</td>
                    </tr>
                <% } else { %>
                    <% for (Map<String, Object> a : autocarros) { %>
                        <tr>
                            <td><%= a.get("id_bus") %></td>
                            <td>
                                <form method="post" class="d-flex align-items-center">
                                    <input type="hidden" name="id_bus" value="<%= a.get("id_bus") %>">
                                    <input type="number" name="nova_capacidade" value="<%= a.get("capacidade") %>" min="1" class="form-control me-2" style="width:120px;" required>
                                    <button type="submit" name="editar" class="btn btn-primary btn-sm me-2" style="padding: 0.25rem;">Alterar</button>
                                </form>
                            </td>
                            <td>
                                <form method="post" onsubmit="return confirm('Tem a certeza que deseja eliminar este autocarro?');">
                                    <input type="hidden" name="id_bus" value="<%= a.get("id_bus") %>">
                                    <button type="submit" name="eliminar" class="btn btn-danger btn-sm" style="padding: 0.25rem;">Eliminar</button>
                                </form>
                            </td>
                        </tr>
                    <% } %>
                <% } %>
            </tbody>
        </table>
    </div>

    <footer class="bg-primary text-white text-center py-3" style="position: relative; bottom: 0; width: 100%;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>

<%
    } catch (SQLException e) {
        // Erro na base de dados: log e mensagem ao utilizador
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='alert alert-danger'>Erro no servidor: " + htmlspecialchars(e.getMessage()) + "</div>");
    } finally {
        // Fecha ResultSet e PreparedStatement se estiverem abertos
        try { if (rs != null) rs.close(); } catch (SQLException e) { }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { }
    }
%>