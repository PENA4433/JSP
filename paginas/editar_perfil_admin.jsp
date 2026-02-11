<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\editar_perfil_admin.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.math.BigInteger" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Equivalente à função htmlspecialchars do PHP
    private String htmlspecialchars(String text) {
        if (text == null || text.isEmpty()) {
            return "";
        }
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            switch (c) {
                case '<':
                    sb.append("&lt;");  // Substitui '<' por &lt;
                    break;
                case '>':
                    sb.append("&gt;");  // Substitui '>' por &gt;
                    break;
                case '&':
                    sb.append("&amp;"); // Substitui '&' por &amp;
                    break;
                case '"':
                    sb.append("&quot;"); // Substitui '"' por &quot;
                    break;
                case '\'':
                    sb.append("&#039;"); // Substitui apóstrofe por código HTML numérico
                    break;
                default:
                    sb.append(c); // Caracteres normais mantêm-se iguais
            }
        }
        return sb.toString(); // Retorna o texto escapado
    }

    // Função auxiliar para calcular o hash MD5 de uma string
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5"); // Obter instância MD5
            byte[] messageDigest = md.digest(input.getBytes());   // Calcular hash da string em bytes
            BigInteger no = new BigInteger(1, messageDigest);     // Converter para número positivo
            String hashtext = no.toString(16);                     // Converter para hexadecimal
            while (hashtext.length() < 32) {                       // Garantir 32 caracteres (padding com zeros)
                hashtext = "0" + hashtext;
            }
            return hashtext; // Retorna o hash MD5 em hexadecimal
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new RuntimeException(e); // Em caso de erro, lança exceção runtime
        }
    }

    // Função para obter a data atual no formato ISO YYYY-MM-DD
    private String getCurrentDate() {
        return LocalDate.now().format(DateTimeFormatter.ISO_LOCAL_DATE);
    }
%>

