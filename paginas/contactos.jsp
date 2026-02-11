<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\contactos.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="java.time.LocalDateTime" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null;
    String alertMessage = ""; // Variável para armazenar mensagens de alerta para o utilizador

    // Processar submissão do formulário apenas se o método for POST
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        // Obter os parâmetros enviados pelo formulário
        String nome = request.getParameter("nome");
        String email = request.getParameter("email");
        String mensagem = request.getParameter("mensagem");

        try {

            // Preparar a consulta SQL para inserir os dados na tabela "contacto"
            String sql = "INSERT INTO contacto (nome, email_contacto, mensagem, data_envio) VALUES (?, ?, ?, ?)";
            stmt = conn.prepareStatement(sql);

            if (stmt != null) {
                // Definir os parâmetros da consulta, evitando SQL Injection
                stmt.setString(1, nome);
                stmt.setString(2, email);
                stmt.setString(3, mensagem);
                // Usar o timestamp atual (equivalente a NOW() no MySQL)
                stmt.setTimestamp(4, Timestamp.valueOf(LocalDateTime.now()));

                // Executar a inserção
                if (stmt.executeUpdate() > 0) {
                    alertMessage = "Mensagem enviada com sucesso!";
                    // Redirecionar para evitar que o formulário seja reenviado ao atualizar a página
                    response.setHeader("Refresh", "0; URL=contactos.jsp");
                    return; // Interromper a execução para garantir o redirecionamento
                } else {
                    alertMessage = "Erro ao enviar a mensagem. Por favor, tente novamente.";
                }
            } else {
                alertMessage = "Erro na preparação da consulta SQL.";
            }

        } catch (SQLException e) {
            // Tratar erros de SQL e conexão
            alertMessage = "Falha na conexão ou operação com a base de dados: " + e.getMessage();
            e.printStackTrace(); // Imprimir erro no console para debug
        } finally {
            // Fechar o PreparedStatement para libertar recursos
            try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
        }
        // Mostrar a mensagem de alerta na página via JavaScript
        out.println("<script>alert('" + alertMessage + "');</script>");
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Contactos</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="contactos.css">
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="index.jsp">Início</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <main class="container my-5">
        <div class="row">
            <div class="col-md-6">
                <div class="map-container">
                    <iframe
                        src="https://www.google.com/maps/embed?pb=!1m18!1m12!1m3!1d3151.8354345093747!2d144.9537353153168!3d-37.81627974202171!2m3!1f0!2f0!3f0!3m2!1i1024!2i768!4f13.1!3m3!1m2!1s0x6ad642af0f11fd81%3A0xf577d8b3c5b1d8e!2sFederation%20Square!5e0!3m2!1sen!2sau!4v1611815474411!5m2!1sen!2sau"
                        allowfullscreen=""
                        loading="lazy">
                    </iframe>
                </div>
            </div>

            <div class="col-md-6">
                <h2>Contacte-nos</h2>
                <form method="post">
                    <div class="mb-3">
                        <label for="nome" class="form-label">Nome</label>
                        <input type="text" class="form-control" id="nome" name="nome" required>
                    </div>
                    <div class="mb-3">
                        <label for="email" class="form-label">Email</label>
                        <input type="email" class="form-control" id="email" name="email" required>
                    </div>
                    <div class="mb-3">
                        <label for="mensagem" class="form-label">Mensagem</label>
                        <textarea class="form-control" id="mensagem" name="mensagem" rows="5" required></textarea>
                    </div>
                    <button type="submit" class="btn btn-primary w-100">Enviar</button>
                </form>
            </div>
        </div>
    </main>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>