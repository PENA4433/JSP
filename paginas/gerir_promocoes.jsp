<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\gerir_promocoes.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.text.NumberFormat" %>
<%@ page import="java.util.Locale" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Método auxiliar para escapar caracteres HTML (equivale ao htmlspecialchars do PHP)
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return "";
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;"); // Substitui < por &lt;
                    break;
                case '>':
                    sb.append("&gt;"); // Substitui > por &gt;
                    break;
                case '&':
                    sb.append("&amp;"); // Substitui & por &amp;
                    break;
                case '"':
                    sb.append("&quot;"); // Substitui " por &quot;
                    break;
                case '\'':
                    sb.append("&#039;"); // Substitui ' por &#039; (ou &apos;)
                    break;
                default:
                    sb.append(c); // Mantém o caractere normal
            }
        }
        return sb.toString();
    }

    // Método auxiliar para formatar números com um número fixo de casas decimais (semelhante ao number_format do PHP)
    private String formatNumber(double value, int decimals) {
        NumberFormat nf = NumberFormat.getNumberInstance(Locale.getDefault());
        nf.setMinimumFractionDigits(decimals); // Define o mínimo de casas decimais
        nf.setMaximumFractionDigits(decimals); // Define o máximo de casas decimais
        return nf.format(value); // Retorna o número formatado
    }
%>