<%
    PreparedStatement stmt = null; // Objeto para comandos SQL preparados
    ResultSet rs = null;           // Objeto para resultados de query SQL

    String msg = ""; // Variável para mensagens de feedback ao utilizador (sucesso ou erro)
    java.util.Map<String, Object> utilizador = null; // Mapa para armazenar dados do utilizador pesquisado
    Integer id_utilizador_to_edit = null; // ID do utilizador que está a ser editado

    // Gestão da sessão e controlo de acesso
    HttpSession session = request.getSession();
    // Verifica se o utilizador está logado e se é administrador (tipo_utilizador == 3)
    if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
        response.sendRedirect("login.jsp"); // Se não for admin ou não logado, redireciona para login
        return; // Para a execução da página
    }

    try {
        // --- PROCESSAMENTO DA PESQUISA DE UTILIZADOR (pedido GET) ---
        if ("GET".equalsIgnoreCase(request.getMethod()) && request.getParameter("pesquisar") != null) {
            String pesquisa = request.getParameter("pesquisa").trim(); // Obtém o valor do campo pesquisa e remove espaços
            String selectUserSql;

            if (pesquisa.matches("\\d+")) { // Se o texto contém apenas dígitos (ID do utilizador)
                selectUserSql = "SELECT * FROM utilizador WHERE id_utilizador = ?"; // Pesquisa por ID
                stmt = conn.prepareStatement(selectUserSql);
                stmt.setInt(1, Integer.parseInt(pesquisa)); // Associa o ID ao parâmetro SQL
            } else { // Caso contrário, assume que é nome de utilizador
                selectUserSql = "SELECT * FROM utilizador WHERE nome_utilizador = ?"; // Pesquisa por username
                stmt = conn.prepareStatement(selectUserSql);
                stmt.setString(1, pesquisa); // Associa o nome ao parâmetro SQL
            }
            
            rs = stmt.executeQuery(); // Executa a consulta
            if (rs.next()) { // Se encontrar resultado
                utilizador = new java.util.HashMap<>(); // Inicializa mapa para guardar dados
                utilizador.put("id_utilizador", rs.getInt("id_utilizador"));
                utilizador.put("nome_utilizador", rs.getString("nome_utilizador"));
                utilizador.put("password", rs.getString("password")); // Password fica guardada mas não mostrada/editada diretamente
                utilizador.put("tipo_utilizador", rs.getInt("tipo_utilizador"));
                utilizador.put("nome_completo", rs.getString("nome_completo"));
                utilizador.put("data_nascimento", rs.getString("data_nascimento"));
                utilizador.put("email", rs.getString("email"));
                utilizador.put("telemovel", rs.getString("telemovel"));
            }
            rs.close(); // Fecha ResultSet
            stmt.close(); // Fecha Statement

            if (utilizador == null) {
                // Caso não encontre utilizador, mostra mensagem de erro
                msg = "<div class='alert alert-danger'>Utilizador não encontrado.</div>";
            } else if ((Integer) utilizador.get("tipo_utilizador") == 3) {
                // Proíbe edição de utilizadores administradores (tipo 3)
                msg = "<div class='alert alert-danger'>Não é permitido editar perfis de administradores!</div>";
                utilizador = null; // Não mostra formulário para editar
            } else {
                // Guarda o ID do utilizador para edição posterior
                id_utilizador_to_edit = (Integer) utilizador.get("id_utilizador");
            }
        }

        // --- PROCESSAMENTO DA ATUALIZAÇÃO DO PERFIL (pedido POST) ---
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("nome_utilizador") != null) {
            // Obtém o parâmetro oculto que identifica qual utilizador está a ser editado
            String currentSearchParam = request.getParameter("current_id_or_username_for_post"); // Exemplo: "42" ou "joaosilva"

            // Re-obter dados do utilizador para garantir consistência dos dados
            if (currentSearchParam != null && !currentSearchParam.isEmpty()) {
                String reFetchSql;
                if (currentSearchParam.matches("\\d+")) { // Se for ID numérico
                    reFetchSql = "SELECT * FROM utilizador WHERE id_utilizador = ?";
                    stmt = conn.prepareStatement(reFetchSql);
                    stmt.setInt(1, Integer.parseInt(currentSearchParam));
                } else { // Se for nome de utilizador
                    reFetchSql = "SELECT * FROM utilizador WHERE nome_utilizador = ?";
                    stmt = conn.prepareStatement(reFetchSql);
                    stmt.setString(1, currentSearchParam);
                }
                rs = stmt.executeQuery();
                if(rs.next()){
                    // Preenche o mapa com os dados atuais do utilizador
                    utilizador = new java.util.HashMap<>();
                    utilizador.put("id_utilizador", rs.getInt("id_utilizador"));
                    utilizador.put("nome_utilizador", rs.getString("nome_utilizador"));
                    utilizador.put("password", rs.getString("password"));
                    utilizador.put("tipo_utilizador", rs.getInt("tipo_utilizador"));
                    utilizador.put("nome_completo", rs.getString("nome_completo"));
                    utilizador.put("data_nascimento", rs.getString("data_nascimento"));
                    utilizador.put("email", rs.getString("email"));
                    utilizador.put("telemovel", rs.getString("telemovel"));
                    id_utilizador_to_edit = (Integer) utilizador.get("id_utilizador"); // Guarda o ID para update
                }
                rs.close();
                stmt.close();
            }

            // Se não encontrou o utilizador para editar, mostra erro
            if (utilizador == null || id_utilizador_to_edit == null) {
                msg = "<div class='alert alert-danger'>Erro: Utilizador para edição não identificado. Por favor, pesquise novamente.</div>";
            } else {
                // Listas para montar a query UPDATE dinamicamente
                java.util.List<String> campos = new java.util.ArrayList<>();
                java.util.List<Object> params = new java.util.ArrayList<>();
                String tipos = ""; // String para identificar tipos dos parâmetros ("s" para String, "i" para int)

                // Obtem dados do formulário
                String novo_nome_utilizador = request.getParameter("nome_utilizador").trim();

                // Se o nome do utilizador foi alterado
                if (!novo_nome_utilizador.equals(utilizador.get("nome_utilizador"))) {
                    // Verifica se já existe outro utilizador com o mesmo nome
                    String checkNameSql = "SELECT COUNT(*) FROM utilizador WHERE nome_utilizador = ? AND id_utilizador != ?";
                    stmt = conn.prepareStatement(checkNameSql);
                    stmt.setString(1, novo_nome_utilizador);
                    stmt.setInt(2, id_utilizador_to_edit);
                    rs = stmt.executeQuery();
                    rs.next();
                    int exists = rs.getInt(1);
                    rs.close();
                    stmt.close();

                    if (exists > 0) {
                        // Nome já usado por outro, mensagem de erro
                        msg = "<div class='alert alert-danger'>Já existe um utilizador com esse nome!</div>";
                    } else {
                        // Nome válido e livre, adiciona para atualizar
                        campos.add("nome_utilizador=?");
                        tipos += "s";
                        params.add(novo_nome_utilizador);
                    }
                }

                // Tipo de utilizador (ex: cliente, admin)
                int novo_tipo = Integer.parseInt(request.getParameter("tipo_utilizador"));
                if (novo_tipo != (Integer) utilizador.get("tipo_utilizador")) {
                    campos.add("tipo_utilizador=?");
                    tipos += "i";
                    params.add(novo_tipo);
                }

                // Password: se foi preenchida, atualiza (com hash MD5)
                String novapass = request.getParameter("password").trim();
                if (!novapass.isEmpty()) {
                    campos.add("password=?");
                    tipos += "s";
                    params.add(md5(novapass)); // Atenção: MD5 inseguro, usar bcrypt em ambiente real
                }

                // Campos específicos do cliente (podem estar vazios caso tipo mude)
                String novo_nome_completo = request.getParameter("nome_completo").trim();
                if (!novo_nome_completo.equals(utilizador.get("nome_completo") == null ? "" : utilizador.get("nome_completo"))) {
                    campos.add("nome_completo=?");
                    tipos += "s";
                    params.add(novo_nome_completo);
                }

                // Data de nascimento: considera null se vazio
                String nova_data_nascimento = request.getParameter("data_nascimento");
                if (!((nova_data_nascimento == null || nova_data_nascimento.isEmpty()) && (utilizador.get("data_nascimento") == null || ((String)utilizador.get("data_nascimento")).isEmpty())) &&
                    !(nova_data_nascimento != null && nova_data_nascimento.equals(utilizador.get("data_nascimento")))) {
                    campos.add("data_nascimento=?");
                    tipos += "s"; // Data é string para bind param
                    params.add(nova_data_nascimento.isEmpty() ? null : nova_data_nascimento);
                }

                // Email
                String novo_email = request.getParameter("email").trim();
                if (!novo_email.equals(utilizador.get("email") == null ? "" : utilizador.get("email"))) {
                    campos.add("email=?");
                    tipos += "s";
                    params.add(novo_email);
                }

                // Telemóvel
                String novo_telemovel = request.getParameter("telemovel").trim();
                if (!novo_telemovel.equals(utilizador.get("telemovel") == null ? "" : utilizador.get("telemovel"))) {
                    campos.add("telemovel=?");
                    tipos += "s";
                    params.add(novo_telemovel);
                }

                // Se houver campos a atualizar e nenhuma mensagem de erro
                if (campos.size() > 0 && msg.isEmpty()) {
                    // Monta a query UPDATE com os campos dinâmicos
                    String sqlUpdate = "UPDATE utilizador SET " + String.join(", ", campos) + " WHERE id_utilizador = ?";
                    stmt = conn.prepareStatement(sqlUpdate);

                    // Define os parâmetros na query
                    for (int i = 0; i < params.size(); i++) {
                        Object p = params.get(i);
                        if (p == null) {
                            stmt.setNull(i + 1, Types.VARCHAR);
                        } else if (p instanceof Integer) {
                            stmt.setInt(i + 1, (Integer) p);
                        } else {
                            stmt.setString(i + 1, p.toString());
                        }
                    }
                    // Último parâmetro é o ID do utilizador (condição WHERE)
                    stmt.setInt(params.size() + 1, id_utilizador_to_edit);

                    // Executa a atualização
                    int updated = stmt.executeUpdate();
                    stmt.close();

                    if (updated > 0) {
                        msg = "<div class='alert alert-success'>Perfil atualizado com sucesso!</div>";
                    } else {
                        msg = "<div class='alert alert-danger'>Erro ao atualizar o perfil.</div>";
                    }
                } else if (msg.isEmpty()) {
                    msg = "<div class='alert alert-info'>Nenhuma alteração feita.</div>";
                }

                // Após atualização, recarrega os dados para mostrar no formulário
                String reloadSql = "SELECT * FROM utilizador WHERE id_utilizador = ?";
                stmt = conn.prepareStatement(reloadSql);
                stmt.setInt(1, id_utilizador_to_edit);
                rs = stmt.executeQuery();
                if (rs.next()) {
                    utilizador = new java.util.HashMap<>();
                    utilizador.put("id_utilizador", rs.getInt("id_utilizador"));
                    utilizador.put("nome_utilizador", rs.getString("nome_utilizador"));
                    utilizador.put("password", rs.getString("password"));
                    utilizador.put("tipo_utilizador", rs.getInt("tipo_utilizador"));
                    utilizador.put("nome_completo", rs.getString("nome_completo"));
                    utilizador.put("data_nascimento", rs.getString("data_nascimento"));
                    utilizador.put("email", rs.getString("email"));
                    utilizador.put("telemovel", rs.getString("telemovel"));
                }
                rs.close();
                stmt.close();
            }
        }
    } catch (SQLException e) {
        msg = "<div class='alert alert-danger'>Erro na base de dados: " + htmlspecialchars(e.getMessage()) + "</div>";
    }
