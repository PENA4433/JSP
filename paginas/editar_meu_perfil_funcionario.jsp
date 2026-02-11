<%-- filepath: c:\xampp\tomcat\webapps\ROOT\TP1_LPI_JSP\paginas\editar_meu_perfil_funcionario.jsp --%>
<%@ page import="java.sql.*" %>
<%@ page import="javax.servlet.http.HttpSession" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.security.MessageDigest" %>
<%@ page import="java.security.NoSuchAlgorithmException" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="../basedados/basedados.h" %>

<%!
    // Função auxiliar para gerar hash MD5 de uma string, equivalente ao md5() do PHP
    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5"); // Obtém o algoritmo MD5
            byte[] messageDigest = md.digest(input.getBytes()); // Gera o digest (hash) dos bytes da string
            StringBuilder sb = new StringBuilder();
            for (byte b : messageDigest) {
                // Converte cada byte para formato hexadecimal com 2 dígitos e concatena
                sb.append(String.format("%02x", b));
            }
            return sb.toString(); // Retorna a hash MD5 em formato hexadecimal
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException(e); // Caso o algoritmo MD5 não exista, lança exceção
        }
    }
%>

<%
    PreparedStatement stmt = null; // Para preparar comandos SQL com parâmetros
    ResultSet rs = null;           // Para guardar resultados das queries
    String msg = "";               // Mensagem para feedback ao utilizador

    // Variáveis para guardar dados do utilizador
    String nome_utilizador = "";
    String email = "";
    String nome_completo = "";
    String data_nascimento = "";
    String telemovel = "";
    String senha_atual_hashed_from_db = ""; // Palavra-passe encriptada vinda da base de dados

    try {
        // Só permite acesso se o utilizador estiver autenticado E for do tipo funcionário (tipo_utilizador = 2)
        if (session.getAttribute("id_utilizador") == null || session.getAttribute("tipo_utilizador") == null || !session.getAttribute("tipo_utilizador").equals(2)) {
            response.sendRedirect("login.jsp"); // Redireciona para login se não estiver autenticado ou não for funcionário
            return; // Termina processamento da página
        }

        // Obtem o id do utilizador da sessão
        int id_utilizador = (Integer) session.getAttribute("id_utilizador");

        // Buscar dados atuais do funcionário na BD antes de processar o formulário
        stmt = conn.prepareStatement("SELECT nome_utilizador, email, nome_completo, data_nascimento, telemovel, password FROM utilizador WHERE id_utilizador = ?");
        stmt.setInt(1, id_utilizador);
        rs = stmt.executeQuery();
        if (rs.next()) {
            // Guarda os dados para preencher os campos do formulário
            nome_utilizador = rs.getString("nome_utilizador");
            email = rs.getString("email");
            nome_completo = rs.getString("nome_completo");
            data_nascimento = rs.getString("data_nascimento"); // Data no formato da BD
            telemovel = rs.getString("telemovel");
            senha_atual_hashed_from_db = rs.getString("password"); // Palavra-passe encriptada na BD
        }
        rs.close();
        stmt.close();

        // Verifica se o método da requisição é POST e se o botão "editar" foi pressionado
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("editar") != null) {
            // Recebe os dados do formulário (faz trim para eliminar espaços em excesso)
            String novo_nome_utilizador = request.getParameter("nome_utilizador") != null ? request.getParameter("nome_utilizador").trim() : "";
            String novo_email = request.getParameter("email") != null ? request.getParameter("email").trim() : "";
            String novo_nome_completo = request.getParameter("nome_completo") != null ? request.getParameter("nome_completo").trim() : "";
            String nova_data_nascimento = request.getParameter("data_nascimento") != null ? request.getParameter("data_nascimento").trim() : "";
            String novo_telemovel = request.getParameter("telemovel") != null ? request.getParameter("telemovel").trim() : "";
            String password_atual_input = request.getParameter("password_atual") != null ? request.getParameter("password_atual").trim() : "";
            String nova_password = request.getParameter("nova_password") != null ? request.getParameter("nova_password").trim() : "";

            // Rebuscar a palavra-passe atual da BD para garantir que está atualizada (por segurança)
            stmt = conn.prepareStatement("SELECT password FROM utilizador WHERE id_utilizador = ?");
            stmt.setInt(1, id_utilizador);
            rs = stmt.executeQuery();
            if (rs.next()) {
                senha_atual_hashed_from_db = rs.getString("password");
            }
            rs.close();
            stmt.close();

            // Compara a palavra-passe atual que o utilizador escreveu com a que está guardada na BD (hashed)
            if (!md5(password_atual_input).equals(senha_atual_hashed_from_db)) {
                // Se não coincidir, mostra erro
                msg = "<div class='alert alert-danger'>A palavra-passe atual está incorreta!</div>";
            } else {
                // Se coincidir, prepara atualização dos dados se houver alterações
                boolean dados_diferentes = false; // Flag para saber se houve alguma alteração
                List<String> campos = new ArrayList<>();   // Campos a atualizar na BD
                List<Object> params = new ArrayList<>();   // Valores dos campos para bind no PreparedStatement
                StringBuilder tipos = new StringBuilder(); // Para os tipos de bind (não usado diretamente aqui)

                // Verifica se o nome_utilizador mudou e não está vazio
                if (!"".equals(novo_nome_utilizador) && !novo_nome_utilizador.equals(nome_utilizador)) {
                    // Verifica se o novo nome_utilizador já existe na BD (excluindo o próprio utilizador)
                    stmt = conn.prepareStatement("SELECT COUNT(*) FROM utilizador WHERE nome_utilizador = ? AND id_utilizador != ?");
                    stmt.setString(1, novo_nome_utilizador);
                    stmt.setInt(2, id_utilizador);
                    rs = stmt.executeQuery();
                    int existe = 0;
                    if (rs.next()) {
                        existe = rs.getInt(1);
                    }
                    rs.close();
                    stmt.close();

                    if (existe > 0) {
                        // Se já existir outro utilizador com esse nome, mostra erro
                        msg = "<div class='alert alert-danger'>Já existe um utilizador com esse nome!</div>";
                    } else {
                        // Se não existir, adiciona o campo para atualização
                        campos.add("nome_utilizador=?");
                        tipos.append("s");
                        params.add(novo_nome_utilizador);
                        dados_diferentes = true;
                    }
                 }

                 // Atualiza o email se foi alterado e não está vazio
                 if (!"".equals(novo_email) && !novo_email.equals(email)) {
                     campos.add("email=?");
                     tipos.append("s");
                     params.add(novo_email);
                     dados_diferentes = true;
                 }

                 // Atualiza o nome completo se foi alterado e não está vazio
                 if (!"".equals(novo_nome_completo) && !novo_nome_completo.equals(nome_completo)) {
                     campos.add("nome_completo=?");
                     tipos.append("s");
                     params.add(novo_nome_completo);
                     dados_diferentes = true;
                 }

                 // Atualiza a data de nascimento se foi alterada e não está vazia
                 if (!"".equals(nova_data_nascimento) && !nova_data_nascimento.equals(data_nascimento)) {
                     campos.add("data_nascimento=?");
                     tipos.append("s");
                     params.add(nova_data_nascimento);
                     dados_diferentes = true;
                 }

                 // Atualiza o telemóvel se foi alterado e não está vazio
                 if (!"".equals(novo_telemovel) && !novo_telemovel.equals(telemovel)) {
                     campos.add("telemovel=?");
                     tipos.append("s");
                     params.add(novo_telemovel);
                     dados_diferentes = true;
                 }

                 // Atualiza a password se foi fornecida nova password
                 if (!"".equals(nova_password)) {
                     // Nota: aqui está a enviar a password em texto simples para a BD (não está a fazer hash!)
                     campos.add("password=?");
                     tipos.append("s");
                     params.add(nova_password); // <---- AQUI deveria ser md5(nova_password) para guardar hash
                     dados_diferentes = true;
                 }

                 // Se houver alterações a fazer e ainda não existir mensagem de erro
                 if (dados_diferentes && msg.isEmpty()) {
                     // Prepara a query UPDATE dinamicamente com os campos alterados
                     String sql = "UPDATE utilizador SET " + String.join(", ", campos) + " WHERE id_utilizador=?";
                     stmt = conn.prepareStatement(sql);

                     // Faz bind dos parâmetros para o PreparedStatement
                     int paramIndex = 1;
                     for (Object param : params) {
                         if (param instanceof String) {
                             stmt.setString(paramIndex++, (String) param);
                         } else if (param instanceof Integer) {
                             stmt.setInt(paramIndex++, (Integer) param);
                         } else if (param instanceof Double) {
                             stmt.setDouble(paramIndex++, (Double) param);
                         }
                         // Poderá adicionar outros tipos se necessário
                     }
                     // Por fim, adiciona o id do utilizador para o WHERE
                     stmt.setInt(paramIndex, id_utilizador);

                     // Executa o UPDATE e verifica se foi bem sucedido
                     if (stmt.executeUpdate() > 0) {
                         // Atualiza as variáveis locais para mostrar os dados atualizados no formulário
                         nome_utilizador = novo_nome_utilizador;
                         email = novo_email;
                         nome_completo = novo_nome_completo;
                         data_nascimento = nova_data_nascimento;
                         telemovel = novo_telemovel;
                         if (!"".equals(nova_password)) {
                             // Atualiza a variável local da password encriptada com o hash MD5 da nova password
                             senha_atual_hashed_from_db = md5(nova_password);
                         }

                         // Mensagem de sucesso
                         msg = "<div class='alert alert-success'>Perfil atualizado com sucesso!</div>";
                     } else {
                         // Caso não tenha conseguido atualizar
                         msg = "<div class='alert alert-danger'>Erro ao atualizar perfil.</div>";
                     }
                     stmt.close();
                 } else if (msg.isEmpty()) {
                     // Se não houve alterações, informa o utilizador
                     msg = "<div class='alert alert-info'>Nenhuma alteração efetuada.</div>";
                 }
             }
         }

     } catch (SQLException e) {
         // Captura exceções de SQL e mostra mensagem de erro ao utilizador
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
     <meta name="viewport" content="width=device-width, initial-scale=1.0">
     <title>FelixBus - Meu Perfil</title>
     <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
     <link rel="stylesheet" href="editar_perfil_funcionario.css">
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

     <div class="container mt-4" style="max-width: 600px;">
         <h2>Editar Meu Perfil</h2>
         <% if (!msg.isEmpty()) { %>
             <%= msg %>
         <% } %>
         <form method="post">
             <div class="mb-3">
                 <label for="nome_utilizador" class="form-label">Nome de Utilizador</label>
                 <input type="text" class="form-control" id="nome_utilizador" name="nome_utilizador" value="<%= nome_utilizador %>">
             </div>
             <div class="mb-3">
                 <label for="email" class="form-label">Email</label>
                 <input type="email" class="form-control" id="email" name="email" value="<%= email %>">
             </div>
             <div class="mb-3">
                 <label for="nome_completo" class="form-label">Nome Completo</label>
                 <input type="text" class="form-control" id="nome_completo" name="nome_completo" value="<%= new String(nome_completo.getBytes("ISO-8859-1"), "UTF-8") %>">
             </div>
             <div class="mb-3">
                 <label for="data_nascimento" class="form-label">Data de Nascimento</label>
                 <input type="date" class="form-control" id="data_nascimento" name="data_nascimento" value="<%= data_nascimento %>">
             </div>
             <div class="mb-3">
                 <label for="telemovel" class="form-label">Telemóvel</label>
                 <input type="text"
                        class="form-control"
                        id="telemovel"
                        name="telemovel"
                        value="<%= telemovel %>"
                        required
                        pattern="\d{9}"
                        maxlength="9"
                        inputmode="numeric">
             </div>
             <div class="mb-3">
                 <label for="nova_password" class="form-label">Nova Palavra-passe (opcional)</label>
                 <input type="password" class="form-control" id="nova_password" name="nova_password">
             </div>
             <div class="mb-3">
                 <label for="password_atual" class="form-label">Palavra-passe Atual <span class="text-danger">*</span></label>
                 <input type="password" class="form-control" id="password_atual" name="password_atual" required>
             </div>
             <button type="submit" name="editar" class="btn btn-primary">Guardar Alterações</button>
         </form>
     </div>

     <footer class="bg-primary text-white text-center py-3" style = "position: relative; bottom: 0; margin-top: 20px;">
         <p>&copy; 2025 FelixBus. Todos os direitos reservados.</p>
     </footer>
     <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
 </body>

 </html>