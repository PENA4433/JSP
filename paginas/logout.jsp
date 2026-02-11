<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\logout.jsp --%>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@include file="../basedados/basedados.h" %>

<%
    if (session != null) {
        // Isto remove todos os atributos da sessão e depois invalida a sessão
        session.invalidate();
    }

    // Redirecionar para a página inicial ou página de login
    response.sendRedirect("index.jsp");
    
    return;
%>