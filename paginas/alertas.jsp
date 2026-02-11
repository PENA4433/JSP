<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="javax.servlet.http.HttpSession" %>

<%
    // Só permite acesso se estiver logado e for admin (tipo_utilizador = 3)
    // Se a sessão não contiver os atributos esperados ou o tipo de utilizador não for 3, redireciona para o login
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Redireciona para a página de login em JSP
        return; // É crucial chamar 'return' para parar a execução do restante do código JSP
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Alertas</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="perfil_cliente.css"> <%-- Mantém o CSS original --%>
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="menu_admin.jsp">Voltar</a></li> <%-- Link atualizado para JSP --%>
                </ul>
            </nav>
        </div>
    </header>

    <section class="bg-primary text-white">
        <h2>Escolha uma opção</h2>
        <div class="options">
            <a href="gerir_promocoes.jsp" class="btn">Gerir Promoções</a> <%-- Link atualizado para JSP --%>
            <a href="gerir_alertas.jsp" class="btn">Gerir Alertas</a> <%-- Link atualizado para JSP --%>
        </div>
    </section>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script> <%-- Mantém o JavaScript original --%>
</body>

</html>