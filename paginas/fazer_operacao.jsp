<%@ page import="java.sql.*" %>
 <%@ page import="javax.servlet.http.HttpSession" %>
 <%@ page import="java.text.NumberFormat" %>
 <%@ page import="java.util.Locale" %>
 <%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    double saldo = 0.0; // Inicializa o saldo da carteira com zero

    try {
        // Verifica se o utilizador está autenticado e se é do tipo cliente (tipo_utilizador = 1)
        // Caso contrário, redireciona para a página de login
        if (session.getAttribute("id_utilizador") == null 
            || session.getAttribute("tipo_utilizador") == null 
            || !session.getAttribute("tipo_utilizador").equals(1)) {
            response.sendRedirect("login.jsp");
            return; // Termina a execução do JSP após o redirecionamento
        }

        int id_utilizador = (Integer) session.getAttribute("id_utilizador"); // Obtém o id do utilizador da sessão

        // Consulta o saldo atual da carteira do utilizador
        stmt = conn.prepareStatement("SELECT saldo FROM carteira WHERE id_carteira = ?");
        stmt.setInt(1, id_utilizador); // Define o parâmetro id_carteira
        rs = stmt.executeQuery();
        if (rs.next()) {
            saldo = rs.getDouble("saldo"); // Obtém o saldo da base de dados
        } else {
        }
        rs.close();
        stmt.close();

        // Processa depósitos e levantamentos se o método HTTP for POST
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            double valor = 0.0; // Valor a depositar ou levantar
            try {
                // Tenta converter o parâmetro "valor" para double
                valor = Double.parseDouble(request.getParameter("valor"));
            } catch (NumberFormatException e) {
                // Valor inválido, mostra alerta em javascript e não prossegue com a transação
                out.println("<script>alert('Valor inválido. Por favor, insira um número válido.');</script>");

                // Reconsulta o saldo atual para garantir que o valor mostrado está atualizado
                stmt = conn.prepareStatement("SELECT saldo FROM carteira WHERE id_carteira = ?");
                stmt.setInt(1, id_utilizador);
                rs = stmt.executeQuery();
                if (rs.next()) {
                    saldo = rs.getDouble("saldo");
                }
                rs.close();
                stmt.close();
            }

            // Apenas prossegue se o valor for positivo
            if (valor > 0) {
                String tipo_movimento = request.getParameter("tipo_movimento"); // "deposito" ou "levantamento"
                double novo_saldo = saldo; // Inicializa novo saldo com o saldo atual

                Integer carteira_origem = null;  // Usado para registar movimentos (origem)
                Integer carteira_destino = null; // Usado para registar movimentos (destino)
                boolean transaction_successful = false; // Flag para indicar sucesso da operação

                tipo_movimento = request.getParameter("tipo_movimento");
                if ("deposito".equalsIgnoreCase(tipo_movimento)) {
                    // Depósito: saldo aumenta
                    novo_saldo = saldo + valor;
                    carteira_destino = id_utilizador; // A carteira de destino é do utilizador
                    transaction_successful = true;    // Marca a transação como bem sucedida
                } else if ("levantamento".equalsIgnoreCase(tipo_movimento)) {
                    // Levantamento: verifica se saldo é suficiente
                    if (valor <= saldo) {
                        novo_saldo = saldo - valor;
                        carteira_origem = id_utilizador; // A carteira de origem é do utilizador
                        transaction_successful = true;
                    } else {
                        // Saldo insuficiente, mostra alerta ao utilizador
                        out.println("<script>alert('Saldo insuficiente!');</script>");
                    }
                } else {
                    // Tipo de movimento inválido, alerta o utilizador
                    out.println("<script>alert('Tipo de movimento inválido!');</script>");
                }

                if (transaction_successful) {
                    // Atualiza o saldo na tabela carteira
                    stmt = conn.prepareStatement("UPDATE carteira SET saldo = ? WHERE id_carteira = ?");
                    stmt.setDouble(1, novo_saldo);
                    stmt.setInt(2, id_utilizador);
                    stmt.executeUpdate();
                    stmt.close();

                    // Regista o movimento na tabela movimento com data atual
                    stmt = conn.prepareStatement("INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) VALUES (?, ?, ?, ?, NOW())");

                    // Define carteira_origem (pode ser null)
                    if (carteira_origem == null) {
                        stmt.setNull(1, java.sql.Types.INTEGER);
                    } else {
                        stmt.setInt(1, carteira_origem);
                    }

                    // Define carteira_destino (pode ser null)
                    if (carteira_destino == null) {
                        stmt.setNull(2, java.sql.Types.INTEGER);
                    } else {
                        stmt.setInt(2, carteira_destino);
                    }

                    stmt.setDouble(3, valor);           // Define o valor da operação
                    stmt.setString(4, tipo_movimento);  // Define o tipo de movimento ("deposito" ou "levantamento")
                    stmt.executeUpdate();
                    stmt.close();

                    // Atualiza o saldo apresentado no ecrã para refletir o novo valor
                    saldo = novo_saldo;
                }
            } else {
                // Valor não é positivo, alerta o utilizador
                out.println("<script>alert('O valor deve ser positivo!');</script>");
            }
        }
    } catch (SQLException e) {
        // Caso ocorra algum erro na BD, mostra alerta com a mensagem do erro e imprime stacktrace
        out.println("<script>alert('Falha na conexão ou operação com a base de dados: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } finally {
        // Fecha recursos para evitar fugas de memória
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Realizar Movimento</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="fazer_operacao.css">
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="carteira_cliente.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <div class="card">
            <div class="card-body">
                <h2 class="card-title">Saldo da Carteira</h2>
                <p class="card-text">Saldo: <%= NumberFormat.getCurrencyInstance(new Locale("pt", "PT")).format(saldo) %></p>

                <form method="post">
                    <div class="mb-3">
                        <label for="tipo_movimento" class="form-label">Tipo de Movimento:</label>
                        <select name="tipo_movimento" id="tipo_movimento" class="form-select">
                            <option value="deposito">Depósito</option>
                            <option value="levantamento">Levantamento</option>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label for="valor" class="form-label">Valor:</label>
                        <input type="number" name="valor" id="valor" class="form-control" step="0.01" required>
                    </div>
                    <button type="submit" class="btn btn-primary">Confirmar</button>
                </form>
            </div>
        </div>
    </div>

    <footer class="bg-primary text-white text-center py-3">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <%-- Assuming script.js exists and is relevant, otherwise remove --%>
    <script src="script.js"></script>
</body>

</html>