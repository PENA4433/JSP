<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\editar_utilizador_admin.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Arrays" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.security.NoSuchAlgorithmException" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Função auxiliar para gerar hash MD5, compatível com a função md5() do PHP,
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] messageDigest = md.digest(input.getBytes());
            StringBuilder sb = new StringBuilder();
            for (byte b : messageDigest) {
                sb.append(String.format("%02x", b)); // Formata cada byte para hexadecimal com 2 dígitos
            }
            return sb.toString(); // Retorna o hash MD5 em formato hexadecimal
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException(e); // Lança exceção caso o algoritmo não exista
        }
    }
%>

<%
    PreparedStatement stmt = null;
    ResultSet rs = null;

    int id_utilizador = 0;
    try {
        // Tenta obter o parâmetro "id" do pedido HTTP e convertê-lo para inteiro
        id_utilizador = Integer.parseInt(request.getParameter("id"));
    } catch (NumberFormatException e) {
        // Caso "id" seja inválido ou não exista, redireciona para uma página de erro (ou outra adequada)
        response.sendRedirect("error.jsp");
        return; // Interrompe a execução do restante código
    }

    String msg = ""; // Variável para mensagens de feedback (erro, sucesso, etc.)

    // Variáveis para armazenar dados do utilizador, usadas para pré-preencher o formulário
    String nome_utilizador = "";
    String nome_completo = "";
    String data_nascimento = "";
    String email = "";
    String telemovel = "";
    int tipo_utilizador_db = 0; // Para evitar conflito com a variável de sessão

    try {
        HttpSession session = request.getSession();

        // Controla o acesso: só permite continuar se o utilizador estiver autenticado e for admin (tipo_utilizador == 3)
        if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(3)) {
            response.sendRedirect("login.jsp"); // Caso contrário, redireciona para login
            return;
        }

        // Buscar dados atuais do utilizador para preencher o formulário (edição)
        stmt = conn.prepareStatement("SELECT nome_utilizador, nome_completo, data_nascimento, email, telemovel, tipo_utilizador FROM utilizador WHERE id_utilizador = ?");
        stmt.setInt(1, id_utilizador);
        rs = stmt.executeQuery();

        if (rs.next()) {
            // Preenche as variáveis com os dados obtidos da base de dados
            nome_utilizador = rs.getString("nome_utilizador");
            nome_completo = rs.getString("nome_completo");
            data_nascimento = rs.getString("data_nascimento");
            email = rs.getString("email");
            telemovel = rs.getString("telemovel");
            tipo_utilizador_db = rs.getInt("tipo_utilizador");
        } else {
            // Caso o utilizador não seja encontrado, mostra mensagem de erro
            msg = "<div class='alert alert-danger'>Utilizador não encontrado!</div>";
            // Opcional: redirecionar para a lista de utilizadores
            // response.sendRedirect("lista_utilizadores.jsp");
            // return;
        }
        rs.close();
        stmt.close();

        // Processa o pedido POST para atualizar os dados do utilizador se o formulário foi submetido com "editar"
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("editar") != null) {
            // Obtém os novos valores do formulário, garantindo que não sejam nulos e removendo espaços desnecessários
            String novo_nome_utilizador = request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador").trim() : "";
            String nova_password = request.getParameter("password") != null ? request.getParameter("password").trim() : "";
            String novo_nome_completo = request.getParameter("nome_completo") != null ? request.getParameter("nome_completo").trim() : "";
            String nova_data_nascimento = request.getParameter("data_nascimento") != null ? request.getParameter("data_nascimento").trim() : "";
            String novo_email = request.getParameter("email") != null ? request.getParameter("email").trim() : "";
            String novo_telemovel = request.getParameter("telemovel") != null ? request.getParameter("telemovel").trim() : "";

            // Verifica se já existe outro utilizador com o mesmo nome de utilizador, exceto o atual
            stmt = conn.prepareStatement("SELECT COUNT(*) FROM utilizador WHERE nome_utilizador = ? AND id_utilizador != ?");
            stmt.setString(1, novo_nome_utilizador);
            stmt.setInt(2, id_utilizador);
            rs = stmt.executeQuery();
            int existe = 0;
            if (rs.next()) {
                existe = rs.getInt(1); // Número de utilizadores com o mesmo nome
            }
            rs.close();
            stmt.close();

            if (existe > 0) {
                // Nome de utilizador já existe - não permite atualização
                msg = "<div class='alert alert-danger'>Já existe um utilizador com esse nome!</div>";
            } else {
                // Preparar atualização dinâmica apenas dos campos que foram alterados
                List<String> campos = new ArrayList<>();
                StringBuilder tipos = new StringBuilder(); // Guarda tipos de dados para bind dinâmico
                List<Object> params = new ArrayList<>();   // Valores para bind no PreparedStatement

                // Para cada campo, verifica se o valor mudou e adiciona à query
                if (!novo_nome_utilizador.isEmpty() && !novo_nome_utilizador.equals(nome_utilizador)) {
                    campos.add("nome_utilizador=?");
                    tipos.append("s"); // s = string
                    params.add(novo_nome_utilizador);
                }
                if (!nova_password.isEmpty()) {
                    campos.add("password=?");
                    tipos.append("s");
                    params.add(md5(nova_password)); // Guarda password encriptada com MD5
                }
                if (!novo_nome_completo.isEmpty() && !novo_nome_completo.equals(nome_completo)) {
                    campos.add("nome_completo=?");
                    tipos.append("s");
                    params.add(novo_nome_completo);
                }
                if (!nova_data_nascimento.isEmpty() && !nova_data_nascimento.equals(data_nascimento)) {
                    campos.add("data_nascimento=?");
                    tipos.append("s");
                    params.add(nova_data_nascimento);
                }
                if (!novo_email.isEmpty() && !novo_email.equals(email)) {
                    campos.add("email=?");
                    tipos.append("s");
                    params.add(novo_email);
                }
                if (!novo_telemovel.isEmpty() && !novo_telemovel.equals(telemovel)) {
                    campos.add("telemovel=?");
                    tipos.append("s");
                    params.add(novo_telemovel);
                }

                if (!campos.isEmpty()) {
                    // Monta a query SQL com os campos a atualizar
                    String sql = "UPDATE utilizador SET " + String.join(", ", campos) + " WHERE id_utilizador=?";
                    tipos.append("i"); // id_utilizador é inteiro
                    params.add(id_utilizador);

                    stmt = conn.prepareStatement(sql);

                    // Define os parâmetros no PreparedStatement de forma dinâmica, conforme tipos
                    for (int i = 0; i < params.size(); i++) {
                        Object param = params.get(i);
                        char type = tipos.charAt(i);
                        switch (type) {
                            case 's': stmt.setString(i + 1, (String) param); break;
                            case 'i': stmt.setInt(i + 1, (Integer) param); break;
                            // Poderia adicionar outros tipos conforme necessário
                        }
                    }

                    if (stmt.executeUpdate() > 0) {
                        // Atualização feita com sucesso - mensagem de sucesso
                        msg = "<div class='alert alert-success'>Utilizador atualizado com sucesso!</div>";

                        // Volta a buscar os dados atualizados para refletir no formulário
                        stmt = conn.prepareStatement("SELECT nome_utilizador, nome_completo, data_nascimento, email, telemovel, tipo_utilizador FROM utilizador WHERE id_utilizador = ?");
                        stmt.setInt(1, id_utilizador);
                        rs = stmt.executeQuery();
                        if (rs.next()) {
                            nome_utilizador = rs.getString("nome_utilizador");
                            nome_completo = rs.getString("nome_completo");
                            data_nascimento = rs.getString("data_nascimento");
                            email = rs.getString("email");
                            telemovel = rs.getString("telemovel");
                            tipo_utilizador_db = rs.getInt("tipo_utilizador");
                        }
                        rs.close();
                        stmt.close();
                    } else {
                        // Caso a atualização não altere nenhuma linha, mostra erro
                        msg = "<div class='alert alert-danger'>Erro ao atualizar utilizador: " + stmt.getWarnings() + "</div>";
                    }
                } else {
                    // Nenhuma alteração detectada no formulário
                    msg = "<div class='alert alert-info'>Nenhuma alteração efetuada.</div>";
                }
            }
        }

    } catch (ClassNotFoundException e) {
        // Exceção para driver JDBC não encontrado
        msg = "<div class='alert alert-danger'>Erro: Driver JDBC do MySQL não encontrado.</div>";
        e.printStackTrace();
    } catch (SQLException e) {
        // Exceção para problemas na conexão ou execução SQL
        msg = "<div class='alert alert-danger'>Falha na conexão ou operação com a base de dados: " + e.getMessage() + "</div>";
        e.printStackTrace();
    } finally {
        // Fecha recursos abertos para evitar leaks
        try { if (rs != null) rs.close(); } catch (SQLException e) { e.printStackTrace(); }
        try { if (stmt != null) stmt.close(); } catch (SQLException e) { e.printStackTrace(); }
    }