<%
    PreparedStatement stmt = null; // PreparedStatement para consultas/preparação de SQL
    ResultSet rs = null; // ResultSet para armazenar resultados das consultas
    String msg = ""; // Mensagem para alertas de sucesso/erro que serão exibidas

    // Recebe filtros de pesquisa do utilizador (origem, destino e horário), evita nulls
    String origem = request.getParameter("origem") != null ? request.getParameter("origem").trim() : "";
    String destino = request.getParameter("destino") != null ? request.getParameter("destino").trim() : "";
    String horario_filter = request.getParameter("horario") != null ? request.getParameter("horario").trim() : "";

    List<Map<String, Object>> viagens = new ArrayList<>(); // Lista para armazenar viagens que correspondem à pesquisa

    try {
        // Verifica se o utilizador está autenticado e se é do tipo admin (tipo_utilizador = 3)
        if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
            response.sendRedirect("login.jsp"); // Redireciona para login se não for admin
            return; // Termina execução do script
        }

        // Processamento de pedidos POST para ativar ou desativar promoções
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            Integer id_viagem = null;
            try {
                id_viagem = Integer.parseInt(request.getParameter("id_viagem")); // Tenta obter o id da viagem
            } catch (NumberFormatException e) {
                msg = "<span style='color:red;'>ID de viagem inválido.</span>"; // Mensagem se o id for inválido
            }

            if (id_viagem != null) {
                // Ativar promoção
                if (request.getParameter("percentagem") != null) {
                    Double percentagem = null;
                    try {
                        percentagem = Double.parseDouble(request.getParameter("percentagem")); // Lê percentagem da promoção
                    } catch (NumberFormatException e) {
                        // Se inválido, permanece null e será tratado abaixo
                    }

                    // Valida a percentagem (deve estar entre 0 e 100)
                    if (percentagem != null && percentagem > 0 && percentagem < 100) {
                        // Obter preço original, preço atual e dados da viagem para calcular promoção
                        stmt = conn.prepareStatement("SELECT preco, preco_original, promocao_ativa, r.local_origem, r.local_destino, v.horario FROM viagens v JOIN rota r ON v.id_rota = r.id_rota WHERE id_viagem = ?");
                        stmt.setInt(1, id_viagem);
                        rs = stmt.executeQuery();

                        Map<String, Object> viagem = new HashMap<>();
                        if (rs.next()) {
                            viagem.put("preco", rs.getDouble("preco"));
                            viagem.put("preco_original", rs.getObject("preco_original")); // Pode ser null se não houver promoção ativa
                            viagem.put("promocao_ativa", rs.getInt("promocao_ativa"));
                            viagem.put("local_origem", rs.getString("local_origem"));
                            viagem.put("local_destino", rs.getString("local_destino"));
                            viagem.put("horario", rs.getString("horario"));
                        }

                        // Fecha ResultSet e Statement para libertar recursos
                        if (rs != null) {
                            try { rs.close(); } catch (SQLException e) { System.err.println("Erro ao fechar result set: " + e.getMessage()); }
                        }
                        if (stmt != null) {
                            try { stmt.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
                        }

                        if (!viagem.isEmpty()) {
                            double preco_original_val;
                            // Se preço original não existir, usa o preço atual como original
                            if (viagem.get("preco_original") == null) {
                                preco_original_val = (Double) viagem.get("preco");
                            } else {
                                preco_original_val = (Double) viagem.get("preco_original");
                            }
                            // Calcula o novo preço aplicando a percentagem de desconto
                            double novo_preco = preco_original_val * (1 - percentagem / 100);

                            // Atualiza a tabela viagens com o novo preço e ativa a promoção
                            stmt = conn.prepareStatement("UPDATE viagens SET preco = ?, preco_original = ?, promocao_ativa = 1 WHERE id_viagem = ?");
                            stmt.setDouble(1, novo_preco);
                            stmt.setDouble(2, preco_original_val);
                            stmt.setInt(3, id_viagem);

                            if (stmt.executeUpdate() > 0) {
                                // Insere alerta na tabela alertas para notificar sobre a promoção ativa
                                String msg_promocao = "Promoção ativa: Viagem de " + viagem.get("local_origem") + " para " + viagem.get("local_destino") + " às " + viagem.get("horario") + " agora a " + formatNumber(novo_preco, 2) + " €!";
                                PreparedStatement stmt_alerta = conn.prepareStatement("INSERT INTO alertas (mensagem) VALUES (?)");
                                stmt_alerta.setString(1, msg_promocao);
                                stmt_alerta.executeUpdate();

                                if (stmt_alerta != null) {
                                    try { stmt_alerta.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
                                }

                                msg = "<span style='color:green;'>Promoção ativada com sucesso!</span>";
                                response.sendRedirect(request.getRequestURI()); // PRG (Post/Redirect/Get) para evitar resubmissão do formulário
                                return; // Termina processamento
                            } else {
                                msg = "<span style='color:red;'>Erro ao ativar promoção.</span>";
                            }

                            if (stmt != null) {
                                try { stmt.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
                            }
                        } else {
                            msg = "<span style='color:red;'>Viagem não encontrada.</span>";
                        }
                    } else {
                        msg = "<span style='color:red;'>Dados inválidos. Percentagem deve ser entre 0 e 100.</span>";
                    }
                }
                // Desativar promoção
                else if (request.getParameter("desativar") != null) {
                    // Obtém dados da viagem para restaurar preço original e desativar promoção
                    stmt = conn.prepareStatement("SELECT preco_original, v.id_viagem, r.local_origem, r.local_destino, v.horario FROM viagens v JOIN rota r ON v.id_rota = r.id_rota WHERE v.id_viagem = ?");
                    stmt.setInt(1, id_viagem);
                    rs = stmt.executeQuery();

                    Map<String, Object> viagem = new HashMap<>();
                    if (rs.next()) {
                        viagem.put("preco_original", rs.getObject("preco_original")); // Pode ser null
                        viagem.put("id_viagem", rs.getInt("id_viagem"));
                        viagem.put("local_origem", rs.getString("local_origem"));
                        viagem.put("local_destino", rs.getString("local_destino"));
                        viagem.put("horario", rs.getString("horario"));
                    }

                    // Fecha recursos
                    if (rs != null) {
                        try { rs.close(); } catch (SQLException e) { System.err.println("Erro ao fechar result set: " + e.getMessage()); }
                    }
                    if (stmt != null) {
                        try { stmt.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
                    }

                    if (!viagem.isEmpty() && viagem.get("preco_original") != null) {
                        // Atualiza para restaurar preço original e desativar promoção
                        stmt = conn.prepareStatement("UPDATE viagens SET preco = preco_original, preco_original = NULL, promocao_ativa = 0 WHERE id_viagem = ?");
                        stmt.setInt(1, id_viagem);

                        if (stmt.executeUpdate() > 0) {
                            // Remove alerta correspondente da tabela alertas
                            String msg_promocao_prefix = "Promoção ativa: Viagem de " + viagem.get("local_origem") + " para " + viagem.get("local_destino") + " às " + viagem.get("horario") + " agora a ";
                            PreparedStatement stmt_alerta = conn.prepareStatement("DELETE FROM alertas WHERE mensagem LIKE CONCAT(?, '%')");
                            stmt_alerta.setString(1, msg_promocao_prefix);
                            stmt_alerta.executeUpdate();

                            if (stmt_alerta != null) {
                                try { stmt_alerta.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
                            }

                            msg = "<span style='color:green;'>Promoção desativada e preço restaurado!</span>";
                            response.sendRedirect(request.getRequestURI()); // PRG para evitar resubmissão
                            return;
                        } else {
                            msg = "<span style='color:red;'>Erro ao desativar promoção.</span>";
                        }

                        if (stmt != null) {
                            try { stmt.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
                        }
                    } else {
                        msg = "<span style='color:red;'>Não há promoção ativa para esta viagem.</span>";
                    }
                }
            }
        }

        // Consulta viagens com base nos filtros de pesquisa (origem, destino e horário)
        String query = "SELECT v.id_viagem, v.preco, v.preco_original, v.promocao_ativa, v.horario, r.local_origem, r.local_destino " +
                       "FROM viagens v JOIN rota r ON v.id_rota = r.id_rota " +
                       "WHERE r.local_origem LIKE ? AND r.local_destino LIKE ? AND (v.horario LIKE ? OR ? = '')";

        stmt = conn.prepareStatement(query);
        String search_origem = "%" + origem + "%";
        String search_destino = "%" + destino + "%";
        String search_horario_param = "%" + horario_filter + "%";

        // Define os parâmetros da query para o LIKE, permitindo pesquisas parciais
        stmt.setString(1, search_origem);
        stmt.setString(2, search_destino);
        stmt.setString(3, search_horario_param);
        stmt.setString(4, horario_filter); // Para o OR ? = '' ignorar o filtro se vazio

        rs = stmt.executeQuery();

        // Itera pelos resultados e adiciona cada viagem à lista
        while (rs.next()) {
            Map<String, Object> viagem_data = new HashMap<>();
            viagem_data.put("id_viagem", rs.getInt("id_viagem"));
            viagem_data.put("preco", rs.getDouble("preco"));
            viagem_data.put("preco_original", rs.getObject("preco_original")); // Pode ser null
            viagem_data.put("promocao_ativa", rs.getInt("promocao_ativa"));
            viagem_data.put("horario", rs.getString("horario"));
            viagem_data.put("local_origem", rs.getString("local_origem"));
            viagem_data.put("local_destino", rs.getString("local_destino"));
            viagens.add(viagem_data);
        }

        // Fecha recursos usados
        if (rs != null) {
            try { rs.close(); } catch (SQLException e) { System.err.println("Erro ao fechar result set: " + e.getMessage()); }
        }
        if (stmt != null) {
            try { stmt.close(); } catch (SQLException e) { System.err.println("Erro ao fechar statement: " + e.getMessage()); }
        }

    } catch (SQLException e) {
        // Mensagem de erro em caso de problema na base de dados
        msg = "<span style='color:red;'>Falha na conexão ou operação com a base de dados: " + e.getMessage() + "</span>";
        e.printStackTrace();
    } catch (Exception e) {
        // Mensagem de erro para exceções inesperadas
        msg = "<span style='color:red;'>Ocorreu um erro inesperado: " + e.getMessage() + "</span>";
        e.printStackTrace();
    } finally {
    }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Painel de Promoções - Viagens</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <style>
        body { font-family: 'Arial', sans-serif; background-color: #f8f9fa; }
        header { background-color: #0d6efd; color: white; padding: 10px 0 8px 0; text-align: center; height: 100px;}
        header h1 { font-size: 2em; font-weight: 600; letter-spacing: 2px; margin-bottom: 0; }
        .nav-link { color: white !important; }
        .container { margin-bottom: 80px; }
        footer { background-color: #0d6efd; position: relative; width: 100%; bottom: 0; height: 60px;}
        footer p { margin-top: 0; }
        table { border-collapse: collapse; width: 100%; }
        table, th, td { border: 1px solid #dee2e6; padding: 8px; }
        .form-control, .form-check-input { display: inline-block; }
        .btn-warning { color: #fff; background-color: #0d6efd; border: none;}
        .btn-warning:hover { background-color: #084298; }
        @media (max-width: 768px) {
            .nav-link { font-size: 1em; }
            header h1 { font-size: 1.3em; }
            .container { margin-bottom: 120px; }
        }
    </style>
</head>
<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="alertas.jsp">Voltar</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-5">
        <h1>Painel de Promoções de Viagens</h1>
        <% if (!msg.isEmpty()) { %>
            <div class='mb-3'><%= msg %></div>
        <% } %>

        <form method="get" class="mb-4">
            <div class="row">
                <div class="col-md-4">
                    <input type="text" name="origem" class="form-control" placeholder="Pesquisar Origem" value="<%= htmlspecialchars(origem) %>">
                </div>
                <div class="col-md-4">
                    <input type="text" name="destino" class="form-control" placeholder="Pesquisar Destino" value="<%= htmlspecialchars(destino) %>">
                </div>
                <div class="col-md-3">
                    <input type="text" name="horario" class="form-control" placeholder="Pesquisar Horário (ex: 08:00)" value="<%= htmlspecialchars(horario_filter) %>">
                </div>
                <div class="col-md-1">
                    <button type="submit" class="btn btn-primary w-100">Pesquisar</button>
                </div>
            </div>
        </form>

        <table class="table">
            <thead>
                <tr>
                    <th>Origem</th>
                    <th>Destino</th>
                    <th>Horário</th>
                    <th>Preço Atual</th>
                    <th>Preço Original</th>
                    <th>Desconto (%)</th>
                    <th>Novo Preço</th>
                    <th>Ação</th>
                </tr>
            </thead>
            <tbody>
                <% if (!viagens.isEmpty()) { 
                    for (Map<String, Object> viagem : viagens) { %>
                    <tr>
                        <td><%= htmlspecialchars((String) viagem.get("local_origem")) %></td>
                        <td><%= htmlspecialchars((String) viagem.get("local_destino")) %></td>
                        <td><%= htmlspecialchars((String) viagem.get("horario")) %></td>
                        <td><%= formatNumber(((Number) viagem.get("preco")).doubleValue(), 2) %>€</td>
                        <td>
                            <% if (viagem.get("preco_original") != null) { %>
                                <%= formatNumber(((Number) viagem.get("preco_original")).doubleValue(), 2) %>€
                            <% } else { %>
                                -
                            <% } %>
                        </td>
                        <td>
                            <form method="POST" style="display:inline;">
                                <input type="hidden" name="id_viagem" value="<%= viagem.get("id_viagem") %>">
                                <% if (((Integer) viagem.get("promocao_ativa")) == 0) { %>
                                    <input type="number" name="percentagem" class="form-control" min="1" max="99" step="0.01" placeholder="%" required>
                                <% } else { 
                                    double originalPrice = ((Number) viagem.get("preco_original")).doubleValue();
                                    double currentPrice = ((Number) viagem.get("preco")).doubleValue();
                                    double discount = 100 - (currentPrice / originalPrice * 100);
                                %>
                                    <input type="number" class="form-control" value="<%= formatNumber(discount, 2) %>" disabled>
                                <% } %>
                        </td>
                        <td>
                            <span class="novo-preco"></span>
                        </td>
                        <td>
                            <% if (((Integer) viagem.get("promocao_ativa")) == 0) { %>
                                <button type="submit" class="btn btn-warning">Ativar Promoção</button>
                            <% } else { %>
                                <button type="submit" name="desativar" value="1" class="btn btn-danger">Desativar Promoção</button>
                            <% } %>
                        </td>
                        </form>
                    </tr>
                <% } } else { %>
                    <tr>
                        <td colspan="8" class="text-center">Nenhuma viagem encontrada.</td>
                    </tr>
                <% } %>
            </tbody>
        </table>
    </div>

    <footer class="bg-primary text-white py-3">
        <div class="container text-center">
            <p class="mb-0">© 2023 FelixBus. Todos os direitos reservados.</p>
        </div>
    </footer>

    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        $(document).ready(function() {
            // Update the new price display on percentage change
            $('input[name="percentagem"]').on('input', function() {
                var $row = $(this).closest('tr');
                var percentagem = parseFloat($(this).val());
                var precoAtual = parseFloat($row.find('td:eq(3)').text().replace('€', '').replace(',', '.'));
                var novoPreco = precoAtual * (1 - (percentagem / 100));
                if (!isNaN(novoPreco)) {
                    $row.find('.novo-preco').text('Novo Preço: ' + novoPreco.toFixed(2).replace('.', ',') + '€');
                } else {
                    $row.find('.novo-preco').text('');
                }
            });
        });
    </script>
</body>
</html>