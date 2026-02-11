<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\editar_carteira.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.text.NumberFormat" %>
<%@ page import="java.util.Locale" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Helper method for HTML escaping, equivalent to htmlspecialchars in PHP
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return "";
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;");
                    break;
                case '>':
                    sb.append("&gt;");
                    break;
                case '&':
                    sb.append("&amp;");
                    break;
                case '"':
                    sb.append("&quot;");
                    break;
                case '\'':
                    sb.append("&#039;"); // or &apos; for HTML5
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

    // Helper function to format currency
    private String formatCurrency(double amount) {
        NumberFormat currencyFormat = NumberFormat.getCurrencyInstance(new Locale("pt", "PT"));
        // Remove currency symbol to add "€" manually later
        String formatted = currencyFormat.format(amount).replace("€", "").trim();
        return formatted.replace('.', ',') + " €"; // Format for Portuguese locale (e.g., "1.234,56 €")
    }

    // Helper function to generate sorting link
    private String linkOrdenarSaldo(String ordenar, String direcao, String nome) {
        String nova_direcao = ("saldo".equals(ordenar) && "ASC".equals(direcao)) ? "DESC" : "ASC";
        String seta = ("saldo".equals(ordenar)) ? ("ASC".equals(direcao) ? " &#9650;" : " &#9660;") : ""; // Unicode for up/down arrow
        
        // Build query string
        StringBuilder params = new StringBuilder();
        params.append("ordenar=").append("saldo");
        params.append("&direcao=").append(nova_direcao);
        if (nome != null && !nome.isEmpty()) {
            params.append("&nome=").append(nome);
        }
        
        return "<a href=\"?" + params.toString() + "\">Saldo Atual" + seta + "</a>";
    }
%>

