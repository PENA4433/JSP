<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\meu_perfil_admin.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.math.BigInteger" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar HTML, equivalente a htmlspecialchars no PHP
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
                    sb.append("&#039;"); // ou &apos; para HTML5
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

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
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Inicializa o BCryptPasswordEncoder para hashing seguro de passwords
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Redireciona para a página de login se não for admin
        return; // Para a execução do código
    }

    int id_utilizador = (Integer) session.getAttribute("id_utilizador");
    String msg = "";

    String nome_utilizador = "";
    String email = "";
    String nome_completo = "";
    String data_nascimento = "";
    String telemovel = "";
    String senha_atual_hashed = ""; // Vai guardar a password encriptada da base de dados

    try {
        // Buscar dados atuais do admin
        String selectSql = "SELECT nome_utilizador, email, nome_completo, data_nascimento, telemovel, password FROM utilizador WHERE id_utilizador = ?";
        stmt = conn.prepareStatement(selectSql);
        stmt.setInt(1, id_utilizador);
        rs = stmt.executeQuery();

        if (rs.next()) {
            nome_utilizador = rs.getString("nome_utilizador");
            email = rs.getString("email");
            nome_completo = rs.getString("nome_completo");
            data_nascimento = rs.getString("data_nascimento");
            telemovel = rs.getString("telemovel");
            senha_atual_hashed = rs.getString("password"); // Guarda a password encriptada
        }
        rs.close();
        stmt.close();

        // Tratar pedido POST para atualizar perfil
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("editar") != null) {
            String novo_nome_utilizador = request.getParameter("nome_utilizador").trim();
            String novo_email = request.getParameter("email").trim();
            String novo_nome_completo = request.getParameter("nome_completo").trim();
            String nova_data_nascimento = request.getParameter("data_nascimento").trim();
            String novo_telemovel = request.getParameter("telemovel").trim();
            String password_atual_input = request.getParameter("password_atual").trim();
            String nova_password_plain = request.getParameter("nova_password").trim();

            // Voltar a buscar a password atual da base de dados (boa prática)
            String currentPassSql = "SELECT password FROM utilizador WHERE id_utilizador = ?";
            stmt = conn.prepareStatement(currentPassSql);
            stmt.setInt(1, id_utilizador);
            rs = stmt.executeQuery();
            if (rs.next()) {
                senha_atual_hashed = rs.getString("password");
            }
            rs.close();
            stmt.close();


            // Validar password atual
            // Compara a password em claro com a encriptada armazenada
            if (!md5(password_atual_input).equals(senha_atual_hashed)) {
                msg = "<div class='alert alert-danger'>A palavra-passe atual está incorreta!</div>";
            } else {
                ArrayList<String> campos = new ArrayList<>();
                ArrayList<Object> params = new ArrayList<>(); // Usa Object para suportar tipos diferentes

                boolean dados_diferentes = false;

                // Verificar e atualizar nome de utilizador
                if (!novo_nome_utilizador.isEmpty() && !novo_nome_utilizador.equals(nome_utilizador)) {
                    // Verificar se o nome de utilizador já existe para outro utilizador
                    String checkUserSql = "SELECT COUNT(*) FROM utilizador WHERE nome_utilizador = ? AND id_utilizador != ?";
                    stmt = conn.prepareStatement(checkUserSql);
                    stmt.setString(1, novo_nome_utilizador);
                    stmt.setInt(2, id_utilizador);
                    rs = stmt.executeQuery();
                    if (rs.next() && rs.getInt(1) > 0) {
                        msg = "<div class='alert alert-danger'>Já existe um utilizador com esse nome!</div>";
                    } else {
                        campos.add("nome_utilizador=?");
                        params.add(novo_nome_utilizador);
                        dados_diferentes = true;
                    }
                    rs.close();
                    stmt.close();
                }

                // Se não houver erro no nome de utilizador, continua a verificar os outros campos
                if (msg.isEmpty()) {
                    // Verificar e atualizar email
                    if (!novo_email.isEmpty() && !novo_email.equals(email)) {
                        campos.add("email=?");
                        params.add(novo_email);
                        dados_diferentes = true;
                    }

                    // Verificar e atualizar nome completo
                    if (!novo_nome_completo.isEmpty() && !novo_nome_completo.equals(nome_completo)) {
                        campos.add("nome_completo=?");
                        params.add(novo_nome_completo);
                        dados_diferentes = true;
                    }

                    // Verificar e atualizar data de nascimento
                    if (!nova_data_nascimento.isEmpty() && !nova_data_nascimento.equals(data_nascimento)) {
                        campos.add("data_nascimento=?");
                        params.add(nova_data_nascimento);
                        dados_diferentes = true;
                    }

                    // Verificar e atualizar telemóvel
                    if (!novo_telemovel.isEmpty() && !novo_telemovel.equals(telemovel)) {
                        campos.add("telemovel=?");
                        params.add(novo_telemovel);
                        dados_diferentes = true;
                    }

                    // Verificar e atualizar password
                    if (!nova_password_plain.isEmpty()) {
                        if (password_atual_input.equals(nova_password_plain)) {
                            msg = "<div class='alert alert-warning'>A nova palavra-passe é igual à atual!</div>";
                        } else {
                            campos.add("password=?");
                            params.add(nova_password_plain); // <-- sem hash!
                            dados_diferentes = true;
                        }
                    }
                }


                if (dados_diferentes && msg.isEmpty()) {
                    StringBuilder updateSqlBuilder = new StringBuilder("UPDATE utilizador SET ");
                    for (int i = 0; i < campos.size(); i++) {
                        updateSqlBuilder.append(campos.get(i));
                        if (i < campos.size() - 1) {
                            updateSqlBuilder.append(", ");
                        }
                    }
                    updateSqlBuilder.append(" WHERE id_utilizador=?");

                    stmt = conn.prepareStatement(updateSqlBuilder.toString());

                    // Define parâmetros para a instrução update
                    for (int i = 0; i < params.size(); i++) {
                        Object param = params.get(i);
                        if (param instanceof String) {
                            stmt.setString(i + 1, (String) param);
                        } else if (param instanceof Integer) {
                            stmt.setInt(i + 1, (Integer) param);
                        }
                    }
                    stmt.setInt(params.size() + 1, id_utilizador); // Último parâmetro é o id_utilizador

                    if (stmt.executeUpdate() > 0) {
                        // Atualiza as variáveis locais após update bem-sucedido
                        nome_utilizador = novo_nome_utilizador.isEmpty() ? nome_utilizador : novo_nome_utilizador;
                        email = novo_email.isEmpty() ? email : novo_email;
                        nome_completo = novo_nome_completo.isEmpty() ? nome_completo : novo_nome_completo;
                        data_nascimento = nova_data_nascimento.isEmpty() ? data_nascimento : nova_data_nascimento;
                        telemovel = novo_telemovel.isEmpty() ? telemovel : novo_telemovel;
                        if (!nova_password_plain.isEmpty()) {
                            senha_atual_hashed = nova_password_plain; // Atualiza só a variável local, se precisares
                        }

                        msg = "<div class='alert alert-success'>Perfil atualizado com sucesso!</div>";
                    } else {
                        msg = "<div class='alert alert-danger'>Erro ao atualizar perfil: Nenhuma alteração efetuada ou erro na base de dados.</div>";
                    }
                    stmt.close();
                } else if (msg.isEmpty()) {
                    msg = "<div class='alert alert-info'>Nenhuma alteração efetuada.</div>";
                }
            }
        }
    } catch (SQLException e) {
        System.err.println("Erro na base de dados: " + e.getMessage());
        msg = "<div class='alert alert-danger'>Erro no servidor ao carregar/atualizar perfil.</div>";
    } finally {
        // Fecha os recursos na cláusula finally
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Registar erro */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Registar erro */ }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Meu Perfil</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="editar_perfil_funcionario.css"> <%-- Ensure this CSS file exists or embed styles --%>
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

    <div class="container mt-4" style="max-width: 600px;">
        <h2>Editar Meu Perfil</h2>
        <%= msg %> <%-- Display messages here --%>
        <form method="post">
            <div class="mb-3">
                <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" value="<%= htmlspecialchars(nome_utilizador) %>">
            </div>
            <div class="mb-3">
                <label for="email" class="form-label">Email</label>
                <input type="email" class="form-control" id="email" name="email" value="<%= htmlspecialchars(email) %>">
            </div>
            <div class="mb-3">
                <label for="nome_completo" class="form-label">Nome Completo</label>
                <input type="text" class="form-control" id="nome_completo" name="nome_completo" value="<%= htmlspecialchars(nome_completo) %>">
            </div>
            <div class="mb-3">
                <label for="data_nascimento" class="form-label">Data de Nascimento</label>
                <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" value="<%= htmlspecialchars(data_nascimento) %>">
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
                <label for="nova_password" class="form-label">Nova Palavra-passe (opcional)</label>
                <input type="password" class="form-control" id="nova_password" name="nova_password">
            </div>
            <div class="mb-3">
                <label for="password_atual" class="form-label">Palavra-passe Atual <span class="text-danger">*</span></label>
                <input type="password" class="form-control" id="password_atual" name="password_atual" required>
            </div>
            <button type="submit" name="editar" class="btn btn-primary">Guardar Alterações</button>
        </form>
    </div>

    <footer class="bg-primary text-white text-center py-3" style="position: relative;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>