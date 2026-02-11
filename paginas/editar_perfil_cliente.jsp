<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\editar_perfil_cliente.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.math.BigInteger" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres HTML especiais, semelhante ao htmlspecialchars do PHP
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
                    sb.append("&#039;"); // Código para aspas simples em HTML
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

    // Método auxiliar para calcular o hash MD5 de uma string
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] messageDigest = md.digest(input.getBytes("UTF-8"));
            BigInteger no = new BigInteger(1, messageDigest);
            String hashtext = no.toString(16);
            // Completa o hash com zeros à esquerda até ter 32 caracteres
            while (hashtext.length() < 32) {
                hashtext = "0" + hashtext;
            }
            return hashtext.toLowerCase();
        } catch (Exception e) {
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
    ResultSet rs = null;

    // Variáveis para armazenar dados do utilizador que serão mostrados no formulário
    String nome_utilizador = "";
    String nome_completo = "";
    String data_nascimento = "";
    String email = "";
    String telemovel = "";

    // Controle de sessão e acesso: 
    // Verifica se o utilizador está autenticado e se é do tipo 1 (cliente)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(1)) {
        // Se não estiver autenticado ou não for cliente, redireciona para a página de login
        response.sendRedirect("login.jsp");
        return; // Para a execução do resto da página
    }

    // Obtem o ID do utilizador da sessão
    int id_utilizador = (Integer) session.getAttribute("id_utilizador");

    try {
        // Consulta SQL para obter os dados atuais do utilizador para mostrar no formulário
        String selectSql = "SELECT nome_utilizador, nome_completo, data_nascimento, email, telemovel FROM utilizador WHERE id_utilizador = ?";
        stmt = conn.prepareStatement(selectSql);
        stmt.setInt(1, id_utilizador);
        rs = stmt.executeQuery();

        // Se encontrar o utilizador, carrega os dados nas variáveis
        if (rs.next()) {
            nome_utilizador = rs.getString("nome_utilizador");
            nome_completo = rs.getString("nome_completo");
            // Data de nascimento pode ser null, por isso verifica
            data_nascimento = rs.getDate("data_nascimento") != null ? rs.getDate("data_nascimento").toString() : "";
            email = rs.getString("email");
            telemovel = rs.getString("telemovel");
        }
        rs.close();
        stmt.close();

        // Verifica se o método da requisição é POST (formulário submetido)
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            // Lê os novos valores enviados pelo formulário
            String novo_nome_utilizador = request.getParameter("nome_utilizador");
            String novo_nome_completo = request.getParameter("nome_completo");
            String nova_data_nascimento = request.getParameter("data_nascimento");
            String novo_email = request.getParameter("email");
            String novo_telemovel = request.getParameter("telemovel");
            String password_atual_input = request.getParameter("password");         // Password atual para confirmação
            String nova_password_input = request.getParameter("nova_password");     // Nova password (opcional)

            // Se algum campo novo estiver vazio, mantém o valor antigo para evitar perda de dados
            if (novo_nome_utilizador == null || novo_nome_utilizador.isEmpty()) novo_nome_utilizador = nome_utilizador;
            if (novo_nome_completo == null || novo_nome_completo.isEmpty()) novo_nome_completo = nome_completo;
            if (nova_data_nascimento == null || nova_data_nascimento.isEmpty()) nova_data_nascimento = data_nascimento;
            if (novo_email == null || novo_email.isEmpty()) novo_email = email;
            if (novo_telemovel == null || novo_telemovel.isEmpty()) novo_telemovel = telemovel;

            // Calcula o hash MD5 da password atual introduzida pelo utilizador
            String password_atual_hashed = md5(password_atual_input);

            // Verifica se a password atual corresponde à guardada na base de dados
            String checkPasswordSql = "SELECT password FROM utilizador WHERE id_utilizador = ?";
            stmt = conn.prepareStatement(checkPasswordSql);
            stmt.setInt(1, id_utilizador);
            rs = stmt.executeQuery();
            boolean passwordCorreta = false;
            if (rs.next()) {
                String passwordBD = rs.getString("password");
                passwordCorreta = passwordBD.equals(password_atual_hashed);
            }
            rs.close();
            stmt.close();

            // Validação extra para evitar que o utilizador introduza um hash MD5 como nova password
            if (nova_password_input != null && nova_password_input.matches("^[a-fA-F0-9]{32}$")) {
                out.println("<script>alert('A nova password não pode ser um hash MD5!');</script>");
                passwordCorreta = false; // Impede atualização se esta condição falhar
            }

            // Se a password atual estiver correta, permite atualizar os dados
            if (passwordCorreta) {
                String updateSql;
                if (nova_password_input != null && !nova_password_input.isEmpty()) {
                    // Se foi fornecida uma nova password, atualiza também a password
                    updateSql = "UPDATE utilizador SET nome_utilizador = ?, nome_completo = ?, data_nascimento = ?, email = ?, telemovel = ?, password = ? WHERE id_utilizador = ?";
                    stmt = conn.prepareStatement(updateSql);
                    stmt.setString(1, novo_nome_utilizador);
                    stmt.setString(2, novo_nome_completo);
                    stmt.setString(3, nova_data_nascimento);
                    stmt.setString(4, novo_email);
                    stmt.setString(5, novo_telemovel);
                    stmt.setString(6, nova_password_input); // texto simples (atenção a hash na BD!)
                    stmt.setInt(7, id_utilizador);
                } else {
                    // Atualiza só os dados sem alterar a password
                    updateSql = "UPDATE utilizador SET nome_utilizador = ?, nome_completo = ?, data_nascimento = ?, email = ?, telemovel = ? WHERE id_utilizador = ?";
                    stmt = conn.prepareStatement(updateSql);
                    stmt.setString(1, novo_nome_utilizador);
                    stmt.setString(2, novo_nome_completo);
                    stmt.setString(3, nova_data_nascimento);
                    stmt.setString(4, novo_email);
                    stmt.setString(5, novo_telemovel);
                    stmt.setInt(6, id_utilizador);
                }

                // Executa a atualização e verifica se foi bem-sucedida
                if (stmt.executeUpdate() > 0) {
                    out.println("<script>alert('Perfil atualizado com sucesso!'); window.location.href = 'menu_cliente.jsp';</script>");
                } else {
                    out.println("<script>alert('Erro ao atualizar o perfil. Tente novamente.');</script>");
                }
                stmt.close();
            } else {
                // Caso a password atual esteja incorreta, avisa o utilizador e não atualiza
                out.println("<script>alert('Password atual incorreta. Confirme a sua password para submeter as alterações.');</script>");
            }
        }
    } catch (SQLException e) {
        // Caso ocorra erro na base de dados, mostra uma mensagem na página e escreve no console
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor: " + htmlspecialchars(e.getMessage()) + "</div>");
    } finally {
        // Fecha os recursos JDBC para evitar leaks
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log de erro se necessário */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log de erro se necessário */ }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Editar Perfil</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="editar_perfil_cliente.css">
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="perfil_cliente.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <h2>Editar Perfil</h2>
        <form method="post">
            <div class="mb-3">
                <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" value="<%= htmlspecialchars(nome_utilizador) %>" required>
            </div>
            <div class="mb-3">
                <label for="nome_completo" class="form-label">Nome Completo</label>
                <input type="text" class="form-control" id="nome_completo" name="nome_completo" value="<%= htmlspecialchars(nome_completo) %>">
            </div>
            <div class="mb-3">
                <label for="data_nascimento" class="form-label">Data de Nascimento</label>
                <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" value="<%= htmlspecialchars(data_nascimento) %>" max="<%= getCurrentDate() %>">
            </div>
            <div class="mb-3">
                <label for="email" class="form-label">Email</label>
                <input type="email" class="form-control" id="email" name="email" value="<%= htmlspecialchars(email) %>">
            </div>
            <div class="mb-3">
                <label for="telemovel" class="form-label">Telemóvel</label>
                <input type="text"
                       class="form-control"
                       id="telemovel"
                       name="telemovel"
                       value="<%= htmlspecialchars(telemovel) %>"
                       required
                       pattern="[0-9]{9}"
                       maxlength="9"
                       inputmode="numeric">
            </div>
            <div class="mb-3">
                <label for="password" class="form-label">Confirme a sua Password Atual</label>
                <input type="password" class="form-control" id="password" name="password" required>
            </div>
            <div class="mb-3">
                <label for="nova_password" class="form-label">Nova Password (opcional)</label>
                <input type="password" class="form-control" id="nova_password" name="nova_password">
            </div>
            <button type="submit" class="btn btn-primary">Guardar Alterações</button>
        </form>
    </div>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>