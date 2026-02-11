<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\comprar_bilhete_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.*" %>
<%@ page import="java.time.LocalDateTime" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%@ page import="java.time.LocalDate" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;
    String alertMessage = "";

    // Apenas permite acesso se estiver logado e for funcionário (tipo_utilizador = 2)
    if (session.getAttribute("id_utilizador") == null 
        || session.getAttribute("tipo_utilizador") == null 
        || !session.getAttribute("tipo_utilizador").equals(2)) {
        // Redireciona para página de login se não cumprir os critérios
        response.sendRedirect("login.jsp");
        return;
    }

    // Obter os parâmetros selecionados pelo utilizador (origem, destino, horário)
    String selectedOrigem = request.getParameter("local_origem");
    String selectedDestino = request.getParameter("local_destino");
    String selectedHorario = request.getParameter("horario");

    // Lista para armazenar todas as origens disponíveis
    List<String> origens = new ArrayList<>();
    // Preparar e executar query para obter origens distintas na tabela rota
    stmt = conn.prepareStatement("SELECT DISTINCT local_origem FROM rota ORDER BY local_origem");
    rs = stmt.executeQuery();
    while (rs.next()) {
        origens.add(rs.getString("local_origem")); // Adiciona cada origem à lista
    }
    rs.close();
    stmt.close();

    // Lista para armazenar destinos possíveis consoante a origem selecionada
    List<String> destinos = new ArrayList<>();
    if (selectedOrigem != null && !selectedOrigem.isEmpty()) {
        // Query para obter destinos distintos da origem selecionada
        stmt = conn.prepareStatement("SELECT DISTINCT local_destino FROM rota WHERE local_origem = ? ORDER BY local_destino");
        stmt.setString(1, selectedOrigem);
        rs = stmt.executeQuery();
        while (rs.next()) {
            destinos.add(rs.getString("local_destino"));
        }
        rs.close();
        stmt.close();
    }

    // Lista para armazenar horários possíveis consoante origem e destino selecionados
    List<String> horarios = new ArrayList<>();
    if (selectedOrigem != null && !selectedOrigem.isEmpty() && selectedDestino != null && !selectedDestino.isEmpty()) {
        // Query para obter horários das viagens correspondentes a origem e destino
        stmt = conn.prepareStatement(
            "SELECT DISTINCT v.horario FROM viagens v JOIN rota r ON v.id_rota = r.id_rota WHERE r.local_origem = ? AND r.local_destino = ? ORDER BY v.horario");
        stmt.setString(1, selectedOrigem);
        stmt.setString(2, selectedDestino);
        rs = stmt.executeQuery();
        while (rs.next()) {
            horarios.add(rs.getString("horario"));
        }
        rs.close();
        stmt.close();
    }

    // Processar a compra do bilhete quando o formulário for submetido via POST e botão comprar for clicado
    if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("comprar") != null) {
        // Obter dados do formulário
        String nome_utilizador = request.getParameter("nome_utilizador");
        String local_origem = request.getParameter("local_origem");
        String local_destino = request.getParameter("local_destino");
        String horario = request.getParameter("horario");
        String data_bilhete_str = request.getParameter("data_bilhete");

        int id_cliente = 0;
        double saldo_cliente = 0.0;
        int tipo_utilizador_cliente = 0;

        // Obter o ID, saldo e tipo de utilizador do cliente através do nome de utilizador
        stmt = conn.prepareStatement(
            "SELECT u.id_utilizador, c.saldo, u.tipo_utilizador FROM utilizador u JOIN carteira c ON u.id_utilizador = c.id_carteira WHERE u.nome_utilizador = ?");
        stmt.setString(1, nome_utilizador);
        rs = stmt.executeQuery();
        if (rs.next()) {
            id_cliente = rs.getInt("id_utilizador");
            saldo_cliente = rs.getDouble("saldo");
            tipo_utilizador_cliente = rs.getInt("tipo_utilizador");
        }
        rs.close();
        stmt.close();

        if (id_cliente == 0) {
            // Cliente não existe na base de dados
            alertMessage = "Cliente não encontrado!";
        } else if (tipo_utilizador_cliente != 1) {
            // O utilizador encontrado não é do tipo cliente
            alertMessage = "O utilizador encontrado não é um cliente!";
        } else {
            // Obter dados da viagem (id, preço e capacidade do autocarro)
            int id_viagem = 0;
            double preco = 0.0;
            int capacidade = 0;

            stmt = conn.prepareStatement(
                "SELECT v.id_viagem, v.preco, a.capacidade FROM viagens v JOIN rota r ON v.id_rota = r.id_rota JOIN autocarro a ON r.id_autocarro = a.id_bus WHERE r.local_origem = ? AND r.local_destino = ? AND v.horario = ?");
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

            // Validação da data e hora: combina data e hora e compara com o momento atual
            LocalDateTime dataHoraBilhete = LocalDateTime.parse(data_bilhete_str + " " + horario, DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
            LocalDateTime agora = LocalDateTime.now();

            if (dataHoraBilhete.isBefore(agora)) {
                // Data e hora da viagem já passaram, não permite compra
                alertMessage = "Não é permitido comprar bilhetes para datas e horários anteriores à atual!";
            } else if (id_viagem == 0) {
                // Viagem não existe com os parâmetros indicados
                alertMessage = "Viagem não encontrada!";
            } else {
                // Contar quantos bilhetes já foram vendidos para esta viagem e data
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

                if (bilhetes_vendidos >= capacidade) {
                    // Já foi atingida a capacidade máxima do autocarro
                    alertMessage = "Lotação esgotada para esta viagem!";
                } else if (saldo_cliente < preco) {
                    // Cliente não tem saldo suficiente na carteira
                    alertMessage = "Saldo insuficiente para o cliente comprar o bilhete!";
                } else {
                    // Inserir o bilhete na tabela bilhete
                    stmt = conn.prepareStatement("INSERT INTO bilhete (rota, data_bilhete, hora_viagem, cliente, preco) VALUES (?, ?, ?, ?, ?)");
                    stmt.setInt(1, id_viagem);
                    stmt.setString(2, data_bilhete_str);
                    stmt.setString(3, horario);
                    stmt.setInt(4, id_cliente);
                    stmt.setDouble(5, preco);
                    stmt.executeUpdate();
                    stmt.close();

                    // Atualizar saldo do cliente (subtrai o preço do bilhete)
                    double novo_saldo_cliente = saldo_cliente - preco;
                    stmt = conn.prepareStatement("UPDATE carteira SET saldo = ? WHERE id_carteira = ?");
                    stmt.setDouble(1, novo_saldo_cliente);
                    stmt.setInt(2, id_cliente);
                    stmt.executeUpdate();
                    stmt.close();

                    // Atualizar saldo do admin (carteira 3), adicionando o preço do bilhete
                    stmt = conn.prepareStatement("UPDATE carteira SET saldo = saldo + ? WHERE id_carteira = 3");
                    stmt.setDouble(1, preco);
                    stmt.executeUpdate();
                    stmt.close();

                    // Inserir registo do movimento financeiro na tabela movimento
                    String descricao_movimento = "Compra de Bilhete";
                    Timestamp data_movimento = new Timestamp(System.currentTimeMillis());
                    stmt = conn.prepareStatement(
                        "INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) VALUES (?, 3, ?, ?, ?)");
                    stmt.setInt(1, id_cliente);
                    stmt.setDouble(2, preco);
                    stmt.setString(3, descricao_movimento);
                    stmt.setTimestamp(4, data_movimento);
                    stmt.executeUpdate();
                    stmt.close();

                    // Mensagem de sucesso
                    alertMessage = "Bilhete comprado com sucesso para " + nome_utilizador + "!";
                    // Redirecionar para a página principal do funcionário após sucesso
                    response.setHeader("Refresh", "0; URL=comprar_bilhete_funcionario.jsp");
                    return;
                }
            }
        }
        // Mostrar mensagem de alerta se ocorrer algum erro
        out.println("<script>alert('" + alertMessage + "');</script>");
    }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Comprar Bilhete (Funcionário)</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="comprar_bilhete_funcionario.css">
</head>
<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="perfil_funcionario.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>
    <div class="container mt-4">
        <h2>Comprar Bilhete (Funcionário)</h2>
        <form method="post">
            <div class="mb-3">
                <label for="nome_utilizador" class="form-label">Nome de Utilizador do Cliente</label>
                <input type="text" name="nome_utilizador" id="nome_utilizador" class="form-control" placeholder="Digite o nome de utilizador do cliente" required value="<%= request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador") : "" %>">
            </div>
            <div class="mb-3">
                <label for="local_origem" class="form-label">Origem</label>
                <select name="local_origem" id="local_origem" class="form-select" required onchange="this.form.submit()">
                    <option value="">Selecione a origem</option>
                    <% for (String origem : origens) { %>
                        <option value="<%= origem %>" <%= origem.equals(selectedOrigem) ? "selected" : "" %>><%= origem %></option>
                    <% } %>
                </select>
            </div>
            <div class="mb-3">
                <label for="local_destino" class="form-label">Destino</label>
                <select name="local_destino" id="local_destino" class="form-select" required onchange="this.form.submit()">
                    <option value="">Selecione o destino</option>
                    <% for (String destino : destinos) { %>
                        <option value="<%= destino %>" <%= destino.equals(selectedDestino) ? "selected" : "" %>><%= destino %></option>
                    <% } %>
                </select>
            </div>
            <div class="mb-3">
                <label for="horario" class="form-label">Horário</label>
                <select name="horario" id="horario" class="form-select" required>
                    <option value="">Selecione o horário</option>
                    <% for (String horario : horarios) { %>
                        <option value="<%= horario %>" <%= horario.equals(selectedHorario) ? "selected" : "" %>><%= horario %></option>
                    <% } %>
                </select>
            </div>
            <div class="mb-3">
                <label for="data_bilhete" class="form-label">Data da Viagem</label>
                <input type="date" name="data_bilhete" id="data_bilhete" class="form-control" required min="<%= java.time.LocalDate.now().format(java.time.format.DateTimeFormatter.ISO_LOCAL_DATE) %>" value="<%= request.getParameter("data_bilhete") != null ? request.getParameter("data_bilhete") : "" %>">
            </div>
            <button type="submit" name="comprar" class="btn btn-primary">Comprar Bilhete</button>
        </form>
    </div>
    <footer class="bg-primary text-white text-center py-3 mt-4" style = "position: relative; bottom: 0; margin-top: 20px;">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
</body>
</html>