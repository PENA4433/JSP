<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\comprar_bilhete_cliente.jsp --%>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.*" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;
    double saldo = 0.0;
    String alertMessage = "";

    // Verifica se o utilizador está logado e é cliente (tipo 1)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(1)) {
        response.sendRedirect("login.jsp");
        return;
    }

    int id_utilizador = (Integer) session.getAttribute("id_utilizador");

    // Obter saldo da carteira do utilizador
    try {
        stmt = conn.prepareStatement("SELECT saldo FROM carteira WHERE id_carteira = ?");
        stmt.setInt(1, id_utilizador);
        rs = stmt.executeQuery();
        if (rs.next()) {
            saldo = rs.getDouble("saldo");
        }
        rs.close();
        stmt.close();
    } catch (SQLException e) {
        alertMessage = "Erro ao obter saldo: " + e.getMessage();
    }

    // Obter lista de locais de origem disponíveis
    List<String> origens = new ArrayList<>();
    try {
        stmt = conn.prepareStatement("SELECT DISTINCT local_origem FROM rota ORDER BY local_origem");
        rs = stmt.executeQuery();
        while (rs.next()) {
            origens.add(rs.getString("local_origem"));
        }
        rs.close();
        stmt.close();
    } catch (SQLException e) {
        alertMessage = "Erro ao obter origens: " + e.getMessage();
    }

    // Obter parâmetros do formulário (valores selecionados)
    String local_origem = request.getParameter("local_origem") != null ? request.getParameter("local_origem") : "";
    String local_destino = request.getParameter("local_destino") != null ? request.getParameter("local_destino") : "";
    String horario = request.getParameter("horario") != null ? request.getParameter("horario") : "";
    String data_bilhete_str = request.getParameter("data_bilhete") != null ? request.getParameter("data_bilhete") : "";

    // Obter destinos possíveis para o local de origem selecionado
    List<String> destinos = new ArrayList<>();
    if (!local_origem.isEmpty()) {
        try {
            stmt = conn.prepareStatement("SELECT DISTINCT local_destino FROM rota WHERE local_origem = ? ORDER BY local_destino");
            stmt.setString(1, local_origem);
            rs = stmt.executeQuery();
            while (rs.next()) {
                destinos.add(rs.getString("local_destino"));
            }
            rs.close();
            stmt.close();
        } catch (SQLException e) {
            alertMessage = "Erro ao obter destinos: " + e.getMessage();
        }
    }

    // Obter horários possíveis para o percurso origem-destino selecionado
    List<String> horarios = new ArrayList<>();
    if (!local_origem.isEmpty() && !local_destino.isEmpty()) {
        try {
            stmt = conn.prepareStatement(
                "SELECT v.horario FROM viagens v JOIN rota r ON v.id_rota = r.id_rota WHERE r.local_origem = ? AND r.local_destino = ? ORDER BY v.horario"
            );
            stmt.setString(1, local_origem);
            stmt.setString(2, local_destino);
            rs = stmt.executeQuery();
            while (rs.next()) {
                horarios.add(rs.getString("horario"));
            }
            rs.close();
            stmt.close();
        } catch (SQLException e) {
            alertMessage = "Erro ao obter horários: " + e.getMessage();
        }
    }

    // Processar compra do bilhete se método POST e botão "comprar" pressionado
    if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("comprar") != null) {
        // Verificar se todos os campos foram preenchidos
        if (local_origem.isEmpty() || local_destino.isEmpty() || horario.isEmpty() || data_bilhete_str.isEmpty()) {
            alertMessage = "Preencha todos os campos!";
        } else {
            try {
                LocalDate dataAtual = LocalDate.now();
                LocalDate dataBilhete = LocalDate.parse(data_bilhete_str);

                // Verificar se a data da viagem não é anterior à data atual
                if (dataBilhete.isBefore(dataAtual)) {
                    alertMessage = "A data da viagem deve ser posterior ou igual à data atual!";
                } else {
                    int id_viagem = 0;
                    double preco = 0.0;
                    int capacidade = 0;

                    // Obter detalhes da viagem (id, preço, capacidade do autocarro)
                    stmt = conn.prepareStatement(
                        "SELECT v.id_viagem, v.preco, a.capacidade FROM viagens v JOIN rota r ON v.id_rota = r.id_rota JOIN autocarro a ON r.id_autocarro = a.id_bus WHERE r.local_origem = ? AND r.local_destino = ? AND v.horario = ?"
                    );
                    stmt.setString(1, local_origem);
                    stmt.setString(2, local_destino);
                    stmt.setString(3, horario);
                    rs = stmt.executeQuery();
                    if (rs.next()) {
                        id_viagem = rs.getInt("id_viagem");
                        preco = rs.getDouble("preco");
                        capacidade = rs.getInt("capacidade");
                    }
                    rs.close();
                    stmt.close();

                    if (id_viagem == 0) {
                        alertMessage = "Viagem não encontrada!";
                    } else {
                        // Contar bilhetes vendidos para a viagem e data selecionadas
                        stmt = conn.prepareStatement("SELECT COUNT(*) FROM bilhete WHERE rota = ? AND data_bilhete = ?");
                        stmt.setInt(1, id_viagem);
                        stmt.setString(2, data_bilhete_str);
                        rs = stmt.executeQuery();
                        int bilhetes_vendidos = 0;
                        if (rs.next()) {
                            bilhetes_vendidos = rs.getInt(1);
                        }
                        rs.close();
                        stmt.close();

                        // Verificar lotação e saldo
                        if (bilhetes_vendidos >= capacidade) {
                            alertMessage = "Lotação esgotada para esta viagem!";
                        } else if (saldo < preco) {
                            alertMessage = "Saldo insuficiente para comprar o bilhete!";
                        } else {
                            // Inserir bilhete comprado
                            stmt = conn.prepareStatement("INSERT INTO bilhete (rota, data_bilhete, hora_viagem, cliente, preco) VALUES (?, ?, ?, ?, ?)");
                            stmt.setInt(1, id_viagem);
                            stmt.setString(2, data_bilhete_str);
                            stmt.setString(3, horario);
                            stmt.setInt(4, id_utilizador);
                            stmt.setDouble(5, preco);
                            stmt.executeUpdate();
                            stmt.close();

                            // Atualizar saldo do cliente (debita preço)
                            double novo_saldo = saldo - preco;
                            stmt = conn.prepareStatement("UPDATE carteira SET saldo = ? WHERE id_carteira = ?");
                            stmt.setDouble(1, novo_saldo);
                            stmt.setInt(2, id_utilizador);
                            stmt.executeUpdate();
                            stmt.close();

                            // Atualizar saldo da carteira da empresa (id_carteira = 3), adicionando valor
                            stmt = conn.prepareStatement("UPDATE carteira SET saldo = saldo + ? WHERE id_carteira = 3");
                            stmt.setDouble(1, preco);
                            stmt.executeUpdate();
                            stmt.close();

                            // Registar movimento financeiro da transferência
                            String descricao_movimento = "Compra de Bilhete";
                            Timestamp data_movimento = new Timestamp(System.currentTimeMillis());
                            stmt = conn.prepareStatement("INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) VALUES (?, 3, ?, ?, ?)");
                            stmt.setInt(1, id_utilizador);
                            stmt.setDouble(2, preco);
                            stmt.setString(3, descricao_movimento);
                            stmt.setTimestamp(4, data_movimento);
                            stmt.executeUpdate();
                            stmt.close();

                            alertMessage = "Bilhete comprado com sucesso!";
                            response.setHeader("Refresh", "1; URL=comprar_bilhete_cliente.jsp");
                        }
                    }
                }
            } catch (Exception e) {
                alertMessage = "Erro ao comprar bilhete: " + e.getMessage();
            }
        }
    }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Comprar Bilhete</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="comprar_bilhete_cliente.css">
