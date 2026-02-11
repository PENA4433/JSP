<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\editar_perfil_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.math.BigInteger" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres HTML especiais (equivalente ao htmlspecialchars do PHP)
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
                    sb.append("&#039;"); // alternativa: &apos; (HTML5)
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

    // Método auxiliar para calcular o hash MD5 de uma string (semelhante ao md5() do PHP)
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] messageDigest = md.digest(input.getBytes());
            BigInteger no = new BigInteger(1, messageDigest);
            String hashtext = no.toString(16);
            // Garantir que o hash tem sempre 32 caracteres (com zeros à esquerda)
            while (hashtext.length() < 32) {
                hashtext = "0" + hashtext;
            }
            return hashtext;
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new RuntimeException(e);
        }
    }

    // Função que retorna a data atual no formato YYYY-MM-DD
    private String getCurrentDate() {
        return new java.text.SimpleDateFormat("yyyy-MM-dd").format(new java.util.Date());
    }
%>

<%
    PreparedStatement stmt = null; // Para preparar as queries SQL parametrizadas
    ResultSet rs = null;           // Para armazenar os resultados das queries

    // Variáveis para armazenar os dados do utilizador pesquisado/editado
    String nome_utilizador = "";
    String nome_completo = "";
    String data_nascimento = "";
    String email = "";
    String telemovel = "";
    String erro = "";               // Variável para mensagens de erro
    String nome_utilizador_original = ""; // Guarda o nome de utilizador original após pesquisa para update seguro

    // Apenas permite acesso se o utilizador estiver autenticado e for funcionário (tipo_utilizador == 2)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(2)) {
        response.sendRedirect("login.jsp"); // Redireciona para login se não for funcionário
        return; // Termina a execução do JSP
    }

    try {
        // Se o método do pedido for POST e for submetida a pesquisa de utilizador
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("pesquisar") != null) {
            String pesquisa_utilizador = request.getParameter("nome_utilizador"); // Obtém o nome de utilizador pesquisado

            // Query para obter dados do utilizador com esse nome de utilizador
            String selectSql = "SELECT nome_utilizador, nome_completo, data_nascimento, email, telemovel, tipo_utilizador FROM utilizador WHERE nome_utilizador = ?";
            stmt = conn.prepareStatement(selectSql);
            stmt.setString(1, pesquisa_utilizador);
            rs = stmt.executeQuery();

            int tipo_utilizador = -1; // Inicializa com valor inválido

            if (rs.next()) { // Se encontrar o utilizador
                nome_utilizador = rs.getString("nome_utilizador");
                nome_completo = rs.getString("nome_completo");
                data_nascimento = rs.getDate("data_nascimento") != null ? rs.getDate("data_nascimento").toString() : "";
                email = rs.getString("email");
                telemovel = rs.getString("telemovel");
                tipo_utilizador = rs.getInt("tipo_utilizador");
            }
            rs.close();
            stmt.close();

            if (nome_utilizador.isEmpty()) {
                // Caso o utilizador não seja encontrado
                erro = "Utilizador não encontrado.";
            } else {
                if (tipo_utilizador != 1) { // Apenas permite editar perfis de clientes (tipo 1)
                    erro = "Só é permitido editar perfis de clientes!";
                    // Limpa as variáveis para não mostrar formulário com dados incorretos
                    nome_utilizador = nome_completo = data_nascimento = email = telemovel = "";
                } else {
                    // Guarda o nome de utilizador original para atualização segura
                    nome_utilizador_original = nome_utilizador;
                }
            }
        }

        // Se o método for POST e for submetida a edição do perfil
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("editar") != null) {
            // Obtém os valores do formulário submetido
            String novo_nome_utilizador = request.getParameter("nome_utilizador");
            String novo_nome_completo = request.getParameter("nome_completo");
            String nova_data_nascimento = request.getParameter("data_nascimento");
            String novo_email = request.getParameter("email");
            String novo_telemovel = request.getParameter("telemovel");
            String nova_password = request.getParameter("nova_password"); // Pode estar vazio
            String originalUsernameHidden = request.getParameter("nome_utilizador_original"); // Nome de utilizador original em campo oculto

            String updateSql;

            if (nova_password != null && !nova_password.isEmpty()) {
                // Se foi indicada nova password, atualiza também a password (faz hash MD5)
                updateSql = "UPDATE utilizador SET nome_utilizador = ?, nome_completo = ?, data_nascimento = ?, email = ?, telemovel = ?, password = ? WHERE nome_utilizador = ?";
                stmt = conn.prepareStatement(updateSql);
                stmt.setString(1, novo_nome_utilizador);
                stmt.setString(2, novo_nome_completo);
                if (nova_data_nascimento != null && !nova_data_nascimento.isEmpty()) {
                    stmt.setDate(3, Date.valueOf(nova_data_nascimento)); // Converte string para java.sql.Date
                } else {
                    stmt.setNull(3, java.sql.Types.DATE);
                }
                stmt.setString(4, novo_email);
                stmt.setString(5, novo_telemovel);
                stmt.setString(6, md5(nova_password)); // Hash MD5 da nova password
                stmt.setString(7, originalUsernameHidden);
            } else {
                // Atualiza apenas os outros campos, mantendo a password
                updateSql = "UPDATE utilizador SET nome_utilizador = ?, nome_completo = ?, data_nascimento = ?, email = ?, telemovel = ? WHERE nome_utilizador = ?";
                stmt = conn.prepareStatement(updateSql);
                stmt.setString(1, novo_nome_utilizador);
                stmt.setString(2, novo_nome_completo);
                if (nova_data_nascimento != null && !nova_data_nascimento.isEmpty()) {
                    stmt.setDate(3, Date.valueOf(nova_data_nascimento));
                } else {
                    stmt.setNull(3, java.sql.Types.DATE);
                }
                stmt.setString(4, novo_email);
                stmt.setString(5, novo_telemovel);
                stmt.setString(6, originalUsernameHidden);
            }

            // Executa a atualização e verifica sucesso
            if (stmt.executeUpdate() > 0) {
                // Sucesso - alerta e redireciona para a mesma página de edição
                out.println("<script>alert('Perfil atualizado com sucesso!'); window.location.href = 'editar_perfil_funcionario.jsp';</script>");
            } else {
                // Falha na atualização - alerta erro
                out.println("<script>alert('Erro ao atualizar o perfil. Tente novamente.');</script>");
            }
            stmt.close();
        }

    } catch (SQLException e) {
        // Em caso de erro na base de dados, regista no console e define mensagem de erro para exibir no HTML
        System.err.println("Database error: " + e.getMessage());
        erro = "Erro no servidor: " + e.getMessage();
    } finally {
        // Fecha recursos JDBC (result set e prepared statement) para libertar memória
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log erro de fecho */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log erro de fecho */ }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Editar Perfil</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="editar_perfil_funcionario.css"> <%-- Ensure this CSS file exists or embed styles --%>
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
        <h2>Pesquisar Utilizador</h2>
        <form method="post" class="mb-4">
            <div class="input-group">
                <input type="text" name="nome_utilizador" class="form-control" placeholder="Nome de Utilizador" required>
                <button type="submit" name="pesquisar" class="btn btn-primary">Pesquisar</button>
            </div>
        </form>

        <% if (!erro.isEmpty()) { %>
            <div class="alert alert-danger"><%= erro %></div>
        <% } else if (!nome_utilizador.isEmpty()) { %>
            <h2>Editar Perfil</h2>
            <form method="post">
                <input type="hidden" name="nome_utilizador_original" value="<%= htmlspecialchars(nome_utilizador_original) %>">
                <div class="mb-3">
                    <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                    <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" value="<%= htmlspecialchars(nome_utilizador) %>" required>
                </div>
                <div class="mb-3">
                    <label for="nome_completo" class="form-label">Nome Completo</label>
                    <input type="text" class="form-control" id="nome_completo" name="nome_completo" value="<%= htmlspecialchars(nome_completo) %>" required>
                </div>
                <div class="mb-3">
                    <label for="data_nascimento" class="form-label">Data de Nascimento</label>
                    <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" value="<%= htmlspecialchars(data_nascimento) %>" required max="<%= getCurrentDate() %>">
                </div>
                <div class="mb-3">
                    <label for="email" class="form-label">Email</label>
                    <input type="email" class="form-control" id="email" name="email" value="<%= htmlspecialchars(email) %>" required>
                </div>
                <div class="mb-3">
                    <label for="telemovel" class="form-label">Telemóvel</label>
                    <input type="text"
                           class="form-control"
                           id="telemovel"
                           name="telemovel"
                           value="<%= htmlspecialchars(telemovel) %>"
                           required
                           pattern="[0-9]{9}" <%-- Changed from \d{9} to [0-9]{9} for broader browser compatibility --%>
                           maxlength="9"
                           inputmode="numeric">
                </div>
                <div class="mb-3">
                    <label for="nova_password" class="form-label">Nova Password</label>
                    <input type="password" class="form-control" id="nova_password" name="nova_password" placeholder="Deixe em branco para não alterar">
                </div>
                <button type="submit" name="editar" class="btn btn-primary">Guardar Alterações</button>
            </form>
        <% } %>
    </div>

    <footer class="bg-primary text-white text-center py-3" style = "position: relative; bottom: 0; margin-top: 20px;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>