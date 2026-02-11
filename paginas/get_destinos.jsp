<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\get_destinos.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="com.google.gson.Gson" %> <%-- Import Gson library for JSON conversion --%>
<%@ page language="java" contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>
<%
    // Set content type to JSON
    response.setContentType("application/json");
    response.setCharacterEncoding("UTF-8");

    /*
     // Database configurations - Adjust these to your database settings
     String host = "jdbc:mysql://localhost:3306/";
     String dbname = "felixbus";
     String user = "root";
     String pass = "";

     Connection conn = null;
     */
    PreparedStatement stmt = null;
    ResultSet rs = null;
    List<String> destinos = new ArrayList<>();
    Gson gson = new Gson(); // Initialize Gson object for JSON conversion

    String origem = request.getParameter("origem");

    if (origem == null || origem.trim().isEmpty()) {
        // Return an empty JSON array or an error message if origin is not provided
        out.print(gson.toJson(destinos));
        return;
    }

    try {
        // Load the JDBC driver
        //Class.forName("com.mysql.cj.jdbc.Driver");
        // Establish connection
        //conn = DriverManager.getConnection(host + dbname, user, pass);

        // Prepare SQL statement to prevent SQL injection
        String query = "SELECT DISTINCT local_destino FROM rota WHERE local_origem = ?";
        stmt = conn.prepareStatement(query);
        stmt.setString(1, origem);

        // Execute query
        rs = stmt.executeQuery();

        // Fetch results
        while (rs.next()) {
            destinos.add(rs.getString("local_destino"));
        }

    } catch (ClassNotFoundException e) {
        // Log the exception for debugging
        System.err.println("JDBC Driver not found: " + e.getMessage());
        // You might want to send an error JSON in a real application
        // out.print("{\"error\": \"Database driver not found.\"}");
    } catch (SQLException e) {
        // Log the exception
        System.err.println("Database error: " + e.getMessage());
        // You might want to send an error JSON in a real application
        // out.print("{\"error\": \"Database query failed.\"}");
    } finally {
        // Close resources
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* log error */ }
    }

    // Convert the list of destinations to a JSON array and print it
    out.print(gson.toJson(destinos));
%>