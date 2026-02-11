<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\gerir_utilizadores_admin.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.math.BigInteger" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.util.HashMap" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Função para escapar caracteres especiais HTML e evitar injeção de código no output
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return "";
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<': sb.append("&lt;"); break;       // substitui '<' por &lt;
                case '>': sb.append("&gt;"); break;       // substitui '>' por &gt;
                case '&': sb.append("&amp;"); break;      // substitui '&' por &amp;
                case '"': sb.append("&quot;"); break;     // substitui '"' por &quot;
                case '\'': sb.append("&#039;"); break;    // substitui ''' por &#039;
                default: sb.append(c);                     // mantém o carácter
            }
        }
        return sb.toString();
    }

    // Função para calcular o hash MD5 de uma string (não recomendado para passwords em produção)
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] messageDigest = md.digest(input.getBytes());
            BigInteger no = new BigInteger(1, messageDigest);
            String hashtext = no.toString(16);
            // Completa com zeros à esquerda para garantir 32 caracteres
            while (hashtext.length() < 32) {
                hashtext = "0" + hashtext;
            }
            return hashtext;
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new RuntimeException(e);
        }
    }

    // Função para obter a data atual no formato "yyyy-MM-dd"
    private String getCurrentDate() {
        return new java.text.SimpleDateFormat("yyyy-MM-dd").format(new java.util.Date());
    }
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;
    String msg = ""; // Mensagem para mostrar ao utilizador (sucesso/erro)

    // Verifica se o utilizador está autenticado e é admin (tipo_utilizador = 3)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Redireciona para login se não for admin
        return; // Termina a execução da página
    }

    // Guarda o ID do admin atual para filtros posteriores
    int current_admin_id = (Integer) session.getAttribute("id_utilizador");

    // Lê parâmetro filtro para pesquisa de utilizadores, remove espaços
    String filtro = request.getParameter("filtro") != null ? request.getParameter("filtro").trim() : "";
    List<Map<String, Object>> utilizadores = new ArrayList<>(); // Lista para guardar dados dos utilizadores

    try {
        conn.setAutoCommit(false); // Desativa commit automático para controlo manual

        // ======= Apagar utilizador =======
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("apagar") != null && request.getParameter("id_utilizador") != null) {
            int id_utilizador_to_delete = Integer.parseInt(request.getParameter("id_utilizador"));
            stmt = null;
            try {
                // Apaga primeiro a carteira associada (assumindo que id_carteira = id_utilizador)
                String deleteCarteiraSql = "DELETE FROM carteira WHERE id_carteira = ?";
                stmt = conn.prepareStatement(deleteCarteiraSql);
                stmt.setInt(1, id_utilizador_to_delete);
                stmt.executeUpdate();
                if (stmt != null) stmt.close();

                // Apaga o utilizador da tabela utilizador
                String deleteUserSql = "DELETE FROM utilizador WHERE id_utilizador = ?";
                stmt = conn.prepareStatement(deleteUserSql);
                stmt.setInt(1, id_utilizador_to_delete);

                if (stmt.executeUpdate() > 0) {
                    conn.commit(); // Commit se sucesso
                    msg = "<div class='alert alert-success'>Utilizador apagado com sucesso!</div>";
                } else {
                    conn.rollback(); // Rollback se não encontrou utilizador
                    msg = "<div class='alert alert-danger'>Erro ao apagar utilizador: Utilizador não encontrado.</div>";
                }
            } catch (SQLException e) {
                conn.rollback(); // Rollback em caso de erro SQL
                msg = "<div class='alert alert-danger'>Erro ao apagar utilizador: " + htmlspecialchars(e.getMessage()) + "</div>";
                System.err.println("Error deleting user: " + e.getMessage());
            } finally {
                // Fecha o statement
                if (stmt != null) {
                    try { stmt.close(); } catch (SQLException e) { System.err.println("Error closing statement: " + e.getMessage()); }
                }
            }
            // Remove tags HTML e aspas para mostrar alerta JS seguro
            String safeMsg = (msg == null ? "" : msg).replaceAll("<[^>]*>", "").replace("'", "\\'");
            out.println("<script>alert('" + safeMsg + "'); window.location.href = 'gerir_utilizadores_admin.jsp';</script>");
            return;
        }

        // ======= Criar utilizador =======
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("criar") != null) {
            // Lê parâmetros do formulário
            String nome_utilizador = request.getParameter("nome_utilizador").trim();
            String password_raw = request.getParameter("password");
            String nome_completo = request.getParameter("nome_completo").trim();
            String data_nascimento = request.getParameter("data_nascimento");
            String email = request.getParameter("email").trim();
            String telemovel = request.getParameter("telemovel").trim();
            int tipo_utilizador = Integer.parseInt(request.getParameter("tipo_utilizador"));

            // Validação da data de nascimento (deve ser anterior à data atual)
            boolean dataValida = true;
            java.sql.Date dataNasc = null;
            try {
                dataNasc = java.sql.Date.valueOf(data_nascimento);
                java.sql.Date hoje = new java.sql.Date(System.currentTimeMillis());
                if (!dataNasc.before(hoje)) {
                    dataValida = false;
                    msg = "<div class='alert alert-danger'>A data de nascimento deve ser anterior à data atual.</div>";
                }
            } catch (Exception e) {
                dataValida = false;
                msg = "<div class='alert alert-danger'>Data de nascimento inválida.</div>";
            }

            // Verifica se já existe utilizador com o mesmo nome
            String checkUserSql = "SELECT COUNT(*) FROM utilizador WHERE nome_utilizador = ?";
            stmt = conn.prepareStatement(checkUserSql);
            stmt.setString(1, nome_utilizador);
            rs = stmt.executeQuery();
            rs.next();
            int existe = rs.getInt(1);
            if (rs != null) rs.close();
            if (stmt != null) stmt.close();

            if (existe > 0) {
                msg = "<div class='alert alert-danger'>Já existe um utilizador com esse nome!</div>";
            } else if (dataValida) {
                try {
                    // Inserção do novo utilizador na base de dados
                    String insertUserSql = "INSERT INTO utilizador (nome_utilizador, password, nome_completo, data_nascimento, email, telemovel, tipo_utilizador) VALUES (?, ?, ?, ?, ?, ?, ?)";
                    stmt = conn.prepareStatement(insertUserSql, Statement.RETURN_GENERATED_KEYS);
                    stmt.setString(1, nome_utilizador);
                    stmt.setString(2, password_raw); // Atenção: password guardada em texto plano, não recomendado
                    stmt.setString(3, nome_completo);
                    if (data_nascimento != null && !data_nascimento.isEmpty()) {
                        stmt.setDate(4, dataNasc);
                    } else {
                        stmt.setNull(4, java.sql.Types.DATE);
                    }
                    stmt.setString(5, email);
                    stmt.setString(6, telemovel);
                    stmt.setInt(7, tipo_utilizador);

                    if (stmt.executeUpdate() > 0) {
                        // Aqui poderias criar carteira se o utilizador for cliente, mas está omitido
                        conn.commit();
                        msg = "<div class='alert alert-success'>Utilizador criado com sucesso!</div>";
                    } else {
                        conn.rollback();
                        msg = "<div class='alert alert-danger'>Erro ao criar utilizador.</div>";
                    }
                } catch (SQLException e) {
                    conn.rollback();
                    msg = "<div class='alert alert-danger'>Erro ao criar utilizador: " + htmlspecialchars(e.getMessage()) + "</div>";
                    System.err.println("Error creating user: " + e.getMessage());
                } finally {
                    // Fecha recursos
                    if (rs != null) {
                        try { rs.close(); } catch (SQLException e) { System.err.println("Erro ao fechar result set: " + e.getMessage()); }
                    }
                    if (stmt != null) {
                        try { stmt.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
                    }
                }
            }
            // Mostra mensagem via alerta JavaScript e recarrega página
            String safeMsg = (msg == null ? "" : msg).replaceAll("<[^>]*>", "").replace("'", "\\'");
            out.println("<script>alert('" + safeMsg + "'); window.location.href = 'gerir_utilizadores_admin.jsp';</script>");
            return;
        }

        // ======= Listar utilizadores =======
        String query;
        if (!filtro.isEmpty()) {
            // Pesquisa utilizadores pelo nome_utilizador ou email que contenham o filtro, excluindo o admin atual
            query = "SELECT * FROM utilizador WHERE (nome_utilizador LIKE ? OR email LIKE ?) AND id_utilizador != ? ORDER BY id_utilizador";
            stmt = conn.prepareStatement(query);
            String like_param = "%" + filtro + "%";
            stmt.setString(1, like_param);
            stmt.setString(2, like_param);
            stmt.setInt(3, current_admin_id);
        } else {
            // Lista todos os utilizadores excepto o admin atual
            query = "SELECT * FROM utilizador WHERE id_utilizador != ? ORDER BY id_utilizador";
            stmt = conn.prepareStatement(query);
            stmt.setInt(1, current_admin_id);
        }

        rs = stmt.executeQuery();
        // Preenche a lista com os dados dos utilizadores obtidos
        while (rs.next()) {
            Map<String, Object> userMap = new HashMap<>();
            userMap.put("id_utilizador", rs.getInt("id_utilizador"));
            userMap.put("nome_utilizador", rs.getString("nome_utilizador"));
            userMap.put("email", rs.getString("email"));
            userMap.put("tipo_utilizador", rs.getInt("tipo_utilizador"));
            utilizadores.add(userMap);
        }
        if (rs != null) rs.close();
        if (stmt != null) stmt.close();

    } catch (SQLException e) {
        // Em caso de erro na base de dados, mostra mensagem e regista no log
        msg = "<div class='alert alert-danger'>Erro de base de dados: " + htmlspecialchars(e.getMessage()) + "</div>";
        System.err.println("SQL Error: " + e.getMessage());
    }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Gerir Utilizadores</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="perfil_cliente.css" rel="stylesheet">
    <style>
        .optional-fields { display: none; }
    </style>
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
    <div class="container mt-5" style="max-width: 900px;">
        <h2 class="mb-4">Gerir Utilizadores</h2>
        <% if (!msg.isEmpty()) { %>
            <%= msg %>
        <% } %>
        <form method="get" class="row g-3 mb-4">
            <div class="col-md-10">
                <input type="text" name="filtro" class="form-control" placeholder="Procurar por nome ou email..." value="<%= htmlspecialchars(filtro) %>">
            </div>
            <div class="col-md-2">
                <button type="submit" class="btn btn-primary w-100">Pesquisar</button>
            </div>
        </form>
        <h3 class="mt-5">Utilizadores Existentes</h3>
        <table class="table table-striped">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Nome de Utilizador</th>
                    <th>Email</th>
                    <th>Tipo</th>
                    <th>Ações</th>
                </tr>
            </thead>
            <tbody>
                <% if (utilizadores.isEmpty()) { %>
                    <tr>
                        <td colspan="5">Nenhum utilizador encontrado.</td>
                    </tr>
                <% } else { %>
                    <% for (Map<String, Object> u : utilizadores) { %>
                        <tr>
                            <td><%= u.get("id_utilizador") %></td>
                            <td><%= htmlspecialchars((String) u.get("nome_utilizador")) %></td>
                            <td><%= htmlspecialchars((String) u.get("email") != null ? (String) u.get("email") : "") %></td>
                            <td>
                                <%
                                    int tipo = (Integer) u.get("tipo_utilizador");
                                    switch (tipo) {
                                        case 1: out.print("Cliente"); break;
                                        case 2: out.print("Funcionário"); break;
                                        case 3: out.print("Administrador"); break;
                                        default: out.print("Desconhecido");
                                    }
                                %>
                            </td>
                            <td>
                                <form method="post" style="display:inline;" onsubmit="return confirm('Tem a certeza que deseja apagar este utilizador? Esta ação é irreversível e apagará também a carteira associada, se existir.');">
                                    <input type="hidden" name="id_utilizador" value="<%= u.get("id_utilizador") %>">
                                    <button type="submit" name="apagar" class="btn btn-danger btn-sm">Apagar</button>
                                </form>
                            </td>
                        </tr>
                    <% } %>
                <% } %>
            </tbody>
        </table>
        <h3 class="mt-5">Criar Novo Utilizador</h3>
        <form method="post" id="createUserForm">
            <div class="mb-3">
                <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" required>
            </div>
            <div class="mb-3">
                <label for="password" class="form-label">Password</label>
                <input type="password" class="form-control" id="password" name="password" required>
            </div>
            <div class="mb-3">
                <label for="nome_completo" class="form-label">Nome Completo</label>
                <input type="text" class="form-control" id="nome_completo" name="nome_completo" required>
            </div>
            <div class="mb-3">
                <label for="data_nascimento" class="form-label">Data de Nascimento</label>
                <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" required>
            </div>
            <div class="mb-3">
                <label for="email" class="form-label">Email</label>
                <input type="email" class="form-control" id="email" name="email" required>
            </div>
            <div class="mb-3">
                <label for="telemovel" class="form-label">Telemóvel</label>
                <input type="text" class="form-control" id="telemovel" name="telemovel"
                       pattern="\d{9}" maxlength="9" inputmode="numeric" required
                       title="Introduza exatamente 9 dígitos">
            </div>
            <div class="mb-3">
                <label for="tipo_utilizador" class="form-label">Tipo de Utilizador</label>
                <select class="form-select" id="tipo_utilizador" name="tipo_utilizador" required>
                    <option value="1">Cliente</option>
                    <option value="2">Funcionário</option>
                    <option value="3">Administrador</option>
                </select>
            </div>
            <button type="submit" class="btn btn-primary" name="criar" value="1">Criar Utilizador</button>
        </form>
    </div>
    <footer class="bg-primary text-white text-center py-3 mt-5" style = "position: relative; bottom: 0; margin-top: 20px;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha-1/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>