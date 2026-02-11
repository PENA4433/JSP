<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\criar_utilizador_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.math.BigInteger" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres HTML (equivalente a htmlspecialchars do PHP)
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
                    sb.append("&#039;"); // Ou &apos; para HTML5
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

    // Método auxiliar para calcular hash MD5 (equivalente a md5() do PHP)
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] messageDigest = md.digest(input.getBytes());
            BigInteger no = new BigInteger(1, messageDigest);
            String hashtext = no.toString(16);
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

    String msg = ""; // Mensagem para sucesso ou erro

    // Permite acesso apenas se estiver logado e for funcionário (tipo_utilizador == 2)
    if (session.getAttribute("id_utilizador") == null 
        || session.getAttribute("tipo_utilizador") == null 
        || !session.getAttribute("tipo_utilizador").equals(2)) {
        // Se não for funcionário ou não estiver logado, redireciona para a página de login
        response.sendRedirect("login.jsp");
        return; // Interrompe execução para evitar acesso indevido
    }

    // Processar submissão do formulário apenas se o método for POST
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        // Obter dados do formulário, usando trim para remover espaços em branco nas extremidades
        String nome_utilizador = request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador").trim() : "";
        String password = request.getParameter("password") != null ? request.getParameter("password").trim() : "";
        int tipo_utilizador = 1; // Sempre forçar tipo 1, que corresponde a cliente

        String nome_completo = request.getParameter("nome_completo") != null ? request.getParameter("nome_completo").trim() : "";
        String data_nascimento = request.getParameter("data_nascimento");
        String email = request.getParameter("email") != null ? request.getParameter("email").trim() : "";
        String telemovel = request.getParameter("telemovel") != null ? request.getParameter("telemovel").trim() : "";

        try {
            // 1. Verificar se o nome de utilizador já existe
            String checkUsernameSql = "SELECT COUNT(*) FROM utilizador WHERE nome_utilizador = ?";
            stmt = conn.prepareStatement(checkUsernameSql);
            stmt.setString(1, nome_utilizador);
            rs = stmt.executeQuery();
            rs.next();
            int existe_nome = rs.getInt(1);
            rs.close();
            stmt.close();

            if (existe_nome > 0) {
                // Nome de utilizador já existe, mensagem de erro
                msg = "<div class='alert alert-danger'>Já existe um utilizador com esse nome!</div>";
            } else {
                // 2. Verificar se o telemóvel já existe
                String checkTelemovelSql = "SELECT COUNT(*) FROM utilizador WHERE telemovel = ?";
                stmt = conn.prepareStatement(checkTelemovelSql);
                stmt.setString(1, telemovel);
                rs = stmt.executeQuery();
                rs.next();
                int existe_telemovel = rs.getInt(1);
                rs.close();
                stmt.close();

                if (existe_telemovel > 0) {
                    // Telemóvel já existe, mensagem de erro
                    msg = "<div class='alert alert-danger'>Já existe um utilizador com esse telemóvel!</div>";
                } else {
                    // 3. Verificar se o email já existe
                    String checkEmailSql = "SELECT COUNT(*) FROM utilizador WHERE email = ?";
                    stmt = conn.prepareStatement(checkEmailSql);
                    stmt.setString(1, email);
                    rs = stmt.executeQuery();
                    rs.next();
                    int existe_email = rs.getInt(1);
                    rs.close();
                    stmt.close();

                    if (existe_email > 0) {
                        // Email já existe, mensagem de erro
                        msg = "<div class='alert alert-danger'>Já existe um utilizador com esse email!</div>";
                    } else {
                        // Inserir o pedido de criação de utilizador na tabela "validacoes"
                        String insertValidacaoSql = "INSERT INTO validacoes (nome_utilizador, password, nome_completo, data_nascimento, email, telemovel) VALUES (?, ?, ?, ?, ?, ?)";
                        stmt = conn.prepareStatement(insertValidacaoSql);

                        stmt.setString(1, nome_utilizador);
                        stmt.setString(2, password); // Password está em texto plano (idealmente hash depois)
                        stmt.setString(3, nome_completo);
                        if (data_nascimento != null && !data_nascimento.isEmpty()) {
                            stmt.setDate(4, Date.valueOf(data_nascimento));
                        } else {
                            stmt.setNull(4, java.sql.Types.DATE);
                        }
                        stmt.setString(5, email);
                        stmt.setString(6, telemovel);

                        // Executar inserção e verificar sucesso
                        if (stmt.executeUpdate() > 0) {
                            msg = "<div class='alert alert-success'>Pedido de criação enviado para validação!</div>";
                        } else {
                            msg = "<div class='alert alert-danger'>Erro ao submeter pedido de validação.</div>";
                        }
                        stmt.close();
                    }
                }
            }

        } catch (SQLException e) {
            // Em caso de erro de base de dados, mostrar mensagem e logar erro no console
            System.err.println("Database error: " + e.getMessage());
            msg = "<div class='alert alert-danger'>Erro no servidor: " + e.getMessage() + "</div>";
        } finally {
            // Fechar recursos JDBC para evitar leaks
            try { if (rs != null) rs.close(); } catch (SQLException e) { /* Ignorar erro */ }
            try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Ignorar erro */ }
            try { if (stmt_carteira != null) stmt_carteira.close(); } catch (SQLException e) { /* Ignorar erro */ }
        }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Criar Cliente</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="perfil_cliente.css" rel="stylesheet"> <%-- Adjust path if necessary --%>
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

    <div class="container mt-5" style="max-width: 600px;">
        <h2 class="mb-4">Criar Novo Cliente</h2>
        <%= msg %> <%-- Display messages here --%>
        <form method="post">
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
            <button type="submit" class="btn btn-primary w-100">Criar Cliente</button>
        </form>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-5" style = "position: relative; bottom: 0; margin-top: 20px;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>