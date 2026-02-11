<%@ page import="javax.servlet.http.HttpSession" %>
 <%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    // Obtém a sessão atual do utilizador (se já existir) ou cria uma nova
    HttpSession session = request.getSession();

    // Verifica se o utilizador está autenticado e se tem o tipo de utilizador igual a 3 (administrador)
    if (session.getAttribute("id_utilizador") == null ||                      // Se não existir ID de utilizador (não está autenticado)
        session.getAttribute("tipo_utilizador") == null ||                   // Ou se não estiver definido o tipo de utilizador
        !session.getAttribute("tipo_utilizador").equals(3)) {                // Ou se o tipo de utilizador não for 3 (administrador)

        // Redireciona o utilizador para a página de login
        response.sendRedirect("login.jsp");

        return;
    }
%>

 <!DOCTYPE html>
 <html lang="pt">

 <head>
     <meta charset="UTF-8">
     <meta name="viewport" content="width=device-width, initial-scale=1.0">
     <title>FelixBus - Perfil</title>
     <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
     <link rel="stylesheet" href="perfil_cliente.css"> <%-- Ensure this CSS file exists or embed styles --%>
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

     <section class="bg-primary text-white"> <h2>Escolha uma opção</h2>
         <div class="options">
             <a href="criar_utilizadores_admin.jsp" class="btn">Criar Utilizadores</a>
             <a href="editar_perfil_admin.jsp" class="btn">Editar Perfis</a>
             <a href="gerir_utilizadores_admin.jsp" class="btn">Gerir Utilizadores</a>
         </div>
     </section>

     <footer class="bg-primary text-white text-center py-3">
         <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
     </footer>

     <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
     <script src="script.js"></script> <%-- Ensure this JS file exists or remove if not needed --%>
 </body>

 </html>