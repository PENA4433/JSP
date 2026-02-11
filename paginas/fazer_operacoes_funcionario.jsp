<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\fazer_operacoes_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.text.NumberFormat" %>
<%@ page import="java.util.Locale" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    Double saldo = null; // Usar Double permite verificar se o saldo está definido (null significa que não foi encontrado)
    String nome_utilizador_search = ""; // Variável para guardar o nome do utilizador que se quer procurar (para não conflitar com formulários)
    Integer id_utilizador_found = null; // Guardar o ID do utilizador encontrado na pesquisa

    try {
        // Apenas permite acesso se o utilizador estiver autenticado e for funcionário (tipo_utilizador = 2)
        if (session.getAttribute("id_utilizador") == null
            || session.getAttribute("tipo_utilizador") == null
            || !session.getAttribute("tipo_utilizador").equals(2)) {
            response.sendRedirect("login.jsp"); // Redireciona para login se não cumprir os requisitos
            return; // Termina a execução do JSP
        }

        // Processar o pedido se for método POST
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            if (request.getParameter("procurar_utilizador") != null) {
                // Caso seja pedido de pesquisa de utilizador pelo nome

                // Obter o nome do utilizador a procurar, retirando espaços em branco
                nome_utilizador_search = request.getParameter("nome_utilizador") != null
                    ? request.getParameter("nome_utilizador").trim()
                    : "";

                // Consulta para obter o ID do utilizador e o saldo da carteira
                stmt = conn.prepareStatement(
                    "SELECT u.id_utilizador, c.saldo FROM utilizador u INNER JOIN carteira c ON u.id_utilizador = c.id_carteira WHERE u.nome_utilizador = ?"
                );
                stmt.setString(1, nome_utilizador_search); // Define o parâmetro da query
                rs = stmt.executeQuery();

                if (rs.next()) {
                    // Se encontrar utilizador, guarda o ID e saldo
                    id_utilizador_found = rs.getInt("id_utilizador");
                    saldo = rs.getDouble("saldo");
                } else {
                    // Se não encontrar, alerta o utilizador e limpa saldo e ID
                    out.println("<script>alert('Carteira não encontrada para o utilizador especificado.');</script>");
                    saldo = null;
                    id_utilizador_found = null;
                }
                rs.close();
                stmt.close();

            } else if (request.getParameter("realizar_operacao") != null) {
                // Caso seja pedido para realizar operação financeira

                // Obter o ID do utilizador da carteira a operar
                id_utilizador_found = request.getParameter("id_utilizador") != null
                    ? Integer.parseInt(request.getParameter("id_utilizador"))
                    : null;

                double valor = 0.0;
                try {
                    // Tentar converter o valor recebido para double
                    valor = Double.parseDouble(request.getParameter("valor"));
                } catch (NumberFormatException e) {
                    // Se falhar, alerta e tenta re-obter o saldo para manter display correto
                    out.println("<script>alert('Valor inválido. Por favor, insira um número válido.');</script>");

                    if (id_utilizador_found != null) {
                        stmt = conn.prepareStatement("SELECT saldo FROM carteira WHERE id_carteira = ?");
                        stmt.setInt(1, id_utilizador_found);
                        rs = stmt.executeQuery();
                        if (rs.next()) {
                            saldo = rs.getDouble("saldo");
                        }
                        rs.close();
                        stmt.close();
                    }

                    // Mantém o nome do utilizador para exibição
                    nome_utilizador_search = request.getParameter("nome_utilizador_display") != null
                        ? request.getParameter("nome_utilizador_display").trim()
                        : "";
                    return; // Interrompe processamento para evitar continuar com valor inválido
                }

                String tipo_movimento = request.getParameter("tipo_movimento"); // Tipo de movimento (Depósito ou Levantamento)

                // Obtém o saldo atual da carteira do utilizador
                stmt = conn.prepareStatement("SELECT saldo FROM carteira WHERE id_carteira = ?");
                stmt.setInt(1, id_utilizador_found);
                rs = stmt.executeQuery();
                if (rs.next()) {
                    saldo = rs.getDouble("saldo");
                }
                rs.close();
                stmt.close();

                double novo_saldo = saldo; // Inicializa novo saldo com o saldo atual
                Integer carteira_origem = null;  // Para registar origem da movimentação
                Integer carteira_destino = null; // Para registar destino da movimentação
                boolean operacao_valida = false; // Flag para confirmar se operação é válida

                if (valor <= 0) {
                    // Valor negativo ou zero não é permitido
                    out.println("<script>alert('O valor da operação deve ser positivo.');</script>");
                } else if ("Depósito".equalsIgnoreCase(tipo_movimento) || "Deposito".equalsIgnoreCase(tipo_movimento)) {
                    // Se for depósito, adiciona ao saldo
                    novo_saldo = saldo + valor;
                    carteira_destino = id_utilizador_found;
                    operacao_valida = true;
                } else if ("Levantamento".equalsIgnoreCase(tipo_movimento)) {
                    // Se for levantamento, verifica se saldo é suficiente
                    if (valor <= saldo) {
                        novo_saldo = saldo - valor;
                        carteira_origem = id_utilizador_found;
                        operacao_valida = true;
                    } else {
                        // Saldo insuficiente para levantar o valor
                        out.println("<script>alert('Saldo insuficiente!');</script>");
                    }
                } else {
                    // Tipo de movimento inválido
                    out.println("<script>alert('Tipo de movimento inválido!');</script>");
                }

                if (operacao_valida) {
                    // Atualiza o saldo na tabela carteira
                    stmt = conn.prepareStatement("UPDATE carteira SET saldo = ? WHERE id_carteira = ?");
                    stmt.setDouble(1, novo_saldo);
                    stmt.setInt(2, id_utilizador_found);
                    stmt.executeUpdate();
                    stmt.close();

                    // Regista o movimento na tabela movimento
                    stmt = conn.prepareStatement(
                        "INSERT INTO movimento (carteira_origem, carteira_destino, valor, tipo_movimento, data_movimento) VALUES (?, ?, ?, ?, NOW())"
                    );
                    if (carteira_origem == null) {
                        stmt.setNull(1, java.sql.Types.INTEGER);
                    } else {
                        stmt.setInt(1, carteira_origem);
                    }
                    if (carteira_destino == null) {
                        stmt.setNull(2, java.sql.Types.INTEGER);
                    } else {
                        stmt.setInt(2, carteira_destino);
                    }
                    stmt.setDouble(3, valor);
                    stmt.setString(4, tipo_movimento);
                    stmt.executeUpdate();
                    stmt.close();

                    // Atualiza o saldo mostrado
                    saldo = novo_saldo;
                    out.println("<script>alert('Operação realizada com sucesso!');</script>");
                }

                // Mantém o nome do utilizador para exibição depois da operação
                nome_utilizador_search = request.getParameter("nome_utilizador_display") != null
                    ? request.getParameter("nome_utilizador_display").trim()
                    : "";
            }
        }

    } catch (SQLException e) {
        // Caso haja erro na base de dados, mostra alerta e imprime a stacktrace para debugging
        out.println("<script>alert('Falha na conexão ou operação com a base de dados: " + e.getMessage() + "');</script>");
        e.printStackTrace();
    } finally {
        // Fecha o ResultSet e PreparedStatement para evitar leaks
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

<!DOCTYPE html>
<html lang="pt">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Realizar Operação</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="fazer_operacoes_funcionario.css">
</head>

<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="carteira_funcionario.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-4">
        <div class="card">
            <div class="card-body">
                <h2 class="card-title">Realizar Operação (Funcionário)</h2>

                <form method="post" class="mb-4">
                    <div class="mb-3">
                        <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                        <input type="text" name="nome_utilizador" id="nome_utilizador" class="form-control" value="<%= nome_utilizador_search %>" required>
                    </div>
                    <button type="submit" name="procurar_utilizador" class="btn btn-primary">Procurar</button>
                </form>

                <% if (saldo != null && id_utilizador_found != null) { %>
                    <p class="card-text">Saldo Atual para <%= nome_utilizador_search %>: <%= NumberFormat.getCurrencyInstance(new Locale("pt", "PT")).format(saldo) %></p>

                     <form method="post">
                         <input type="hidden" name="id_utilizador" value="<%= id_utilizador_found %>">
                         <input type="hidden" name="nome_utilizador_display" value="<%= nome_utilizador_search %>"> <%-- To keep username in input after operation --%>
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
                         <button type="submit" name="realizar_operacao" class="btn btn-primary">Confirmar</button>
                     </form>
                 <% } %>
             </div>
         </div>
     </div>

     <footer class="bg-primary text-white text-center py-3">
         <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
     </footer>

     <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
 </body>

 </html>