<%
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

    String alertMessage = ""; // Message for JavaScript alerts

    // Session management and access control
    //HttpSession session = request.getSession();
    // Only allow access if logged in and is an admin (tipo_utilizador == 3)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Redirect to login page if not an admin
        return; // Stop further execution
    }

    int id_admin = (Integer) session.getAttribute("id_utilizador");

    try {
        //Class.forName("com.mysql.cj.jdbc.Driver");
        //conn = DriverManager.getConnection(host + dbname, user, pass);

        // Process deposit/withdrawal
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("id_carteira") != null && request.getParameter("valor") != null && request.getParameter("tipo") != null) {
            int id_carteira = Integer.parseInt(request.getParameter("id_carteira"));
            double valor = Double.parseDouble(request.getParameter("valor"));
            String tipo = request.getParameter("tipo");

            // Fetch current balance
            double saldo_atual = 0.0;
            String selectSaldoSql = "SELECT saldo FROM carteira WHERE id_carteira = ?";
            stmt = conn.prepareStatement(selectSaldoSql);
            stmt.setInt(1, id_carteira);
            rs = stmt.executeQuery();
            if (rs.next()) {
                saldo_atual = rs.getDouble("saldo");
            }
            if (rs != null) {
                try {
                    rs.close();
                } catch (SQLException e) {
                    System.err.println("Erro ao fechar result set: " + e.getMessage());
                }
            }
            if (stmt != null) {
                try {
                    stmt.close();
                } catch (SQLException e) {
                    System.err.println("Erro ao fechar statement: " + e.getMessage());
                }
            }

            double novo_saldo;
            String tipo_movimento;
            boolean operacao_realizada = false;

            if ("levantamento".equals(tipo)) {
                novo_saldo = saldo_atual - valor;
                tipo_movimento = "Levantamento";
                if (novo_saldo < 0) {
                    alertMessage = "Saldo insuficiente!";
                } else {
                    // Update balance
                    String updateSaldoSql = "UPDATE carteira SET saldo = ? WHERE id_carteira = ?";
                    stmt = conn.prepareStatement(updateSaldoSql);
                    stmt.setDouble(1, novo_saldo);
                    stmt.setInt(2, id_carteira);
                    stmt.executeUpdate();
                    
                    if (stmt != null) {
                        try {
                            stmt.close();
                        } catch (SQLException e) {
                            System.err.println("Erro ao fechar statement: " + e.getMessage());
                        }
                    }
                    operacao_realizada = true;
                }
            } else { // deposito
                novo_saldo = saldo_atual + valor;
                tipo_movimento = "Depósito";
                // Update balance
                String updateSaldoSql = "UPDATE carteira SET saldo = ? WHERE id_carteira = ?";
                stmt = conn.prepareStatement(updateSaldoSql);
                stmt.setDouble(1, novo_saldo);
                stmt.setInt(2, id_carteira);
                stmt.executeUpdate();
                if (stmt != null) {
                    try {
                        stmt.close();
                    } catch (SQLException e) {
                        System.err.println("Erro ao fechar statement: " + e.getMessage());
                    }
                }
                operacao_realizada = true;
            }

            // Record in transaction history (movimento table) only if the operation was successful
            if (operacao_realizada) {
                String insertMovimentoSql;
                if ("levantamento".equals(tipo)) {
                    insertMovimentoSql = "INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) VALUES (?, NULL, ?, ?, NOW())";
                    stmt = conn.prepareStatement(insertMovimentoSql);
                    stmt.setInt(1, id_carteira);
                    stmt.setDouble(2, valor); // value is always positive
                    stmt.setString(3, tipo_movimento);
                } else { // deposito
                    insertMovimentoSql = "INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) VALUES (NULL, ?, ?, ?, NOW())";
                    stmt = conn.prepareStatement(insertMovimentoSql);
                    stmt.setInt(1, id_carteira);
                    stmt.setDouble(2, valor); // value is always positive
                    stmt.setString(3, tipo_movimento);
                }
                stmt.executeUpdate();
                if (stmt != null) {
                    try {
                        stmt.close();
                    } catch (SQLException e) {
                        System.err.println("Erro ao fechar statement: " + e.getMessage());
                    }
                }
                alertMessage = "Operação realizada com sucesso!";
            }
            // Redirect to prevent form resubmission on refresh
            out.println("<script>alert('" + alertMessage + "'); window.location.href = 'editar_carteira.jsp';</script>");
            return; // Stop further execution
        }

        // Filter and order wallets
        String nome = request.getParameter("nome") != null ? request.getParameter("nome").trim() : "";
        String ordenar = request.getParameter("ordenar") != null ? request.getParameter("ordenar") : "saldo";
        String direcao = request.getParameter("direcao") != null ? request.getParameter("direcao") : "ASC";

        String ordenar_sql = ("saldo".equals(ordenar)) ? "c.saldo" : "c.saldo"; // Default to saldo for simplicity if other options are added
        String direcao_sql = ("DESC".equals(direcao)) ? "DESC" : "ASC";

        String query = "SELECT c.id_carteira, c.saldo, u.nome_utilizador " +
                       "FROM carteira c " +
                       "JOIN utilizador u ON c.id_carteira = u.id_utilizador " +
                       "WHERE u.nome_utilizador LIKE ? AND c.id_carteira != ? " +
                       "ORDER BY " + ordenar_sql + " " + direcao_sql;
        stmt = conn.prepareStatement(query);
        String search_nome = "%" + nome + "%";
        stmt.setString(1, search_nome);
        stmt.setInt(2, id_admin); // Exclude the admin's own wallet
        rs = stmt.executeQuery();
        
        // Store client wallets in a list to iterate later
        java.util.List<java.util.Map<String, Object>> carteiras = new java.util.ArrayList<>();
        while(rs.next()) {
            java.util.Map<String, Object> carteira = new java.util.HashMap<>();
            carteira.put("id_carteira", rs.getInt("id_carteira"));
            carteira.put("saldo", rs.getDouble("saldo"));
            carteira.put("nome_utilizador", rs.getString("nome_utilizador"));
            carteiras.add(carteira);
        }
        if (rs != null) {
            try {
                rs.close();
            } catch (SQLException e) {
                System.err.println("Erro ao fechar result set: " + e.getMessage());
            }
        }
        if (stmt != null) {
            try {
                stmt.close();
            } catch (SQLException e) {
                System.err.println("Erro ao fechar statement: " + e.getMessage());
            }
        }

        // Fetch admin's own wallet
        java.util.Map<String, Object> carteira_admin = null;
        String adminWalletQuery = "SELECT c.id_carteira, c.saldo, u.nome_utilizador FROM carteira c JOIN utilizador u ON c.id_carteira = u.id_utilizador WHERE c.id_carteira = ?";
        stmt = conn.prepareStatement(adminWalletQuery);
        stmt.setInt(1, id_admin);
        rs = stmt.executeQuery();
        if (rs.next()) {
            carteira_admin = new java.util.HashMap<>();
            carteira_admin.put("id_carteira", rs.getInt("id_carteira"));
            carteira_admin.put("saldo", rs.getDouble("saldo"));
            carteira_admin.put("nome_utilizador", rs.getString("nome_utilizador"));
        }
        if (rs != null) {
            try {
                rs.close();
            } catch (SQLException e) {
                System.err.println("Erro ao fechar result set: " + e.getMessage());
            }
        }
        if (stmt != null) {
            try {
                stmt.close();
            } catch (SQLException e) {
                System.err.println("Erro ao fechar statement: " + e.getMessage());
            }
        }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Editar Carteira</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="perfil_funcionario.css"> <%-- Adjust path if necessary --%>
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

    <div class="container mt-5">
        <h1 class="mb-4">Editar Saldo de Carteiras</h1>

        <form method="get" class="mb-4">
            <div class="row">
                <div class="col-md-10">
                    <input type="text" name="nome" class="form-control" placeholder="Pesquisar por nome de utilizador" value="<%= htmlspecialchars(nome) %>">
                </div>
                <div class="col-md-2">
                    <button type="submit" class="btn btn-primary w-100">Pesquisar</button>
                </div>
            </div>
        </form>

        <table class="table table-striped">
            <thead>
                <tr>
                    <th>Utilizador</th>
                    <th><%= linkOrdenarSaldo(ordenar, direcao, nome) %></th>
                    <th>Operação</th>
                </tr>
            </thead>
            <tbody>
                <% if (carteiras.isEmpty()) { %>
                    <tr>
                        <td colspan="3">Nenhuma carteira encontrada.</td>
                    </tr>
                <% } else { %>
                    <% for (java.util.Map<String, Object> carteira : carteiras) { %>
                        <tr>
                            <td><%= htmlspecialchars((String) carteira.get("nome_utilizador")) %></td>
                            <td><%= formatCurrency((Double) carteira.get("saldo")) %></td>
                            <td>
                                <form method="post" class="d-inline">
                                    <input type="hidden" name="id_carteira" value="<%= carteira.get("id_carteira") %>">
                                    <input type="number" step="0.01" name="valor" class="form-control d-inline w-50" placeholder="Valor" required min="0.01">
                                    <select name="tipo" class="form-select d-inline w-25" required>
                                        <option value="deposito">Depositar</option>
                                        <option value="levantamento">Levantar</option>
                                    </select>
                                    <button type="submit" class="btn btn-primary btn-sm">Confirmar</button>
                                </form>
                            </td>
                        </tr>
                    <% } %>
                <% } %>
            </tbody>
        </table>
    </div>

    <div class="container mt-5">
        <h2 class="mb-4">Sua Carteira</h2>
        <table class="table table-striped">
            <thead>
                <tr>
                    <th>Utilizador</th>
                    <th>Saldo Atual</th>
                </tr>
            </thead>
            <tbody>
                <% if (carteira_admin != null) { %>
                    <tr>
                        <td><%= htmlspecialchars((String) carteira_admin.get("nome_utilizador")) %></td>
                        <td><%= formatCurrency((Double) carteira_admin.get("saldo")) %></td>
                    </tr>
                <% } else { %>
                    <tr>
                        <td colspan="2">Erro ao carregar a sua carteira.</td>
                    </tr>
                <% } %>
            </tbody>
        </table>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-5">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>

<%
    } finally {
        // Close JDBC resources
        if (rs != null) {
            try {
                rs.close();
            } catch (SQLException e) {
                System.err.println("Erro ao fechar result set: " + e.getMessage());
            }
        }
        if (stmt != null) {
            try {
                stmt.close();
            } catch (SQLException e) {
                System.err.println("Erro ao fechar statement: " + e.getMessage());
            }
        }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>