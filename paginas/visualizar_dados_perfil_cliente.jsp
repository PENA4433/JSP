<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\visualizar_dados_perfil_cliente.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para fazer escape de caracteres especiais em HTML
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return ""; // Se o texto for nulo ou vazio, retorna string vazia
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;");  // Substitui o '<' pela entidade HTML &lt;
                    break;
                case '>':
                    sb.append("&gt;");  // Substitui o '>' pela entidade HTML &gt;
                    break;
                case '&':
                    sb.append("&amp;"); // Substitui o '&' pela entidade HTML &amp;
                    break;
                case '"':
                    sb.append("&quot;"); // Substitui aspas duplas por &quot;
                    break;
                case '\'':
                    sb.append("&#039;"); // Substitui aspas simples por &#039; (ou &apos; para HTML5)
                    break;
                default:
                    sb.append(c); // Mantém o carácter original
            }
        }
        return sb.toString(); // Retorna o texto escapado pronto para output seguro em HTML
    }
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Variáveis para armazenar dados do utilizador
    String nome_utilizador = "";
    String nome_completo = "";
    String data_nascimento = "";
    String email = "";
    String telemovel = "";

    // Apenas permite acesso se o utilizador estiver autenticado e for cliente (tipo_utilizador == 1)
    if (session.getAttribute("id_utilizador") == null || 
        session.getAttribute("tipo_utilizador") == null || 
        !session.getAttribute("tipo_utilizador").equals(1)) {
        
        response.sendRedirect("login.jsp"); // Redireciona para a página de login se não estiver autenticado ou não for cliente
        return; // Termina a execução para evitar acesso indevido
    }

    // Obtem o ID do utilizador da sessão para filtrar os dados na base de dados
    int id_utilizador = (Integer) session.getAttribute("id_utilizador");

    try {
        // Query SQL para obter os dados do utilizador na tabela 'utilizador'
        String sql = "SELECT nome_utilizador, nome_completo, data_nascimento, email, telemovel FROM utilizador WHERE id_utilizador = ?";
        
        // Prepara a query para evitar SQL Injection
        stmt = conn.prepareStatement(sql);
        stmt.setInt(1, id_utilizador); // Define o parâmetro com o id do utilizador

        // Executa a query
        rs = stmt.executeQuery();

        // Se existir resultado, obtém os dados do utilizador
        if (rs.next()) {
            nome_utilizador = rs.getString("nome_utilizador"); // Nome do utilizador para login
            nome_completo = rs.getString("nome_completo");     // Nome completo
            // Se a data de nascimento for não nula, converte para string, senão fica vazia
            data_nascimento = rs.getDate("data_nascimento") != null ? rs.getDate("data_nascimento").toString() : "";
            email = rs.getString("email");                       // Email do utilizador
            telemovel = rs.getString("telemovel");               // Número de telemóvel
        }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Visualizar Dados do Perfil</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="inicia_sessao.css"> <%-- Ensure this CSS file exists or embed styles --%>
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
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-4">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <%-- <script src="script.js"></script> --%> <%-- Include if you have a custom script.js --%>
</body>

<%
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor ao carregar dados do perfil: " + e.getMessage() + "</div>");
    } finally {
        // Close JDBC resources in a finally block
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>
</html>