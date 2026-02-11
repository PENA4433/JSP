<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\get_horarios.jsp --%>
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
    List<String> horarios = new ArrayList<>();
    Gson gson = new Gson(); // Initialize Gson object for JSON conversion

    String origem = request.getParameter("origem");
    String destino = request.getParameter("destino");

    // Validate parameters
    if (origem == null || origem.trim().isEmpty() || destino == null || destino.trim().isEmpty()) {
        // Return an empty JSON array if parameters are not provided
        out.print(gson.toJson(horarios));
        return;
    }

    try {
        // Load the JDBC driver
        //Class.forName("com.mysql.cj.jdbc.Driver");
        // Establish connection
        //conn = DriverManager.getConnection(host + dbname, user, pass);

        // Prepare SQL statement to prevent SQL injection
        String query = "SELECT DISTINCT v.horario FROM viagens v JOIN rota r ON v.id_rota = r.id_rota WHERE r.local_origem = ? AND r.local_destino = ?";
        stmt = conn.prepareStatement(query);
        stmt.setString(1, origem);
        stmt.setString(2, destino);

        // Execute query
        rs = stmt.executeQuery();

        // Fetch results
        while (rs.next()) {
            horarios.add(rs.getString("horario"));
        }

    } catch (ClassNotFoundException e) {
        // Log the exception for debugging
        System.err.println("JDBC Driver not found: " + e.getMessage());
        // In a real application, you might send an error JSON:
        // out.print("{\"error\": \"Database driver not found.\"}");
    } catch (SQLException e) {
        // Log the exception
        System.err.println("Database error: " + e.getMessage());
        // In a real application, you might send an error JSON:
        // out.print("{\"error\": \"Database query failed.\"}");
    } finally {
        // Close resources
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* log error */ }
    }

    // Convert the list of schedules to a JSON array and print it
    out.print(gson.toJson(horarios));
%>