<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\criar_utilizadores_admin.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.math.BigInteger" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres especiais em HTML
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
                    sb.append("&#039;"); // Pode usar &apos; para HTML5
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

    // Método auxiliar para gerar hash MD5, equivalente ao md5() do PHP.
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] messageDigest = md.digest(input.getBytes());
            BigInteger no = new BigInteger(1, messageDigest);
            String hashtext = no.toString(16);
            // Preenche com zeros à esquerda se necessário para ter 32 caracteres
            while (hashtext.length() < 32) {
                hashtext = "0" + hashtext;
            }
            return hashtext;
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new RuntimeException(e);
        }
    }

    // Função para obter a data atual no formato YYYY-MM-DD
    private String getCurrentDate() {
        return new java.text.SimpleDateFormat("yyyy-MM-dd").format(new java.util.Date());
    }
%>

<%
    PreparedStatement stmt = null;
    PreparedStatement stmt_carteira = null;
    ResultSet rs = null;

    String msg = ""; // Variável para guardar mensagens de erro ou sucesso

    HttpSession session = request.getSession();
    // Só permitir acesso se o utilizador estiver autenticado e for administrador (tipo_utilizador == 3)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        // Caso contrário, redirecionar para a página de login
        response.sendRedirect("login.jsp");
        return; // Interromper a execução da página
    }

    // Se o método HTTP for POST, significa que o formulário foi submetido
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        // Ler e limpar os parâmetros do formulário
        String nome_utilizador = request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador").trim() : "";
        String password = request.getParameter("password") != null ? request.getParameter("password").trim() : "";
        
        // Tipo de utilizador, deve ser um inteiro, inicializado a 0 para detectar erros
        int tipo_utilizador = 0;
        try {
            tipo_utilizador = Integer.parseInt(request.getParameter("tipo_utilizador"));
        } catch (NumberFormatException e) {
            // Caso o tipo de utilizador não seja válido, mostrar erro
            msg = "<div class='alert alert-danger'>Tipo de utilizador inválido.</div>";
        }

        String nome_completo = request.getParameter("nome_completo") != null ? request.getParameter("nome_completo").trim() : "";
        String data_nascimento = request.getParameter("data_nascimento");
        String email = request.getParameter("email") != null ? request.getParameter("email").trim() : "";
        String telemovel = request.getParameter("telemovel") != null ? request.getParameter("telemovel").trim() : "";

        // Fazer hash da password para armazenar de forma segura (embora MD5 não seja recomendado)
        String hashedPassword = md5(password);

        try {
            // 1. Verificar se já existe um utilizador com o nome de utilizador dado
            String checkUsernameSql = "SELECT COUNT(*) FROM utilizador WHERE nome_utilizador = ?";
            stmt = conn.prepareStatement(checkUsernameSql);
            stmt.setString(1, nome_utilizador);
            rs = stmt.executeQuery();
            rs.next();
            int existe_nome = rs.getInt(1);
            rs.close();
            stmt.close();

            if (existe_nome > 0) {
                // Se o nome já existe, mostrar mensagem de erro
                msg = "<div class='alert alert-danger'>Já existe um utilizador com esse nome!</div>";
            } else {
                // 2. Verificar se já existe um telemóvel igual
                String checkTelemovelSql = "SELECT COUNT(*) FROM utilizador WHERE telemovel = ?";
                stmt = conn.prepareStatement(checkTelemovelSql);
                stmt.setString(1, telemovel);
                rs = stmt.executeQuery();
                rs.next();
                int existe_telemovel = rs.getInt(1);
                rs.close();
                stmt.close();

                if (existe_telemovel > 0) {
                    msg = "<div class='alert alert-danger'>Já existe um utilizador com esse telemóvel!</div>";
                } else {
                    // 3. Verificar se já existe um email igual
                    String checkEmailSql = "SELECT COUNT(*) FROM utilizador WHERE email = ?";
                    stmt = conn.prepareStatement(checkEmailSql);
                    stmt.setString(1, email);
                    rs = stmt.executeQuery();
                    rs.next();
                    int existe_email = rs.getInt(1);
                    rs.close();
                    stmt.close();

                    if (existe_email > 0) {
                        msg = "<div class='alert alert-danger'>Já existe um utilizador com esse email!</div>";
                    } else {
                        // Se passou todas as verificações, inserir novo utilizador na tabela
                        String insertUserSql = "INSERT INTO utilizador (nome_utilizador, password, nome_completo, data_nascimento, email, telemovel, tipo_utilizador) VALUES (?, ?, ?, ?, ?, ?, ?)";
                        stmt = conn.prepareStatement(insertUserSql, Statement.RETURN_GENERATED_KEYS);

                        stmt.setString(1, nome_utilizador);
                        stmt.setString(2, hashedPassword);
                        stmt.setString(3, nome_completo);
                        
                        // Se data de nascimento não estiver vazia, converte para java.sql.Date
                        if (data_nascimento != null && !data_nascimento.isEmpty()) {
                            stmt.setDate(4, Date.valueOf(data_nascimento));
                        } else {
                            stmt.setNull(4, java.sql.Types.DATE);
                        }
                        stmt.setString(5, email);
                        stmt.setString(6, telemovel);
                        stmt.setInt(7, tipo_utilizador);

                        if (stmt.executeUpdate() > 0) {
                            // Se o utilizador é do tipo cliente (1), criar automaticamente uma carteira associada com saldo 0
                            if (tipo_utilizador == 1) {
                                rs = stmt.getGeneratedKeys();
                                if (rs.next()) {
                                    int new_id_utilizador = rs.getInt(1);
                                    String insertWalletSql = "INSERT INTO carteira (id_carteira, saldo) VALUES (?, 0)";
                                    stmt_carteira = conn.prepareStatement(insertWalletSql);
                                    stmt_carteira.setInt(1, new_id_utilizador);
                                    stmt_carteira.executeUpdate();
                                    stmt_carteira.close();
                                }
                                rs.close();
                            }
                            // Mensagem de sucesso após criação do utilizador
                            msg = "<div class='alert alert-success'>Utilizador criado com sucesso!</div>";
                        } else {
                            // Caso ocorra erro na inserção
                            msg = "<div class='alert alert-danger'>Erro ao criar utilizador.</div>";
                        }
                        stmt.close();
                    }
                }
            }

        } catch (ClassNotFoundException e) {
            // Caso o driver JDBC não seja encontrado
            System.err.println("JDBC Driver not found: " + e.getMessage());
            msg = "<div class='alert alert-danger'>Erro interno do servidor: driver de base de dados não encontrado.</div>";
        } catch (SQLException e) {
            // Caso ocorra erro na base de dados
            System.err.println("Database error: " + e.getMessage());
            msg = "<div class='alert alert-danger'>Erro no servidor: " + e.getMessage() + "</div>";
        } finally {
            // Fechar recursos JDBC para evitar leaks
            try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
            try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
            try { if (stmt_carteira != null) stmt_carteira.close(); } catch (SQLException e) { /* Log error */ }
        }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Criar Utilizador</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="perfil_cliente.css" rel="stylesheet"> <%-- Adjust path if necessary --%>
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="utilizadores_admin.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-5" style="max-width: 600px;">
        <h2 class="mb-4">Criar Novo Utilizador</h2>
        <%= msg %> <%-- Display messages here --%>
        <form method="post">
            <div class="mb-3">
                <label for="tipo_utilizador" class="form-label">Tipo de Utilizador</label>
                <select class="form-select" id="tipo_utilizador" name="tipo_utilizador" required>
                    <option value="1">Cliente</option>
                    <option value="2">Funcionário</option>
                    <option value="3">Admin</option>
                </select>
            </div>
            <div class="mb-3">
                <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" required>
            </div>
            <div class="mb-3">
                <label for="password" class="form-label">Palavra-passe</label>
                <input type="password" class="form-control" id="password" name="password" required>
            </div>
            <div class="mb-3">
                <label for="nome_completo" class="form-label">Nome Completo</label>
                <input type="text" class="form-control" id="nome_completo" name="nome_completo" required>
            </div>
            <div class="mb-3">
                <label for="data_nascimento" class="form-label">Data de Nascimento</label>
                <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" required max="<%= getCurrentDate() %>">
            </div>
            <div class="mb-3">
                <label for="email" class="form-label">Email</label>
                <input type="email" class="form-control" id="email" name="email" required>
            </div>
            <div class="mb-3">
                <label for="telemovel" class="form-label">Telemóvel</label>
                <input type="text"
                       class="form-control"
                       id="telemovel"
                       name="telemovel"
                       required
                       pattern="[0-9]{9}" <%-- Changed from \d{9} to [0-9]{9} for broader browser compatibility --%>
                       maxlength="9"
                       inputmode="numeric">
            </div>
            <button type="submit" class="btn btn-primary w-100">Criar Utilizador</button>
        </form>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-5">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>