</head>
<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="bilhetes_cliente.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <h2>Comprar Bilhete</h2>
        <p><strong>Saldo Atual:</strong> €<%= String.format("%.2f", saldo) %></p>
        <% if (!alertMessage.isEmpty()) { %>
            <div class="alert alert-info"><%= alertMessage %></div>
        <% } %>
        <form method="post">
            <div class="mb-3">
                <label for="local_origem" class="form-label">Origem</label>
                <select name="local_origem" id="local_origem" class="form-select" required onchange="this.form.submit()">
                    <option value="">Selecione a origem</option>
                    <% for (String origem : origens) { %>
                        <option value="<%= origem %>" <%= origem.equals(local_origem) ? "selected" : "" %>><%= origem %></option>
                    <% } %>
                </select>
            </div>
            <div class="mb-3">
                <label for="local_destino" class="form-label">Destino</label>
                <select name="local_destino" id="local_destino" class="form-select" required onchange="this.form.submit()">
                    <option value="">Selecione o destino</option>
                    <% for (String destino : destinos) { %>
                        <option value="<%= destino %>" <%= destino.equals(local_destino) ? "selected" : "" %>><%= destino %></option>
                    <% } %>
                </select>
            </div>
            <div class="mb-3">
                <label for="horario" class="form-label">Horário</label>
                <select name="horario" id="horario" class="form-select" required>
                    <option value="">Selecione o horário</option>
                    <% for (String h : horarios) { %>
                        <option value="<%= h %>" <%= h.equals(horario) ? "selected" : "" %>><%= h %></option>
                    <% } %>
                </select>
            </div>
            <div class="mb-3">
                <label for="data_bilhete" class="form-label">Data da Viagem</label>
                <input type="date" name="data_bilhete" id="data_bilhete" class="form-control" value="<%= data_bilhete_str %>" required>
            </div>
            <button type="submit" name="comprar" class="btn btn-primary">Comprar Bilhete</button>
        </form>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-4" style = "position: relative; bottom: 0; margin-top: 20px;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
</body>
</html>