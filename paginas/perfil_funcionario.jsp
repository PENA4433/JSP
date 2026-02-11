<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\perfil_funcionario.jsp --%>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    // Verifica se o atributo "id_utilizador" da sessão é nulo (utilizador não está autenticado)
    // OU se o atributo "tipo_utilizador" da sessão é nulo (não foi definido o tipo de utilizador)
    // OU se o tipo de utilizador não é igual a 2 (ou seja, não é funcionário)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(2)) {
        response.sendRedirect("login.jsp"); // Redireciona o utilizador para a página de login, caso a verificação falhe
        return; // Interrompe imediatamente a execução do restante código da página
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Gestão</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="perfil_funcionario.css"> <%-- Ensure this CSS file exists or embed styles --%>
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="menu_funcionario.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <section class="bg-primary text-white"> <h2>Escolha uma opção</h2>
        <div class="options">
            <a href="visualizar_dados_perfil_funcionario.jsp" class="btn">Visualizar Dados do Perfil</a>
            <a href="editar_perfil_funcionario.jsp" class="btn">Editar Perfil</a>
            <a href="gerir_bilhetes_funcionario.jsp" class="btn">Gerir Bilhetes</a>
            <a href="comprar_bilhete_funcionario.jsp" class="btn">Comprar bilhetes</a>
            <a href="criar_utilizador_funcionario.jsp" class="btn">Criar Perfil</a>
            <a href="editar_meu_perfil_funcionario.jsp" class="btn">Editar Meu Perfil</a>
        </div>
    </section>

    <footer class="bg-primary text-white text-center py-3" style = "position: fixed; bottom: 0;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>
</body>

</html>