<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\valida_registo.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
// Método auxiliar para escapar caracteres HTML especiais (semelhante ao htmlspecialchars em PHP)
private String htmlspecialchars(String text) {
    if (text == null || text.isEmpty()) {
        return "";
    }
    StringBuilder sb = new StringBuilder(text.length());
    for (int i = 0; i < text.length(); i++) {
        char c = text.charAt(i);
        switch (c) {
            case '<':
                sb.append("&lt;"); // substitui < por &lt;
                break;
            case '>':
                sb.append("&gt;"); // substitui > por &gt;
                break;
            case '&':
                sb.append("&amp;"); // substitui & por &amp;
                break;
            case '"':
                sb.append("&quot;"); // substitui " por &quot;
                break;
            case '\'':
                sb.append("&#039;"); // substitui ' por &#039;
                break;
            default:
                sb.append(c); // mantém o caractere original
        }
    }
    return sb.toString(); // devolve o texto escapado
}
%>

<%
    // Declaração de variáveis para prepared statements e resultados
    PreparedStatement stmt = null;
    ResultSet rs = null;

    // Garante que apenas administradores (tipo_utilizador == 3) podem aceder a esta página
    if (session.getAttribute("id_utilizador") == null ||
        session.getAttribute("tipo_utilizador") == null ||
        !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Redireciona para login se não for admin
        return; // Interrompe a execução da página
    }

    // Mensagem para alertas a mostrar ao utilizador
    String alertMessage = "";

    // Página para redirecionar após ação (aceitar ou recusar)
    String redirectPage = "valida_registo.jsp";

    try {
        // Verifica se foi passada uma ação (aceitar ou recusar) com o ID da validação
        if (request.getParameter("id") != null && request.getParameter("acao") != null) {
            int id_validacao = Integer.parseInt(request.getParameter("id"));
            String acao = request.getParameter("acao");

            if ("aceitar".equals(acao)) {
                // Obtém os dados do registo pendente
                String sql_obter = "SELECT * FROM validacoes WHERE id_validacao = ?";
                stmt = conn.prepareStatement(sql_obter);
                stmt.setInt(1, id_validacao);
                rs = stmt.executeQuery();

                if (rs.next()) {
                    // Verifica se já existe um utilizador com o mesmo nome, email ou telemóvel
                    String nome_utilizador = rs.getString("nome_utilizador");
                    String email = rs.getString("email");
                    String telemovel = rs.getString("telemovel");

                    String sql_verificar = "SELECT * FROM utilizador WHERE nome_utilizador = ? OR email = ? OR telemovel = ?";
                    PreparedStatement stmt_verificar = conn.prepareStatement(sql_verificar);
                    stmt_verificar.setString(1, nome_utilizador);
                    stmt_verificar.setString(2, email);
                    stmt_verificar.setString(3, telemovel);
                    ResultSet result_verificar = stmt_verificar.executeQuery();

                    if (result_verificar.next()) {
                        // Já existe um utilizador com os mesmos dados
                        alertMessage = "Erro: Nome de utilizador, email ou telemóvel já estão em uso.";
                    } else {
                        // Insere o novo utilizador na tabela utilizador
                        String sql_utilizador = "INSERT INTO utilizador (nome_utilizador, password, nome_completo, data_nascimento, email, telemovel, tipo_utilizador) VALUES (?, ?, ?, ?, ?, ?, '1')";
                        PreparedStatement stmt_utilizador = conn.prepareStatement(sql_utilizador);
                        stmt_utilizador.setString(1, nome_utilizador);
                        stmt_utilizador.setString(2, rs.getString("password")); // Assumido que está encriptada ou já tratada
                        stmt_utilizador.setString(3, rs.getString("nome_completo"));
                        stmt_utilizador.setDate(4, rs.getDate("data_nascimento"));
                        stmt_utilizador.setString(5, email);
                        stmt_utilizador.setString(6, telemovel);

                        // Verifica se a inserção foi bem-sucedida
                        if (stmt_utilizador.executeUpdate() > 0) {
                            // Remove o registo da tabela validacoes
                            String sql_remover = "DELETE FROM validacoes WHERE id_validacao = ?";
                            PreparedStatement stmt_remover = conn.prepareStatement(sql_remover);
                            stmt_remover.setInt(1, id_validacao);
                            stmt_remover.executeUpdate();
                            alertMessage = "Utilizador aprovado com sucesso!";
                        } else {
                            alertMessage = "Erro ao aprovar utilizador.";
                        }

                        stmt_utilizador.close(); // Fecha o statement de inserção
                    }

                    stmt_verificar.close(); // Fecha o statement de verificação
                    result_verificar.close(); // Fecha o ResultSet de verificação
                } else {
                    alertMessage = "Registo pendente não encontrado.";
                }
            } else if ("recusar".equals(acao)) {
                // Elimina o registo da tabela validacoes
                String sql_remover = "DELETE FROM validacoes WHERE id_validacao = ?";
                stmt = conn.prepareStatement(sql_remover);
                stmt.setInt(1, id_validacao);

                if (stmt.executeUpdate() > 0) {
                    alertMessage = "Registo recusado com sucesso!";
                } else {
                    alertMessage = "Erro ao recusar registo.";
                }
            }

            // Mostra um alerta ao utilizador e redireciona
            if (!alertMessage.isEmpty()) {
                // Escapa os caracteres da mensagem para evitar erros no JavaScript
                String safeAlert = alertMessage.replace("\\", "\\\\").replace("'", "\\'");
                out.println("<script>alert('" + safeAlert + "'); window.location.href = '" + redirectPage + "';</script>");
                return; // Interrompe a execução após o redirecionamento
            }
        }

        // Obtém todos os registos pendentes da tabela validacoes
        String sql_pendentes = "SELECT * FROM validacoes";
        stmt = conn.prepareStatement(sql_pendentes);
        rs = stmt.executeQuery();
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Validação de Registos</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="valida_registo.css"> <%-- Ensure this CSS file exists or embed styles --%>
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

    <main class="container mt-5">
        <h2 class="mb-4">Validação de Registos</h2>
        <div class="table-responsive">
            <table class="table table-bordered table-striped">
                <thead class="table-primary">
                    <tr>
                        <th>ID</th>
                        <th>Nome de Utilizador</th>
                        <th>Nome Completo</th>
                        <th>Data de Nascimento</th>
                        <th>Email</th>
                        <th>Telemóvel</th>
                        <th>Ações</th>
                    </tr>
                </thead>
                <tbody>
                    <% if (rs.isBeforeFirst()) { // Check if ResultSet has any rows %>
                        <% while (rs.next()) { %>
                            <tr>
                                <td><%= htmlspecialchars(String.valueOf(rs.getInt("id_validacao"))) %></td>
                                <td><%= htmlspecialchars(rs.getString("nome_utilizador")) %></td>
                                <td><%= htmlspecialchars(rs.getString("nome_completo")) %></td>
                                <td><%= htmlspecialchars(rs.getString("data_nascimento")) %></td>
                                <td><%= htmlspecialchars(rs.getString("email")) %></td>
                                <td><%= htmlspecialchars(rs.getString("telemovel")) %></td>
                                <td>
                                    <a href="valida_registo.jsp?id=<%= rs.getInt("id_validacao") %>&acao=aceitar" class="btn btn-success btn-sm">Aceitar</a>
                                    <a href="valida_registo.jsp?id=<%= rs.getInt("id_validacao") %>&acao=recusar" class="btn btn-danger btn-sm">Recusar</a>
                                </td>
                            </tr>
                        <% } %>
                    <% } else { %>
                        <tr>
                            <td colspan="7" class="text-center">Nenhum registo pendente para validação.</td>
                        </tr>
                    <% } %>
                </tbody>
            </table>
        </div>
    </main>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>

<%
    // Remova ou comente o bloco abaixo, pois ClassNotFoundException não é lançada:
    //} catch (ClassNotFoundException e) {
    //    System.err.println("JDBC Driver not found: " + e.getMessage());
    //    out.println("<div class='container mt-3 alert alert-danger'>Erro interno do servidor: driver de base de dados não encontrado.</div>");
    //} 
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='container mt-3 alert alert-danger'>Erro no servidor ao processar a validação de registos: " + e.getMessage() + "</div>");
    } finally {
        // Close resources in a finally block
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>
</html>