%>

 <!DOCTYPE html>
 <html lang="pt">
 <head>
     <meta charset="UTF-8">
     <title>Editar Utilizador</title>
     <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
 </head>
 <body>
 <div class="container mt-5" style="max-width: 600px;">
     <div class="d-flex justify-content-between align-items-center mb-4">
         <h2>Editar Utilizador</h2>
         <a href="gerir_utilizadores.jsp" class="btn btn-secondary">Voltar</a>
     </div>
     
     <% if (!msg.isEmpty()) { out.println(msg); } %>

     <form method="post">
         <div class="mb-3">
             <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
             <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" value="<%= nome_utilizador %>" required>
         </div>
         <div class="mb-3">
             <label for="password" class="form-label">Nova Palavra-passe (opcional)</label>
             <input type="password" class="form-control" id="password" name="password">
         </div>
         <div class="mb-3">
             <label for="nome_completo" class="form-label">Nome Completo</label>
             <input type="text" class="form-control" id="nome_completo" name="nome_completo" value="<%= nome_completo %>">
         </div>
         <div class="mb-3">
             <label for="data_nascimento" class="form-label">Data de Nascimento</label>
             <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" value="<%= data_nascimento %>">
         </div>
         <div class="mb-3">
             <label for="email" class="form-label">Email</label>
             <input type="email" class="form-control" id="email" name="email" value="<%= email %>">
         </div>
         <div class="mb-3">
             <label for="telemovel" class="form-label">Telemóvel</label>
             <input type="text" class="form-control" id="telemovel" name="telemovel" value="<%= telemovel %>"
                    pattern="\d{9}" maxlength="9" inputmode="numeric">
         </div>
         <button type="submit" name="editar" class="btn btn-primary w-100">Guardar Alterações</button>
     </form>
 </div>
 <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
 </body>
 </html>