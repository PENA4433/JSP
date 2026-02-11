<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\registo.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.nio.charset.StandardCharsets" %>
<%@ page import="java.net.URLEncoder" %>

<%!
// Método auxiliar para gerar o hash MD5 de uma string
public static String generateMD5(String data) {
    try {
        // Cria uma instância do algoritmo MD5
        MessageDigest digest = MessageDigest.getInstance("MD5");
        
        // Converte os dados para bytes e gera o hash
        byte[] hash = digest.digest(data.getBytes(StandardCharsets.UTF_8));
        
        // Constrói a string hexadecimal a partir dos bytes do hash
        StringBuilder hexString = new StringBuilder();
        for (byte b : hash) {
            String hex = Integer.toHexString(0xff & b); // Garante que o byte seja tratado como positivo
            if (hex.length() == 1) hexString.append('0'); // Adiciona zero à esquerda se necessário
            hexString.append(hex);
        }

        return hexString.toString(); // Devolve o hash MD5 como string hexadecimal
    } catch (Exception ex) {
        ex.printStackTrace(); // Mostra o erro na consola (útil para debugging)
        return null; // Retorna null em caso de erro
    }
}
%>

<%
    // Declaração das variáveis para a base de dados
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Variáveis para mensagens de alerta e redirecionamento
    String alertMessage = "";
    String redirectPage = "";

    // Verifica se o método do pedido é POST (ou seja, o formulário foi submetido)
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        // Obtém os parâmetros enviados pelo formulário
        String username = request.getParameter("username").trim();
        String password = request.getParameter("password").trim(); // Palavra-passe em texto simples
        String nome_completo = request.getParameter("nome_completo").trim();
        String data_nascimento = request.getParameter("data_nascimento").trim();
        String email = request.getParameter("email").trim();
        String telemovel = request.getParameter("telemovel").trim();

        try {
            // Carregamento do driver JDBC e ligação à base de dados - COMENTADO
            // Class.forName("com.mysql.cj.jdbc.Driver");
            // conn = DriverManager.getConnection(host + dbname, user, pass);

            // 1. Validação do número de telemóvel (deve ter exatamente 9 dígitos)
            if (!telemovel.matches("^\\d{9}$")) {
                alertMessage = "O número de telemóvel deve conter exatamente 9 dígitos.";
                redirectPage = "registo.jsp";
            }
            // 2. Validação da data de nascimento (deve ser anterior à data atual)
            else if (new Date(new java.util.Date().getTime()).before(java.sql.Date.valueOf(data_nascimento))) {
                alertMessage = "A data de nascimento deve ser anterior à data atual.";
                redirectPage = "registo.jsp";
            }
            else {
                // 3. Verifica se já existe um utilizador ou registo pendente com o mesmo nome de utilizador, email ou telemóvel
                String checkSql = "SELECT 'utilizador' AS origem FROM utilizador WHERE nome_utilizador = ? OR email = ? OR telemovel = ? " +
                                  "UNION ALL " +
                                  "SELECT 'validacoes' AS origem FROM validacoes WHERE nome_utilizador = ? OR email = ? OR telemovel = ? LIMIT 1";
                stmt = conn.prepareStatement(checkSql);
                stmt.setString(1, username);
                stmt.setString(2, email);
                stmt.setString(3, telemovel);
                stmt.setString(4, username);
                stmt.setString(5, email);
                stmt.setString(6, telemovel);
                rs = stmt.executeQuery();

                if (rs.next()) {
                    // Já existe um utilizador ou registo pendente com os mesmos dados
                    alertMessage = "Já existe um utilizador ou registo pendente com esse nome, email ou telemóvel!";
                    redirectPage = "registo.jsp";
                } else {
                    // 4. Insere os dados na tabela de validações (registos pendentes)
                    String insertSql = "INSERT INTO validacoes (nome_utilizador, password, nome_completo, data_nascimento, email, telemovel) VALUES (?, ?, ?, ?, ?, ?)";
                    stmt = conn.prepareStatement(insertSql);
                    stmt.setString(1, username);
                    stmt.setString(2, password); // Envia password em texto simples (hash será feito na BD)
                    stmt.setString(3, nome_completo);
                    stmt.setString(4, data_nascimento);
                    stmt.setString(5, email);
                    stmt.setString(6, telemovel);

                    // Verifica se o registo foi inserido com sucesso
                    if (stmt.executeUpdate() > 0) {
                        alertMessage = "Registo enviado para validação. Aguarde aprovação do administrador.";
                        redirectPage = "index.jsp"; // Pode ser alterado para login.jsp, se preferires
                    } else {
                        alertMessage = "Erro ao enviar registo para validação.";
                        redirectPage = "registo.jsp";
                    }
                }
            }

        } catch (SQLException e) {
            // Em caso de erro com a base de dados
            System.err.println("Database error: " + e.getMessage());
            alertMessage = "Erro no servidor ao processar o registo: " + e.getMessage();
            redirectPage = "registo.jsp";
        } finally {
            // Fecha os recursos da base de dados
            try { if (rs != null) rs.close(); } catch (SQLException e) { /* Ignorado */ }
            try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Ignorado */ }
        }

        // Atribui os atributos que serão usados em JavaScript para mostrar alerta e redirecionar
        request.setAttribute("alertMessage", alertMessage);
        String encodedRedirectPage = (redirectPage != null && !redirectPage.isEmpty()) ? URLEncoder.encode(redirectPage, "UTF-8") : "";
        request.setAttribute("redirectPage", encodedRedirectPage);
    }

    // Recupera o atributo "alertMessage" (caso exista)
    String alertMessageValue = (String) request.getAttribute("alertMessage");
    if (alertMessageValue == null) {
        alertMessageValue = "";
    }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Registo</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="registo.css"> <%-- Ensure this CSS file exists or embed styles --%>
</head>
<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="inicia_sessao.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <main class="container mt-5">
        <div class="row justify-content-center">
            <div class="col-md-6">
                <div class="card">
                    <div class="card-header">Registar Conta</div>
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
                                <input type="text" class="form-control" id="telemovel" name="telemovel" required pattern="^\d{9}$" maxlength="9" title="O número de telemóvel deve conter exatamente 9 dígitos." inputmode="numeric">
                            </div>
                            <button type="submit" class="btn btn-primary w-100">Registar</button>
                        </form>
                    </div>
                </div>
            </div>
        </div>
    </main>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>
    <script>
        var alertMessage = "<%= alertMessageValue %>";
        var redirectPage = '<%= request.getAttribute("redirectPage") != null ? request.getAttribute("redirectPage") : "" %>';

        if (alertMessage !== "") {
            alert(alertMessage);
            if (redirectPage !== "") {
                window.location.href = redirectPage;
            }
        }
    </script>
</body>
</html>