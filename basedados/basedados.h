<%@ page import="java.sql.Connection" %>
<%@ page import="java.sql.DriverManager" %>
<%@ page import="java.sql.SQLException" %>

<%
    String host = "jdbc:mysql://localhost:3306/";
    String dbname = "felixbus";
    String user = "root";
    String pass = "";

    Connection conn = null;

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        // Adiciona os parâmetros de encoding à ligação:
        String url = host + dbname + "?useUnicode=true&characterEncoding=UTF-8";
        conn = DriverManager.getConnection(url, user, pass);
        // Opcional: para debug, pode remover em produção
        // out.println("Conexão estabelecida com sucesso!");
    } catch (ClassNotFoundException e) {
        out.println("Erro: Driver JDBC do MySQL não encontrado. Certifique-se de que o JAR do MySQL Connector/J está no classpath.");
        e.printStackTrace();
    } catch (SQLException e) {
        out.println("Falha na conexão com a base de dados: " + e.getMessage());
        e.printStackTrace();
    }
%>