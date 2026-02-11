<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\login.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.nio.charset.StandardCharsets" %>

<%!
    // Método auxiliar para gerar hash MD5 de uma string
    public static String generateMD5(String data) {
        try {
            // Obter a instância do algoritmo MD5
            MessageDigest digest = MessageDigest.getInstance("MD5");
            // Gerar o hash da string, convertendo para bytes UTF-8
            byte[] hash = digest.digest(data.getBytes(StandardCharsets.UTF_8));
            StringBuilder hexString = new StringBuilder();

            // Converter cada byte em formato hexadecimal
            for (byte b : hash) {
                String hex = Integer.toHexString(0xff & b);
                // Se o valor hexadecimal tiver apenas 1 dígito, adicionar um zero à esquerda
                if (hex.length() == 1) hexString.append('0');
                hexString.append(hex);
            }

            return hexString.toString(); // Retornar o hash MD5 em string hexadecimal
        } catch (Exception ex) {
            ex.printStackTrace();
            return null; // Em caso de erro, retornar null
        }
    }
%>

<%
    PreparedStatement stmt = null; // Para executar queries preparadas
    ResultSet rs = null; // Para guardar resultados das queries

    // Só processa se o método HTTP for POST (envio de formulário)
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        // Obter dados enviados pelo formulário
        String username = request.getParameter("username");
        String plainPassword = request.getParameter("password"); // Password em texto plano

        try {
            // Query para obter dados do utilizador pelo nome de utilizador
            String sql = "SELECT id_utilizador, password, tipo_utilizador FROM utilizador WHERE nome_utilizador = ?";
            stmt = conn.prepareStatement(sql);
            stmt.setString(1, username);
            rs = stmt.executeQuery();

            if (rs.next()) { 
                // Utilizador encontrado
                String hashedPasswordFromDb = rs.getString("password"); // Password guardada na BD
                String hashedPassword = generateMD5(plainPassword); // Hash da password fornecida

                // Verificar se a password fornecida (hash) corresponde à da BD
                if (hashedPassword != null && hashedPassword.equals(hashedPasswordFromDb)) {
                    // Password correta: criar sessão para o utilizador
                    session.setAttribute("id_utilizador", rs.getInt("id_utilizador"));
                    session.setAttribute("tipo_utilizador", rs.getInt("tipo_utilizador"));

                    // Redirecionar com base no tipo de utilizador
                    int tipo_utilizador = rs.getInt("tipo_utilizador");
                    switch (tipo_utilizador) {
                        case 1: // Cliente
                            response.sendRedirect("menu_cliente.jsp");
                            break;
                        case 2: // Funcionário
                            response.sendRedirect("menu_funcionario.jsp");
                            break;
                        case 3: // Administrador
                            response.sendRedirect("menu_admin.jsp");
                            break;
                        default:
                            // Tipo desconhecido - redirecionar para página inicial
                            response.sendRedirect("index.jsp");
                            break;
                    }
                    return; // Parar execução após redirecionar
                } else {
                    // Password incorreta
                    out.println("<script>alert('Senha incorreta.'); window.location.href = 'login.jsp';</script>");
                }
            } else {
                // Utilizador não encontrado na BD
                out.println("<script>alert('Utilizador não encontrado.'); window.location.href = 'login.jsp';</script>");
            }

        } catch (SQLException e) {
            // Em caso de erro na BD, mostrar alerta e logar erro no servidor
            System.err.println("Database error: " + e.getMessage());
            out.println("<script>alert('Erro no servidor ao tentar iniciar sessão.'); window.location.href = 'login.jsp';</script>");
        } finally {
            // Fechar recursos para evitar leaks
            try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
            try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
        }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Login</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="login.css"> <%-- Ensure this CSS file exists or embed styles --%>
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="index.jsp">Início</a></li>
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="inicia_sessao.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-5">
        <div class="row justify-content-center">
            <div class="col-md-6">
                <div class="card">
                    <div class="card-header">
                        Iniciar Sessão
                    </div>
                    <div class="card-body">
                        <form method="post">
                            <div class="mb-3">
                                <label for="username" class="form-label">Nome de Utilizador</label>
                                <input type="text" class="form-control" id="username" name="username" required>
                            </div>
                            <div class="mb-3">
                                <label for="password" class="form-label">Senha</label>
                                <input type="password" class="form-control" id="password" name="password" required>
                            </div>
                            <button type="submit" class="btn btn-primary w-100">Entrar</button>
                        </form>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>
</body>

</html>