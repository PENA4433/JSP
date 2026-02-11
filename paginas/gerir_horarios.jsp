<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\gerir_horarios.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.text.NumberFormat" %>
<%@ page import="java.util.Locale" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="java.nio.charset.StandardCharsets" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres HTML especiais (equivalente a htmlspecialchars do PHP)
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
                    sb.append("&#039;"); // Pode usar &apos; em HTML5, mas &#039; é mais compatível
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

    // Método auxiliar para gerar links para ordenar colunas na tabela
    private String link_ordenar(String col, String label, String ordenar, String direcao, String local_origem, String local_destino) throws Exception {
        // Alterna a direção da ordenação (ASC <-> DESC) se a coluna clicada for a atualmente ordenada
        String nova_direcao = (ordenar.equals(col) && direcao.equals("ASC")) ? "DESC" : "ASC";
        String seta = "";
        // Adiciona uma seta para indicar a direção da ordenação na coluna ativa
        if (ordenar.equals(col)) {
            seta = direcao.equals("ASC") ? " &#9650;" : " &#9660;"; // Símbolos ▲ e ▼
        }
        
        // Monta os parâmetros da URL com codificação para evitar problemas com caracteres especiais
        StringBuilder params = new StringBuilder();
        params.append("ordenar=").append(col);
        params.append("&direcao=").append(nova_direcao);
        params.append("&local_origem=").append(URLEncoder.encode(local_origem, StandardCharsets.UTF_8.toString()));
        params.append("&local_destino=").append(URLEncoder.encode(local_destino, StandardCharsets.UTF_8.toString()));

        // Retorna o link HTML para a coluna ordenável com o label e seta
        return "<a href=\"?" + params.toString() + "\">" + label + seta + "</a>";
    }
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Obtém os parâmetros de pesquisa do pedido HTTP, ou string vazia se não existir
    String local_origem = request.getParameter("local_origem") != null ? request.getParameter("local_origem").trim() : "";
    String local_destino = request.getParameter("local_destino") != null ? request.getParameter("local_destino").trim() : "";

    // Listas para armazenar dados usados na página
    List<Map<String, String>> rotasForJs = new ArrayList<>(); // Rotas para popular dropdown de destinos via JavaScript
    List<Map<String, String>> horarios = new ArrayList<>();   // Lista de horários para mostrar na tabela
    List<String> origens = new ArrayList<>();                 // Lista de origens distintas para filtro dropdown

    // Mapeamento das colunas que podem ser ordenadas para as suas respetivas expressões SQL
    Map<String, String> colunas = new HashMap<>();
    colunas.put("rota", "r.local_origem, r.local_destino");
    colunas.put("horario", "v.horario");
    colunas.put("preco", "v.preco");

    // Obter parâmetros de ordenação, com valores por defeito
    String ordenar = request.getParameter("ordenar") != null ? request.getParameter("ordenar") : "rota";
    String direcao = request.getParameter("direcao") != null ? request.getParameter("direcao") : "ASC";

    // Traduzir os parâmetros para strings SQL, usando defaults em caso de valores inválidos
    String ordenar_sql = colunas.getOrDefault(ordenar, "r.local_origem, r.local_destino");
    String direcao_sql = ("DESC".equalsIgnoreCase(direcao)) ? "DESC" : "ASC";

    try {
        // Apenas permite acesso se o utilizador estiver logado e for administrador (tipo_utilizador = 3)
        if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
            response.sendRedirect("login.jsp"); // Redireciona para login se não autorizado
            return;
        }

        // Processa pedidos POST para adicionar ou apagar horários
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            if (request.getParameter("adicionar") != null) {
                // Parâmetros para novo horário
                String add_local_origem = request.getParameter("local_origem");
                String add_local_destino = request.getParameter("local_destino");
                String horario_str = request.getParameter("horario");
                double preco = Double.parseDouble(request.getParameter("preco"));

                // Obter o id_rota correspondente à origem e destino
                Integer id_rota = null;
                stmt = conn.prepareStatement("SELECT id_rota FROM rota WHERE local_origem = ? AND local_destino = ?");
                stmt.setString(1, add_local_origem);
                stmt.setString(2, add_local_destino);
                rs = stmt.executeQuery();
                if (rs.next()) {
                    id_rota = rs.getInt("id_rota");
                }
                rs.close();
                stmt.close();

                if (id_rota == null) {
                    // Rota não existe
                    out.println("<script>alert('Rota não encontrada!');</script>");
                } else {
                    // Verificar se já existe um horário para esta rota e hora
                    stmt = conn.prepareStatement("SELECT COUNT(*) FROM viagens WHERE id_rota = ? AND horario = ?");
                    stmt.setInt(1, id_rota);
                    stmt.setString(2, horario_str);
                    rs = stmt.executeQuery();
                    int existe = 0;
                    if (rs.next()) {
                        existe = rs.getInt(1);
                    }
                    rs.close();
                    stmt.close();

                    if (existe > 0) {
                        // Horário duplicado - mostrar alerta
                        out.println("<script>alert('Já existe um horário para esta rota!');</script>");
                    } else {
                        // Inserir novo horário na tabela viagens
                        stmt = conn.prepareStatement("INSERT INTO viagens (id_rota, horario, preco) VALUES (?, ?, ?)");
                        stmt.setInt(1, id_rota);
                        stmt.setString(2, horario_str);
                        stmt.setDouble(3, preco);
                        if (stmt.executeUpdate() > 0) {
                            // Sucesso - alerta e redirecionar para a mesma página para evitar duplicação no reload
                            out.println("<script>alert('Horário adicionado com sucesso!'); window.location.href = 'gerir_horarios.jsp';</script>");
                            return; // Termina o processamento atual
                        } else {
                            out.println("<script>alert('Erro ao adicionar horário.');</script>");
                        }
                        stmt.close();
                    }
                }
            } else if (request.getParameter("apagar") != null) {
                // Apagar horário baseado no id_viagem recebido
                int id_viagem = 0;
                try {
                    id_viagem = Integer.parseInt(request.getParameter("id_viagem"));
                } catch (NumberFormatException e) {
                    out.println("<script>alert('ID de viagem inválido para apagar.');</script>");
                }

                if (id_viagem > 0) {
                    stmt = conn.prepareStatement("DELETE FROM viagens WHERE id_viagem = ?");
                    stmt.setInt(1, id_viagem);
                    if (stmt.executeUpdate() > 0) {
                        // Sucesso - alerta e redireciona
                        out.println("<script>alert('Horário apagado com sucesso!'); window.location.href = 'gerir_horarios.jsp';</script>");
                        return; // Evita resubmissão do formulário
                    } else {
                        out.println("<script>alert('Erro ao apagar horário.');</script>");
                    }
                    stmt.close();
                }
            }
        }

        // Obter todas as origens distintas para popular dropdown do filtro
        stmt = conn.prepareStatement("SELECT DISTINCT local_origem FROM rota ORDER BY local_origem");
        rs = stmt.executeQuery();
        while (rs.next()) {
            origens.add(rs.getString("local_origem"));
        }
        rs.close();
        stmt.close();

        // Obter todas as rotas para passar ao JavaScript, para popular destinos dinamicamente
        stmt = conn.prepareStatement("SELECT id_rota, local_origem, local_destino FROM rota");
        rs = stmt.executeQuery();
        while (rs.next()) {
            Map<String, String> route = new HashMap<>();
            route.put("id_rota", String.valueOf(rs.getInt("id_rota")));
            route.put("local_origem", rs.getString("local_origem"));
            route.put("local_destino", rs.getString("local_destino"));
            rotasForJs.add(route);
        }
        rs.close();
        stmt.close();

        // Obter horários com base nos filtros aplicados e ordenar conforme parâmetros recebidos
        String query_horarios = "SELECT v.id_viagem, v.id_rota, v.horario, v.preco, r.local_origem, r.local_destino FROM viagens v JOIN rota r ON v.id_rota = r.id_rota WHERE r.local_origem LIKE ? AND r.local_destino LIKE ? ORDER BY " + ordenar_sql + " " + direcao_sql;
        stmt = conn.prepareStatement(query_horarios);
        String search_origem = "%" + local_origem + "%";
        String search_destino = "%" + local_destino + "%";
        stmt.setString(1, search_origem);
        stmt.setString(2, search_destino);
        rs = stmt.executeQuery();
        while (rs.next()) {
            Map<String, String> horario = new HashMap<>();
            horario.put("id_viagem", String.valueOf(rs.getInt("id_viagem")));
            horario.put("id_rota", String.valueOf(rs.getInt("id_rota")));
            horario.put("horario", rs.getString("horario"));
            horario.put("preco", String.format(Locale.getDefault(), "%.2f", rs.getDouble("preco"))); // Formata preço com 2 casas decimais
            horario.put("local_origem", rs.getString("local_origem"));
            horario.put("local_destino", rs.getString("local_destino"));
            horarios.add(horario);
        }
        rs.close();
        stmt.close();

    } catch (SQLException e) {
        // Tratamento de erros relacionados à base de dados
        out.println("<script>alert('Falha na conexão ou operação com a base de dados: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } catch (Exception e) {
        // Tratamento de outros erros inesperados
        out.println("<script>alert('Ocorreu um erro inesperado: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } finally {
        // Fechar recursos para evitar leaks
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Gerir Horários</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="editar_rotas.css"> <%-- Ensure this CSS file exists or embed styles --%>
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

    <div class="container mt-5">
        <h1 class="mb-4">Gerir Horários</h1>

        <!-- FORMULÁRIO DE FILTRO DE ROTA -->
        <form method="get" class="mb-4">
            <div class="row">
                <div class="col-md-5">
                    <select name="local_origem" class="form-select" onchange="this.form.submit()">
                        <option value="">Filtrar Origem</option>
                        <% for (String origem_val : origens) { %>
                            <option value="<%= htmlspecialchars(origem_val) %>" <%= origem_val.equals(local_origem) ? "selected" : "" %>><%= htmlspecialchars(origem_val) %></option>
                        <% } %>
                    </select>
                </div>
                <div class="col-md-5">
                    <select name="local_destino" class="form-select" onchange="this.form.submit()">
                        <option value="">Filtrar Destino</option>
                        <% 
                            for (Map<String, String> rota : rotasForJs) {
                                if (local_origem == null || local_origem.isEmpty() || local_origem.equals(rota.get("local_origem"))) {
                                    String destino = rota.get("local_destino");
                        %>
                            <option value="<%= htmlspecialchars(destino) %>" <%= destino.equals(local_destino) ? "selected" : "" %>><%= htmlspecialchars(destino) %></option>
                        <%      }
                            }
                        %>
                    </select>
                </div>
                <div class="col-md-2">
                    <button type="submit" class="btn btn-primary w-100">Filtrar</button>
                </div>
            </div>
        </form>

        <!-- FORMULÁRIO DE ADICIONAR HORÁRIO -->
        <form method="post" class="mb-4" id="formAdicionarHorario">
            <div class="row">
                <div class="col-md-4">
                    <select name="local_origem" id="local_origem" class="form-select" required>
                        <option value="">Selecione a Origem</option>
                        <% for (String origem_val : origens) { %>
                            <option value="<%= htmlspecialchars(origem_val) %>" <%= origem_val.equals(local_origem) ? "selected" : "" %>><%= htmlspecialchars(origem_val) %></option>
                        <% } %>
                    </select>
                </div>
                <div class="col-md-4">
                    <select name="local_destino" id="local_destino" class="form-select" required>
                        <option value="">Selecione o Destino</option>
                        <% 
                            for (Map<String, String> rota : rotasForJs) {
                                if (local_origem == null || local_origem.isEmpty() || local_origem.equals(rota.get("local_origem"))) {
                                    String destino = rota.get("local_destino");
                        %>
                            <option value="<%= htmlspecialchars(destino) %>" <%= destino.equals(local_destino) ? "selected" : "" %>><%= htmlspecialchars(destino) %></option>
                        <%      }
                            }
                        %>
                    </select>
                </div>
                <div class="col-md-2">
                    <input type="time" name="horario" class="form-control" required>
                </div>
                <div class="col-md-1">
                    <input type="number" step="0.01" name="preco" class="form-control" placeholder="Preço" required>
                </div>
                <div class="col-md-1">
                    <button type="submit" name="adicionar" class="btn btn-primary w-100">Adicionar</button>
                </div>
            </div>
        </form>

        <form method="get" class="mb-4">
            <div class="row">
                <div class="col-md-5">
                    <input type="text" name="local_origem" class="form-control" placeholder="Pesquisar Local de Origem" value="<%= htmlspecialchars(local_origem) %>">
                </div>
                <div class="col-md-5">
                    <input type="text" name="local_destino" class="form-control" placeholder="Pesquisar Local de Destino" value="<%= htmlspecialchars(local_destino) %>">
                </div>
                <div class="col-md-2">
                    <button type="submit" class="btn btn-primary w-100">Pesquisar</button>
                </div>
            </div>
        </form>

        <table class="table table-striped">
            <thead>
                <tr>
                    <th>Rota</th>
                    <th><%= link_ordenar("horario", "Horário", ordenar, direcao, local_origem, local_destino) %></th>
                    <th><%= link_ordenar("preco", "Preço", ordenar, direcao, local_origem, local_destino) %></th>
                    <th>Ações</th>
                </tr>
            </thead>
            <tbody>
                <% if (horarios.size() > 0) { %>
                    <% for (Map<String, String> horario_data : horarios) { %>
                        <tr>
                            <td><%= horario_data.get("local_origem") + " -> " + horario_data.get("local_destino") %></td>
                            <td><%= horario_data.get("horario") %></td>
                            <td><%= horario_data.get("preco") %> €</td>
                            <td>
                                <form method="post" class="d-inline">
                                    <input type="hidden" name="id_viagem" value="<%= horario_data.get("id_viagem") %>">
                                    <button type="submit" name="apagar" class="btn btn-primary btn-sm" onclick="return confirm('Tem certeza que deseja apagar este horário?')">Apagar</button>
                                </form>
                            </td>
                        </tr>
                    <% } %>
                <% } else { %>
                    <tr>
                        <td colspan="4" class="text-center">Nenhum horário encontrado.</td>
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
</html>