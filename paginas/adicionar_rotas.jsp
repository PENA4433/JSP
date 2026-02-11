<%-- Define o caminho do ficheiro atual --%>
<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\adicionar_rotas.jsp --%>

<%@ page import="java.sql.*" %> <%-- Importa as classes de SQL necessárias --%>
<%@ page import="javax.servlet.http.HttpSession" %> <%-- Importa a classe de sessão --%>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%> <%-- Define a codificação da página --%>
<%@include file="../basedados/basedados.h" %> <%-- Inclui o ficheiro com a ligação à base de dados --%>

<%
    // Declaração das variáveis necessárias para ligação à base de dados
    PreparedStatement stmt = null;
    ResultSet rs = null;
    java.util.List<String> autocarros = new java.util.ArrayList<>(); // Lista para armazenar os autocarros disponíveis

    try {
        // Verifica se o utilizador está autenticado e é um administrador (tipo_utilizador = 3)
        if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
            response.sendRedirect("login.jsp"); // Se não estiver autenticado, redireciona para o login
            return; // Interrompe a execução da página
        }

        // Executa uma query para obter todos os IDs dos autocarros na base de dados
        stmt = conn.prepareStatement("SELECT id_bus FROM autocarro");
        rs = stmt.executeQuery();
        while (rs.next()) {
            autocarros.add(rs.getString("id_bus")); // Adiciona os IDs à lista
        }

        // Se o formulário tiver sido submetido por POST
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            // Recolhe os dados enviados pelo formulário
            String local_origem = request.getParameter("local_origem");
            String local_destino = request.getParameter("local_destino");
            String id_autocarro = request.getParameter("id_autocarro");

            // Verifica se já existe uma rota com a mesma origem, destino e autocarro
            stmt = conn.prepareStatement("SELECT COUNT(*) AS total FROM rota WHERE local_origem = ? AND local_destino = ? AND id_autocarro = ?");
            stmt.setString(1, local_origem);
            stmt.setString(2, local_destino);
            stmt.setString(3, id_autocarro);
            rs = stmt.executeQuery();
            rs.next();
            int total = rs.getInt("total");

            if (total > 0) {
                // Já existe uma rota igual -> alerta o utilizador
                out.println("<script>alert('Erro: Já existe uma rota com o mesmo autocarro, origem e destino.');</script>");
            } else {
                // Insere a nova rota na base de dados
                stmt = conn.prepareStatement("INSERT INTO rota (local_origem, local_destino, id_autocarro) VALUES (?, ?, ?)");
                stmt.setString(1, local_origem);
                stmt.setString(2, local_destino);
                stmt.setString(3, id_autocarro);

                int affectedRows = stmt.executeUpdate(); // Executa a inserção
                if (affectedRows > 0) {
                    // Se foi inserido com sucesso, mostra mensagem e redireciona para gestão de rotas
                    out.println("<script>alert('Rota adicionada com sucesso!'); window.location.href = 'gerir_rotas.jsp';</script>");
                } else {
                    out.println("<script>alert('Erro ao adicionar rota.');</script>");
                }
            }
        }
    } catch (SQLException e) {
        // Em caso de erro de SQL, mostra o erro
        out.println("Falha na conexão com a base de dados: " + e.getMessage());
        e.printStackTrace();
    } finally {
        // Fecha os recursos usados
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Adicionar Rota</title>
    <!-- Bootstrap CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="perfil_funcionario.css">
</head>

<body>
    <!-- Cabeçalho -->
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="gerir_rotas.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <!-- Formulário principal -->
    <div class="container mt-5">
        <h1 class="mb-4">Adicionar Rota</h1>
        <form method="post">
            <div class="mb-3">
                <label for="local_origem" class="form-label">Local de Origem</label>
                <input type="text" class="form-control" id="local_origem" name="local_origem" required>
            </div>
            <div class="mb-3">
                <label for="local_destino" class="form-label">Local de Destino</label>
                <input type="text" class="form-control" id="local_destino" name="local_destino" required>
            </div>
            <div class="mb-3">
                <label for="id_autocarro" class="form-label">Nº do Autocarro</label>
                <select class="form-control" id="id_autocarro" name="id_autocarro" required>
                    <option value="" disabled selected>Selecione um autocarro</option>
                    <%-- Gera dinamicamente as opções de autocarros disponíveis --%>
                    <%
                        for (String id : autocarros) {
                            out.println("<option value=\"" + id + "\">" + id + "</option>");
                        }
                    %>
                </select>
            </div>
            <button type="submit" class="btn btn-primary">Adicionar</button>
        </form>
    </div>

    <!-- Rodapé fixo -->
    <footer class="bg-primary text-white text-center py-3" style="position: fixed; bottom: 0;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <!-- Scripts Bootstrap -->
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha-1/dist/js/bootstrap.bundle.min.js"></script>
    <script src="script.js"></script>
</body>

</html>