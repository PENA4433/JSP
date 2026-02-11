<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\gerir_alertas.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.util.HashMap" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Lista para guardar os alertas obtidos da base de dados
    List<Map<String, Object>> alertas = new ArrayList<>();

    try {
        // Só permite acesso se utilizador estiver autenticado e for administrador (tipo_utilizador = 3)
        if (session.getAttribute("id_utilizador") == null 
            || session.getAttribute("tipo_utilizador") == null
            || !session.getAttribute("tipo_utilizador").equals(3)) {
            response.sendRedirect("login.jsp"); // Redireciona para login se não tiver permissões
            return; // Interrompe execução da página JSP
        }

        // Se for método POST e existir parâmetro "mensagem", adiciona um novo alerta
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("mensagem") != null) {
            String mensagem = request.getParameter("mensagem").trim(); // Remove espaços em branco

            if (!mensagem.isEmpty()) {
                // Prepara a inserção do alerta na tabela 'alertas'
                stmt = conn.prepareStatement("INSERT INTO alertas (mensagem, data_criado) VALUES (?, NOW())");
                stmt.setString(1, mensagem);
                stmt.executeUpdate(); // Executa inserção
                stmt.close();

                // Redireciona para a mesma página para evitar reenvio do formulário ao atualizar
                response.sendRedirect("gerir_alertas.jsp");
                return; // Para execução após o redirecionamento
            }
        }

        // Se existir parâmetro 'apagar' na query string, elimina o alerta com o ID indicado
        if (request.getParameter("apagar") != null) {
            int id = 0;
            try {
                id = Integer.parseInt(request.getParameter("apagar")); // Converte o parâmetro para inteiro
            } catch (NumberFormatException e) {
                // Caso o ID não seja válido, regista erro no log do servidor mas continua
                System.err.println("ID inválido para apagar alerta: " + request.getParameter("apagar"));
            }

            if (id > 0) {
                // Prepara e executa a eliminação do alerta
                stmt = conn.prepareStatement("DELETE FROM alertas WHERE id = ?");
                stmt.setInt(1, id);
                stmt.executeUpdate();
                stmt.close();

                // Redireciona para a mesma página para refletir alterações e limpar parâmetro GET
                response.sendRedirect("gerir_alertas.jsp");
                return; // Para execução após o redirecionamento
            }
        }

        // Consulta para obter todos os alertas, ordenados do mais recente para o mais antigo
        stmt = conn.prepareStatement("SELECT id, mensagem, data_criado FROM alertas ORDER BY data_criado DESC");
        rs = stmt.executeQuery();

        // Itera pelos resultados, criando mapas para cada alerta e adicionando à lista
        while (rs.next()) {
            Map<String, Object> alerta = new HashMap<>();
            alerta.put("id", rs.getInt("id")); // ID do alerta
            alerta.put("mensagem", rs.getString("mensagem")); // Mensagem do alerta
            alerta.put("data_criado", rs.getTimestamp("data_criado")); // Data de criação
            alertas.add(alerta); // Adiciona à lista de alertas
        }
        rs.close();
        stmt.close();

    // Bloco catch para ClassNotFoundException removido pois não é lançado aqui
    } catch (SQLException e) {
        // Em caso de erro na BD, mostra alerta e imprime stacktrace para debugging
        out.println("<script>alert('Falha na conexão ou operação com a base de dados: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } finally {
        // Fecha ResultSet e PreparedStatement para evitar leaks de recursos
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <title>Gerir Alertas</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <style>
        body { font-family: 'Arial', sans-serif; background-color: #f8f9fa; }
        header { background-color: #0d6efd; color: white; padding: 10px 0 8px 0; text-align: center; }
        header h1 { font-size: 2em; font-weight: 600; letter-spacing: 2px; margin-bottom: 0; }
        .nav-link { color: white !important; }
        .container { margin-bottom: 80px; }
        .alerta { background: #fff3cd; border: 1px solid #ffeeba; padding: 10px 15px; border-radius: 5px; margin-bottom: 10px; }
        .btn-felixbus {
            background: #0d6efd;
            color: #fff;
            font-weight: bold;
            border: none;
            border-radius: 0 5px 5px 0;
            transition: background 0.2s;
        }
        .btn-felixbus:hover {
            background: #084298;
            color: #fff;
        }
        footer { background-color: #0d6efd; position: fixed; width: 100%; bottom: 0; }
        footer p { margin: 0; }
        @media (max-width: 768px) {
            .nav-link { font-size: 1em; }
            header h1 { font-size: 1.3em; }
            .container { margin-bottom: 120px; }
        }
    </style>
</head>
<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="alertas.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>
    <div class="container mt-5">
        <h2>Gerir Alertas Globais</h2>
        <form method="post" class="mb-4">
            <div class="input-group">
                <input type="text" name="mensagem" class="form-control" placeholder="Nova mensagem de alerta..." maxlength="255" required>
                <button type="submit" class="btn btn-felixbus">Adicionar Alerta</button>
            </div>
        </form>
        <h4>Alertas Atuais</h4>
        <% if (alertas.size() > 0) { %>
            <% for (Map<String, Object> alerta : alertas) { %>
                <div class="alerta d-flex justify-content-between align-items-center">
                    <span><%= (String) alerta.get("mensagem") %></span>
                    <a href="?apagar=<%= (Integer) alerta.get("id") %>" class="btn btn-sm btn-danger" onclick="return confirm('Apagar este alerta?')">Apagar</a>
                </div>
            <% } %>
        <% } else { %>
            <div class="alert alert-info">Nenhum alerta ativo.</div>
        <% } %>
        <a href="menu_admin.jsp" class="btn btn-secondary mt-3">Voltar ao menu</a>
    </div>
    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>