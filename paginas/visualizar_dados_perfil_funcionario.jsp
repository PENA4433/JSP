<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\visualizar_dados_perfil_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres especiais em HTML
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return ""; // Se texto for nulo ou vazio, retorna string vazia
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;");   // Substitui '<' pela entidade HTML &lt;
                    break;
                case '>':
                    sb.append("&gt;");   // Substitui '>' pela entidade HTML &gt;
                    break;
                case '&':
                    sb.append("&amp;");  // Substitui '&' pela entidade HTML &amp;
                    break;
                case '"':
                    sb.append("&quot;"); // Substitui aspas duplas por &quot;
                    break;
                case '\'':
                    sb.append("&#039;"); // Substitui aspas simples por &#039;
                    break;
                default:
                    sb.append(c);        // Mantém o carácter original
            }
        }
        return sb.toString(); // Retorna o texto escapado para uso seguro em HTML
    }
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Variáveis para armazenar dados do utilizador pesquisado
    String nome_utilizador = "";
    String nome_completo = "";
    String data_nascimento = "";
    String email = "";
    String telemovel = "";
    String erro = null; // Variável para armazenar mensagens de erro

    // Só permite acesso se o utilizador estiver autenticado e for administrador (tipo_utilizador == 2)
    if (session.getAttribute("id_utilizador") == null || 
        session.getAttribute("tipo_utilizador") == null || 
        !session.getAttribute("tipo_utilizador").equals(2)) {
        
        response.sendRedirect("login.jsp"); // Redireciona para a página de login se não for admin
        return; // Termina execução para impedir acesso não autorizado
    }

    // Se o método HTTP for POST e o parâmetro "pesquisar" existir
    if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("pesquisar") != null) {
        String pesquisa_utilizador = request.getParameter("nome_utilizador"); // Obtém o nome de utilizador pesquisado

        try {
            // Consulta SQL para obter dados do utilizador pelo nome de utilizador
            // Inclui também o tipo de utilizador para controlo
            String sql = "SELECT nome_utilizador, nome_completo, data_nascimento, email, telemovel, tipo_utilizador FROM utilizador WHERE nome_utilizador = ?";
            stmt = conn.prepareStatement(sql);
            stmt.setString(1, pesquisa_utilizador); // Prepara o parâmetro para evitar SQL Injection
            rs = stmt.executeQuery();

            // Se for encontrado um utilizador com o nome pesquisado
            if (rs.next()) {
                int tipo_utilizador_db = rs.getInt("tipo_utilizador");

                // Só permite visualizar perfis que sejam clientes (tipo_utilizador == 1)
                if (tipo_utilizador_db != 1) {
                    erro = "Só é permitido visualizar perfis de clientes!";
                } else {
                    // Se for cliente, obtém os dados do utilizador para mostrar
                    nome_utilizador = rs.getString("nome_utilizador");
                    nome_completo = rs.getString("nome_completo");
                    data_nascimento = rs.getDate("data_nascimento") != null ? rs.getDate("data_nascimento").toString() : "";
                    email = rs.getString("email");
                    telemovel = rs.getString("telemovel");
                }
            } else {
                erro = "Utilizador não encontrado."; // Caso não exista utilizador com esse nome
            }

        } catch (SQLException e) {
            System.err.println("Database error: " + e.getMessage());
            erro = "Erro no servidor ao carregar dados do perfil: " + e.getMessage(); // Mensagem de erro de base de dados
        } finally {
            // Fecha recursos JDBC para evitar leaks
            try { if (rs != null) rs.close(); } catch (SQLException e) { /* Registar erro se necessário */ }
            try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Registar erro se necessário */ }
        }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Visualizar Dados do Perfil</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="visualizar_dados_perfil_funcionario.css"> <%-- Ensure this CSS file exists or embed styles --%>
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
        <h2 class="mb-4">Pesquisar Utilizador</h2>
        <form method="post" class="mb-4">
            <div class="mb-3">
                <label for="nome_utilizador_input" class="form-label">Nome de Utilizador</label>
                <%-- Use a distinct ID for the input field to avoid conflict with the variable name --%>
                <input type="text" name="nome_utilizador" id="nome_utilizador_input" class="form-control" value="<%= htmlspecialchars(request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador") : "") %>" required>
            </div>
            <button type="submit" name="pesquisar" class="btn btn-primary">Pesquisar</button>
        </form>

        <% if (erro != null) { %>
            <div class="alert alert-danger"><%= erro %></div>
        <% } else if (!nome_utilizador.isEmpty()) { %>
            <div class="card">
                <div class="card-header bg-primary text-white">
                    <h3>Dados do Perfil</h3>
                </div>
                <div class="card-body">
                    <p><strong>Nome de Utilizador:</strong> <%= htmlspecialchars(nome_utilizador) %></p>
                    <p><strong>Nome Completo:</strong> <%= htmlspecialchars(nome_completo) %></p>
                    <p><strong>Data de Nascimento:</strong> <%= htmlspecialchars(data_nascimento) %></p>
                    <p><strong>Email:</strong> <%= htmlspecialchars(email) %></p>
                    <p><strong>Telemóvel:</strong> <%= htmlspecialchars(telemovel) %></p>
                </div>
            </div>
        <% } %>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-4">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>