%>

<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FelixBus - Editar Perfil</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="perfil_cliente.css" rel="stylesheet"> <%-- Adjust path if necessary --%>
    <style>
        .optional-fields {
            display: none;
        }
    </style>
</head>
<body>
    <header class="bg-primary text-white py-3">
        <div class="container d-flex justify-content-between align-items-center">
            <h1 class="m-0">FelixBus</h1>
            <nav class="navbar">
                <ul class="navbar-nav d-flex flex-row align-items-center">
                    <li class="nav-item mx-2"><a class="nav-link menu-link" href="menu_admin.jsp">Voltar</a></li> <%-- Assuming menu_admin.jsp --%>
                </ul>
            </nav>
        </div>
    </header>

    <div class="container mt-5" style="max-width: 600px;">
        <h2 class="mb-4">Editar Perfil</h2>
        <% if (!msg.isEmpty()) { %>
            <%= msg %>
        <% } %>
        <form method="get" class="row g-3 mb-4">
            <div class="col-md-8">
                <input type="text" name="pesquisa" class="form-control" placeholder="ID ou Nome de Utilizador" required value="<%= request.getParameter("pesquisa") != null ? htmlspecialchars(request.getParameter("pesquisa")) : "" %>">
            </div>
            <div class="col-md-4">
                <button type="submit" class="btn btn-primary w-100" name="pesquisar">Pesquisar</button>
            </div>
        </form>

        <% if (utilizador != null) { %>
        <form method="post">
            <input type="hidden" name="current_id_or_username_for_post" value="<%= utilizador.get("id_utilizador") %>"> <%-- Pass current user's ID to POST --%>
            <div class="mb-3">
                <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" value="<%= htmlspecialchars((String)utilizador.get("nome_utilizador")) %>" required>
            </div>
            <div class="mb-3">
                <label for="password" class="form-label">Nova Palavra-passe (deixe em branco para manter)</label>
                <input type="password" class="form-control" id="password" name="password">
            </div>
            <div class="mb-3">
                <label for="tipo_utilizador" class="form-label">Tipo de Utilizador</label>
                <select class="form-select" id="tipo_utilizador" name="tipo_utilizador" required onchange="toggleClientFields()">
                    <option value="1" <%= (Integer)utilizador.get("tipo_utilizador") == 1 ? "selected" : "" %>>Cliente</option>
                    <option value="2" <%= (Integer)utilizador.get("tipo_utilizador") == 2 ? "selected" : "" %>>Funcionário</option>
                    <%-- Note: Admin profiles cannot be edited via this form per PHP logic --%>
                </select>
            </div>
            <div id="campos_cliente" class="optional-fields">
                <div class="mb-3">
                    <label for="nome_completo" class="form-label">Nome Completo</label>
                    <input type="text" class="form-control" id="nome_completo" name="nome_completo" value="<%= htmlspecialchars(utilizador.get("nome_completo") != null ? (String)utilizador.get("nome_completo") : "") %>">
                </div>
                <div class="mb-3">
                    <label for="data_nascimento" class="form-label">Data de Nascimento</label>
                    <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" value="<%= htmlspecialchars(utilizador.get("data_nascimento") != null ? (String)utilizador.get("data_nascimento") : "") %>" max="<%= getCurrentDate() %>">
                </div>
                <div class="mb-3">
                    <label for="email" class="form-label">Email</label>
                    <input type="email" class="form-control" id="email" name="email" value="<%= htmlspecialchars(utilizador.get("email") != null ? (String)utilizador.get("email") : "") %>">
                </div>
                <div class="mb-3">
                    <label for="telemovel" class="form-label">Telemóvel</label>
                    <input type="text" class="form-control" id="telemovel" name="telemovel"
                            value="<%= htmlspecialchars(utilizador.get("telemovel") != null ? (String)utilizador.get("telemovel") : "") %>"
                            pattern="\d{9}" maxlength="9" inputmode="numeric">
                </div>
            </div>
            <button type="submit" class="btn btn-primary w-100">Guardar Alterações</button>
        </form>
        <% endif; %>
    </div>

    <footer class="bg-primary text-white text-center py-3 mt-5">
        <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
    </footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        // Function to show/hide client-specific fields
        function toggleClientFields() {
            var tipoUtilizador = document.getElementById('tipo_utilizador').value;
            var camposCliente = document.getElementById('campos_cliente');
            var clientInputs = camposCliente.querySelectorAll('input[name="nome_completo"], input[name="data_nascimento"], input[name="email"], input[name="telemovel"]');

            if (tipoUtilizador === '1') { // Cliente
                camposCliente.style.display = 'block';
                clientInputs.forEach(function(input) {
                    input.setAttribute('required', 'required');
                });
            } else {
                camposCliente.style.display = 'none';
                clientInputs.forEach(function(input) {
                    input.removeAttribute('required');
                });
            }
        }

        // Call on page load and whenever the select box changes
        document.addEventListener('DOMContentLoaded', function() {
            toggleClientFields(); // Initial call
        });
    </script>
</body>
</html>

<%
    } catch (ClassNotFoundException e) {
        System.err.println("JDBC Driver not found: " + e.getMessage());
        out.println("<div class='alert alert-danger'>Erro interno do servidor: driver de base de dados não encontrado.</div>");
    } catch (SQLException e) {
        System.err.println("Database error: " + e.getMessage());
        out.println("<div class='alert alert-danger'>Erro no servidor: " + htmlspecialchars(e.getMessage()) + "</div>");
    } finally {
        // Close JDBC resources
        try { if (rs != null) rs.close(); } catch (SQLException e) { /* Log error */ }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { /* Log error */ }
        //try { if (conn != null) conn.close(); } catch (SQLException e) { /* Log error */ }
    }
%>