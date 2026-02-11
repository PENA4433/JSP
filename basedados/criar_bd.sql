SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";

--
-- Banco de dados: `felixbus`
--

CREATE DATABASE `felixbus` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `felixbus`;

-- --------------------------------------------------------

--
-- Estrutura da tabela `alertas`
--

CREATE TABLE `alertas` (
  `id` int(11) NOT NULL,
  `mensagem` varchar(255) NOT NULL,
  `data_criado` datetime DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `alertas`
--

INSERT INTO `alertas` (`id`, `mensagem`, `data_criado`) VALUES
(16, 'Promoção ativa: Viagem de Lisboa para Coimbra às 07:30:00 agora a 15,02 €!', '2025-06-16 21:06:29'),
(17, 'Alerta 1', '2025-06-16 21:06:41');

-- --------------------------------------------------------

--
-- Estrutura da tabela `autocarro`
--

CREATE TABLE `autocarro` (
  `id_bus` int(11) NOT NULL,
  `capacidade` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `autocarro`
--

INSERT INTO `autocarro` (`id_bus`, `capacidade`) VALUES
(2, 50),
(3, 50),
(4, 55),
(5, 60),
(6, 40),
(7, 45),
(8, 50),
(9, 55),
(10, 60),
(11, 40),
(12, 45),
(13, 50),
(14, 55),
(15, 60),
(16, 40),
(17, 45),
(18, 50),
(19, 55),
(20, 60),
(21, 40),
(22, 45),
(23, 50),
(24, 55),
(25, 60),
(26, 40),
(27, 45),
(28, 50),
(29, 55),
(30, 60),
(31, 40),
(32, 45),
(33, 50),
(34, 55),
(35, 60),
(36, 40),
(37, 45),
(38, 50),
(39, 55),
(40, 60),
(41, 40),
(42, 45),
(43, 50),
(44, 55),
(45, 60),
(46, 40),
(47, 45),
(48, 50),
(49, 55),
(50, 60),
(51, 40),
(52, 45),
(53, 50),
(54, 55),
(55, 60),
(56, 40),
(57, 45),
(58, 50),
(59, 55),
(60, 60),
(61, 40),
(62, 45),
(63, 50),
(64, 55),
(65, 60),
(66, 40),
(67, 45),
(68, 50),
(69, 55),
(70, 60),
(71, 40),
(72, 45),
(73, 50),
(74, 55),
(75, 60),
(76, 40),
(77, 45),
(78, 50),
(79, 55),
(80, 60),
(81, 40),
(82, 45),
(83, 50),
(84, 55),
(85, 60),
(86, 40),
(87, 45),
(88, 50),
(89, 55),
(90, 60),
(91, 40),
(92, 45),
(93, 50),
(94, 55),
(95, 60),
(96, 40),
(97, 45),
(98, 50),
(99, 55),
(100, 60),
(101, 25),
(104, 45);

-- --------------------------------------------------------

--
-- Estrutura da tabela `bilhete`
--

CREATE TABLE `bilhete` (
  `id_bilhete` int(11) NOT NULL,
  `rota` int(11) NOT NULL,
  `data_bilhete` date NOT NULL,
  `hora_viagem` time NOT NULL,
  `cliente` int(11) NOT NULL,
  `preco` decimal(10,2) NOT NULL DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura da tabela `carteira`
--

CREATE TABLE `carteira` (
  `id_carteira` int(11) NOT NULL,
  `saldo` decimal(10,2) NOT NULL DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `carteira`
--

INSERT INTO `carteira` (`id_carteira`, `saldo`) VALUES
(1, 50.00),
(3, 1059.00);

-- --------------------------------------------------------

--
-- Estrutura da tabela `contacto`
--

CREATE TABLE `contacto` (
  `id_contacto` int(11) NOT NULL,
  `nome` varchar(100) NOT NULL,
  `email_contacto` varchar(100) NOT NULL,
  `mensagem` text NOT NULL,
  `data_envio` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `contacto`
--

INSERT INTO `contacto` (`id_contacto`, `nome`, `email_contacto`, `mensagem`, `data_envio`) VALUES
(4, 'sd', 'sd@aa', 'sdd', '2025-06-16 22:40:03');

-- --------------------------------------------------------

--
-- Estrutura da tabela `movimento`
--

CREATE TABLE `movimento` (
  `id_movimento` int(11) NOT NULL,
  `carteira_origem` int(11) DEFAULT NULL,
  `carteira_destino` int(11) DEFAULT NULL,
  `valor` decimal(10,2) NOT NULL,
  `tipo_movimento` enum('Depósito','Levantamento','Compra de Bilhete','Reembolso') NOT NULL,
  `data_movimento` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `movimento`
--

INSERT INTO `movimento` (`id_movimento`, `carteira_origem`, `carteira_destino`, `valor`, `tipo_movimento`, `data_movimento`) VALUES
(45, 1, 3, 22.00, 'Compra de Bilhete', '2025-06-16 22:34:33'),
(46, 3, 1, 22.00, 'Reembolso', '2025-06-16 22:35:51'),
(47, NULL, 1, 20.00, 'Depósito', '2025-06-16 22:36:28'),
(48, 1, NULL, 20.00, 'Levantamento', '2025-06-16 22:36:32'),
(49, NULL, 1, 20.00, 'Depósito', '2025-06-16 22:40:30'),
(50, 1, NULL, 20.00, 'Levantamento', '2025-06-16 22:40:34'),
(51, 3, 1, 21.50, 'Reembolso', '2025-06-16 22:42:22'),
(52, 1, 3, 19.00, 'Compra de Bilhete', '2025-06-16 22:43:44');

-- --------------------------------------------------------

--
-- Estrutura da tabela `rota`
--

CREATE TABLE `rota` (
  `id_rota` int(11) NOT NULL,
  `local_origem` varchar(100) NOT NULL,
  `local_destino` varchar(100) NOT NULL,
  `id_autocarro` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `rota`
--

INSERT INTO `rota` (`id_rota`, `local_origem`, `local_destino`, `id_autocarro`) VALUES
(3, 'Lisboa', 'Coimbra', 2),
(4, 'Coimbra', 'Lisboa', 4),
(5, 'Lisboa', 'Faro', 5),
(6, 'Faro', 'Lisboa', 6),
(7, 'Porto', 'Braga', 7),
(8, 'Braga', 'Porto', 8),
(9, 'Lisboa', 'Évora', 9),
(10, 'Évora', 'Lisboa', 10),
(11, 'Lisboa', 'Leiria', 11),
(12, 'Leiria', 'Lisboa', 12),
(13, 'Porto', 'Aveiro', 13),
(14, 'Aveiro', 'Porto', 14),
(15, 'Lisboa', 'Setúbal', 15),
(16, 'Setúbal', 'Lisboa', 16),
(17, 'Lisboa', 'Viseu', 17),
(18, 'Viseu', 'Lisboa', 18),
(19, 'Porto', 'Guimarães', 19),
(20, 'Guimarães', 'Porto', 20),
(21, 'Lisboa', 'Cascais', 21),
(22, 'Cascais', 'Lisboa', 22),
(23, 'Lisboa', 'Sintra', 23),
(24, 'Sintra', 'Lisboa', 24),
(25, 'Porto', 'Viana do Castelo', 25),
(26, 'Viana do Castelo', 'Porto', 26),
(27, 'Lisboa', 'Tomar', 27),
(28, 'Tomar', 'Lisboa', 28),
(29, 'Lisboa', 'Beja', 29),
(30, 'Beja', 'Lisboa', 30),
(31, 'Porto', 'Chaves', 31),
(32, 'Chaves', 'Porto', 32),
(33, 'Lisboa', 'Guarda', 33),
(34, 'Guarda', 'Lisboa', 34),
(35, 'Lisboa', 'Albufeira', 35),
(36, 'Albufeira', 'Lisboa', 36),
(37, 'Porto', 'Póvoa de Varzim', 37),
(38, 'Póvoa de Varzim', 'Porto', 38),
(39, 'Lisboa', 'Torres Vedras', 39),
(40, 'Torres Vedras', 'Lisboa', 40),
(41, 'Lisboa', 'Peniche', 41),
(42, 'Peniche', 'Lisboa', 42),
(43, 'Porto', 'Espinho', 43),
(44, 'Espinho', 'Porto', 44),
(45, 'Lisboa', 'Oeiras', 45),
(46, 'Oeiras', 'Lisboa', 46),
(47, 'Lisboa', 'Palmela', 47),
(48, 'Palmela', 'Lisboa', 48),
(49, 'Porto', 'Peso da Régua', 49),
(50, 'Peso da Régua', 'Porto', 50),
(51, 'Lisboa', 'Santarém', 51),
(52, 'Santarém', 'Lisboa', 52),
(53, 'Lisboa', 'Portalegre', 53),
(54, 'Portalegre', 'Lisboa', 54),
(55, 'Porto', 'Lamego', 55),
(56, 'Lamego', 'Porto', 56),
(57, 'Lisboa', 'Montijo', 57),
(58, 'Montijo', 'Lisboa', 58),
(59, 'Lisboa', 'Almada', 59),
(60, 'Almada', 'Lisboa', 60),
(61, 'Porto', 'Amarante', 61),
(62, 'Amarante', 'Porto', 62),
(63, 'Lisboa', 'Caldas da Rainha', 63),
(64, 'Caldas da Rainha', 'Lisboa', 64),
(65, 'Lisboa', 'Mafra', 65),
(66, 'Mafra', 'Lisboa', 66),
(67, 'Porto', 'Valença', 67),
(68, 'Valença', 'Porto', 68),
(69, 'Lisboa', 'Abrantes', 69),
(70, 'Abrantes', 'Lisboa', 70),
(71, 'Lisboa', 'Castelo Branco', 71),
(72, 'Castelo Branco', 'Lisboa', 72),
(73, 'Porto', 'Vila Real', 73),
(74, 'Vila Real', 'Porto', 74),
(75, 'Lisboa', 'Sesimbra', 75),
(76, 'Sesimbra', 'Lisboa', 76),
(77, 'Lisboa', 'Lagos', 77),
(78, 'Lagos', 'Lisboa', 78),
(79, 'Porto', 'Fafe', 79),
(80, 'Fafe', 'Porto', 80),
(81, 'Lisboa', 'Alcobaça', 81),
(82, 'Alcobaça', 'Lisboa', 82),
(83, 'Lisboa', 'Vila Franca de Xira', 83),
(84, 'Vila Franca de Xira', 'Lisboa', 84),
(85, 'Porto', 'Felgueiras', 85),
(86, 'Felgueiras', 'Porto', 86),
(87, 'Lisboa', 'Moita', 87),
(88, 'Moita', 'Lisboa', 88),
(89, 'Lisboa', 'Barreiro', 89),
(90, 'Barreiro', 'Lisboa', 90),
(91, 'Porto', 'Marco de Canaveses', 91),
(92, 'Marco de Canaveses', 'Porto', 92),
(93, 'Lisboa', 'Ourém', 93),
(94, 'Ourém', 'Lisboa', 94),
(95, 'Lisboa', 'Figueira da Foz', 95),
(96, 'Figueira da Foz', 'Lisboa', 96),
(97, 'Porto', 'Vila Nova de Gaia', 97),
(98, 'Vila Nova de Gaia', 'Porto', 98),
(99, 'Lisboa', 'Odivelas', 99),
(100, 'Odivelas', 'Lisboa', 100),
(102, 'Bragança', 'Porto', 2),
(103, 'Porto', 'Castelo Branco', 3),
(104, 'Castelo Branco', 'Faro', 4),
(105, 'Faro', 'Viana do Castelo', 5),
(106, 'Viana do Castelo', 'Lisboa', 6),
(107, 'Lisboa', 'Covilhã', 7),
(108, 'Covilhã', 'Porto', 8),
(109, 'Porto', 'Elvas', 9),
(110, 'Elvas', 'Lisboa', 10),
(111, 'Lisboa', 'Mirandela', 11),
(112, 'Mirandela', 'Porto', 12),
(113, 'Porto', 'Monção', 13),
(114, 'Monção', 'Lisboa', 14),
(115, 'Lisboa', 'Trofa', 15),
(116, 'Trofa', 'Porto', 16),
(117, 'Porto', 'Alijó', 17),
(118, 'Alijó', 'Lisboa', 18),
(119, 'Lisboa', 'Paredes', 19),
(120, 'Paredes', 'Porto', 20),
(121, 'Porto', 'Seia', 21),
(122, 'Seia', 'Lisboa', 22),
(123, 'Lisboa', 'Fátima', 23),
(124, 'Fátima', 'Porto', 24),
(125, 'Porto', 'Alcácer do Sal', 25),
(126, 'Alcácer do Sal', 'Lisboa', 26),
(127, 'Lisboa', 'Vila do Conde', 27),
(128, 'Vila do Conde', 'Porto', 28),
(129, 'Porto', 'Sabugal', 29),
(130, 'Sabugal', 'Lisboa', 30),
(131, 'Lisboa', 'Manteigas', 31),
(132, 'Manteigas', 'Porto', 32),
(133, 'Porto', 'Vila Nova de Cerveira', 33),
(134, 'Vila Nova de Cerveira', 'Lisboa', 34),
(135, 'Lisboa', 'Esposende', 35),
(136, 'Esposende', 'Porto', 36),
(137, 'Porto', 'Santa Maria da Feira', 37),
(138, 'Santa Maria da Feira', 'Lisboa', 38),
(139, 'Lisboa', 'Pombal', 39),
(140, 'Pombal', 'Porto', 40),
(141, 'Porto', 'Almeirim', 41),
(142, 'Almeirim', 'Lisboa', 42),
(143, 'Lisboa', 'Entroncamento', 43),
(144, 'Entroncamento', 'Porto', 44),
(145, 'Porto', 'Vila Pouca de Aguiar', 45),
(146, 'Vila Pouca de Aguiar', 'Lisboa', 46),
(147, 'Lisboa', 'Sines', 47),
(148, 'Sines', 'Porto', 48),
(149, 'Porto', 'Estremoz', 49),
(150, 'Estremoz', 'Lisboa', 50),
(151, 'Lisboa', 'Marinha Grande', 51),
(152, 'Marinha Grande', 'Porto', 52),
(153, 'Porto', 'Vila Nova de Foz Côa', 53),
(154, 'Vila Nova de Foz Côa', 'Lisboa', 54),
(155, 'Lisboa', 'Ansião', 55),
(156, 'Ansião', 'Porto', 56),
(157, 'Porto', 'Alpiarça', 57),
(158, 'Alpiarça', 'Lisboa', 58),
(159, 'Lisboa', 'Ferreira do Alentejo', 59),
(160, 'Ferreira do Alentejo', 'Porto', 60),
(161, 'Porto', 'Vendas Novas', 61),
(162, 'Vendas Novas', 'Lisboa', 62),
(163, 'Lisboa', 'Montemor-o-Novo', 63),
(164, 'Montemor-o-Novo', 'Porto', 64),
(165, 'Porto', 'Arraiolos', 65),
(166, 'Arraiolos', 'Lisboa', 66),
(167, 'Lisboa', 'Aljezur', 67),
(168, 'Aljezur', 'Porto', 68),
(169, 'Porto', 'São João da Madeira', 69),
(170, 'São João da Madeira', 'Lisboa', 70),
(171, 'Lisboa', 'Vila Real de Santo António', 71),
(172, 'Vila Real de Santo António', 'Porto', 72),
(173, 'Porto', 'Alcochete', 73),
(174, 'Alcochete', 'Lisboa', 74),
(175, 'Lisboa', 'Carregal do Sal', 75),
(176, 'Carregal do Sal', 'Porto', 76),
(177, 'Porto', 'Moura', 77),
(178, 'Moura', 'Lisboa', 78),
(179, 'Lisboa', 'Almodôvar', 79),
(180, 'Almodôvar', 'Porto', 80),
(181, 'Porto', 'Barrancos', 81),
(182, 'Barrancos', 'Lisboa', 82),
(183, 'Lisboa', 'Grândola', 83),
(184, 'Grândola', 'Porto', 84),
(185, 'Porto', 'Alcobaça', 85),
(186, 'Alcobaça', 'Lisboa', 86),
(187, 'Lisboa', 'Vila Nova de Milfontes', 87),
(188, 'Vila Nova de Milfontes', 'Porto', 88),
(189, 'Porto', 'Penamacor', 89),
(190, 'Penamacor', 'Lisboa', 90),
(192, 'Merdaleja de Cima', 'Curral de Moinas', 92),
(195, 'Porco', 'Porca', 15);

-- --------------------------------------------------------

--
-- Estrutura da tabela `utilizador`
--

CREATE TABLE `utilizador` (
  `id_utilizador` int(11) NOT NULL,
  `nome_utilizador` varchar(50) NOT NULL,
  `password` varchar(255) NOT NULL,
  `nome_completo` varchar(100) DEFAULT NULL,
  `data_nascimento` date DEFAULT NULL,
  `email` varchar(100) DEFAULT NULL,
  `telemovel` varchar(9) DEFAULT NULL,
  `tipo_utilizador` tinyint(4) NOT NULL COMMENT '1: Cliente, 2: Funcionário, 3: Administrador'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `utilizador`
--

INSERT INTO `utilizador` (`id_utilizador`, `nome_utilizador`, `password`, `nome_completo`, `data_nascimento`, `email`, `telemovel`, `tipo_utilizador`) VALUES
(1, 'cliente', '4983a0ab83ed86e0e7213c8783940193', 'cliente', '2025-05-10', 'cliente@gmail.com', '966666666', 1),
(2, 'funcionario', 'cc7a84634199040d54376793842fe035', 'FuncionÃ¡rio', '2002-05-24', 'funcionario@gmail.com', '961010101', 2),
(3, 'admin', '21232f297a57a5a743894a0e4a801fc3', 'Admin', '2005-12-13', 'admin@gmail.com', '963353681', 3);

--
-- Acionadores `utilizador`
--
DELIMITER $$
CREATE TRIGGER `encriptar_password_insert` BEFORE INSERT ON `utilizador` FOR EACH ROW BEGIN
    SET NEW.password = MD5(NEW.password);
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `encriptar_password_update` BEFORE UPDATE ON `utilizador` FOR EACH ROW BEGIN
    IF NEW.password != OLD.password THEN
        SET NEW.password = MD5(NEW.password);
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura da tabela `validacoes`
--

CREATE TABLE `validacoes` (
  `id_validacao` int(11) NOT NULL,
  `nome_utilizador` varchar(50) NOT NULL,
  `password` varchar(255) NOT NULL,
  `nome_completo` varchar(100) NOT NULL,
  `data_nascimento` date NOT NULL,
  `email` varchar(100) NOT NULL,
  `telemovel` varchar(9) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura da tabela `viagens`
--

CREATE TABLE `viagens` (
  `id_viagem` int(11) NOT NULL,
  `id_rota` int(11) NOT NULL,
  `horario` time NOT NULL,
  `preco` decimal(10,2) NOT NULL,
  `preco_original` float DEFAULT NULL,
  `promocao_ativa` tinyint(1) DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Extraindo dados da tabela `viagens`
--

INSERT INTO `viagens` (`id_viagem`, `id_rota`, `horario`, `preco`, `preco_original`, `promocao_ativa`) VALUES
(7, 3, '07:30:00', 15.02, 19.5, 1),
(8, 3, '13:30:00', 21.50, NULL, 0),
(9, 3, '19:30:00', 24.50, NULL, 0),
(10, 4, '06:00:00', 17.00, NULL, 0),
(11, 4, '14:00:00', 19.00, NULL, 0),
(12, 4, '20:00:00', 22.00, NULL, 0),
(13, 5, '10:00:00', 16.00, NULL, 0),
(14, 5, '16:00:00', 18.00, NULL, 0),
(15, 5, '22:00:00', 21.00, NULL, 0),
(16, 6, '08:15:00', 20.00, NULL, 0),
(17, 6, '12:15:00', 22.00, NULL, 0),
(18, 6, '18:15:00', 25.00, NULL, 0),
(19, 7, '09:45:00', 18.00, NULL, 0),
(20, 7, '15:45:00', 20.00, NULL, 0),
(21, 7, '21:45:00', 23.00, NULL, 0),
(22, 8, '07:00:00', 19.50, NULL, 0),
(23, 8, '13:00:00', 21.50, NULL, 0),
(24, 8, '19:00:00', 24.50, NULL, 0),
(25, 9, '06:30:00', 17.00, NULL, 0),
(26, 9, '14:30:00', 19.00, NULL, 0),
(27, 9, '20:30:00', 22.00, NULL, 0),
(28, 10, '10:30:00', 16.00, NULL, 0),
(29, 10, '16:30:00', 18.00, NULL, 0),
(30, 10, '22:30:00', 21.00, NULL, 0),
(31, 11, '08:45:00', 20.00, NULL, 0),
(32, 11, '12:45:00', 22.00, NULL, 0),
(33, 11, '18:45:00', 25.00, NULL, 0),
(34, 12, '09:15:00', 18.00, NULL, 0),
(35, 12, '15:15:00', 20.00, NULL, 0),
(36, 12, '21:15:00', 23.00, NULL, 0),
(37, 13, '07:15:00', 19.50, NULL, 0),
(38, 13, '13:15:00', 21.50, NULL, 0),
(39, 13, '19:15:00', 24.50, NULL, 0),
(41, 14, '14:45:00', 19.00, NULL, 0),
(42, 14, '20:45:00', 22.00, NULL, 0),
(43, 15, '10:45:00', 16.00, NULL, 0),
(44, 15, '16:45:00', 18.00, NULL, 0),
(45, 15, '22:45:00', 21.00, NULL, 0),
(46, 16, '08:30:00', 20.00, NULL, 0),
(47, 16, '12:30:00', 22.00, NULL, 0),
(48, 16, '18:30:00', 25.00, NULL, 0),
(49, 17, '09:30:00', 18.00, NULL, 0),
(50, 17, '15:30:00', 20.00, NULL, 0),
(51, 17, '21:30:00', 23.00, NULL, 0),
(52, 18, '07:45:00', 19.50, NULL, 0),
(53, 18, '13:45:00', 21.50, NULL, 0),
(54, 18, '19:45:00', 24.50, NULL, 0),
(55, 19, '06:15:00', 17.00, NULL, 0),
(56, 19, '14:15:00', 19.00, NULL, 0),
(57, 19, '20:15:00', 22.00, NULL, 0),
(58, 20, '10:15:00', 16.00, NULL, 0),
(59, 20, '16:15:00', 18.00, NULL, 0),
(60, 20, '22:15:00', 21.00, NULL, 0),
(67, 3, '08:00:00', 19.50, NULL, 0),
(68, 3, '14:00:00', 21.50, NULL, 0),
(69, 3, '20:00:00', 24.50, NULL, 0),
(70, 4, '07:00:00', 17.00, NULL, 0),
(71, 4, '15:00:00', 19.00, NULL, 0),
(72, 4, '21:00:00', 22.00, NULL, 0),
(73, 5, '11:00:00', 16.00, NULL, 0),
(74, 5, '17:00:00', 18.00, NULL, 0),
(75, 5, '23:00:00', 21.00, NULL, 0),
(76, 6, '09:15:00', 20.00, NULL, 0),
(77, 6, '13:15:00', 22.00, NULL, 0),
(78, 6, '19:15:00', 25.00, NULL, 0),
(79, 7, '10:45:00', 18.00, NULL, 0),
(80, 7, '16:45:00', 20.00, NULL, 0),
(81, 7, '22:45:00', 23.00, NULL, 0),
(82, 8, '08:30:00', 19.50, NULL, 0),
(83, 8, '14:30:00', 21.50, NULL, 0),
(84, 8, '20:30:00', 24.50, NULL, 0),
(85, 9, '07:15:00', 17.00, NULL, 0),
(86, 9, '15:15:00', 19.00, NULL, 0),
(87, 9, '21:15:00', 22.00, NULL, 0),
(88, 10, '11:15:00', 16.00, NULL, 0),
(89, 10, '17:15:00', 18.00, NULL, 0),
(90, 10, '23:15:00', 21.00, NULL, 0),
(91, 11, '09:45:00', 20.00, NULL, 0),
(92, 11, '13:45:00', 22.00, NULL, 0),
(93, 11, '19:45:00', 25.00, NULL, 0),
(94, 12, '10:15:00', 18.00, NULL, 0),
(95, 12, '16:15:00', 20.00, NULL, 0),
(96, 12, '22:15:00', 23.00, NULL, 0),
(97, 13, '08:45:00', 19.50, NULL, 0),
(98, 13, '14:45:00', 21.50, NULL, 0),
(99, 13, '20:45:00', 24.50, NULL, 0),
(100, 14, '07:30:00', 17.00, NULL, 0),
(102, 14, '21:30:00', 22.00, NULL, 0),
(103, 15, '11:30:00', 16.00, NULL, 0),
(104, 15, '17:30:00', 18.00, NULL, 0),
(105, 15, '23:30:00', 21.00, NULL, 0),
(106, 16, '09:00:00', 20.00, NULL, 0),
(107, 16, '13:00:00', 22.00, NULL, 0),
(108, 16, '19:00:00', 25.00, NULL, 0),
(109, 17, '10:00:00', 18.00, NULL, 0),
(110, 17, '16:00:00', 20.00, NULL, 0),
(111, 17, '22:00:00', 23.00, NULL, 0),
(112, 18, '08:00:00', 19.50, NULL, 0),
(113, 18, '14:00:00', 21.50, NULL, 0),
(114, 18, '20:00:00', 24.50, NULL, 0),
(115, 19, '07:00:00', 17.00, NULL, 0),
(116, 19, '15:00:00', 19.00, NULL, 0),
(117, 19, '21:00:00', 22.00, NULL, 0),
(118, 20, '11:00:00', 16.00, NULL, 0),
(119, 20, '17:00:00', 18.00, NULL, 0),
(120, 20, '23:00:00', 21.00, NULL, 0),
(121, 13, '13:13:00', 25.00, NULL, 0),
(122, 3, '00:30:00', 10.00, NULL, 0),
(123, 14, '21:05:00', 20.00, NULL, 0),
(124, 14, '13:12:00', 21.50, NULL, 0),
(125, 168, '12:12:00', 12.00, NULL, 0),
(126, 70, '12:21:00', 12.00, NULL, 0);

--
-- Índices para tabelas despejadas
--

--
-- Índices para tabela `alertas`
--
ALTER TABLE `alertas`
  ADD PRIMARY KEY (`id`);

--
-- Índices para tabela `autocarro`
--
ALTER TABLE `autocarro`
  ADD PRIMARY KEY (`id_bus`);

--
-- Índices para tabela `bilhete`
--
ALTER TABLE `bilhete`
  ADD PRIMARY KEY (`id_bilhete`),
  ADD KEY `rota` (`rota`),
  ADD KEY `cliente` (`cliente`);

--
-- Índices para tabela `carteira`
--
ALTER TABLE `carteira`
  ADD PRIMARY KEY (`id_carteira`);

--
-- Índices para tabela `contacto`
--
ALTER TABLE `contacto`
  ADD PRIMARY KEY (`id_contacto`);

--
-- Índices para tabela `movimento`
--
ALTER TABLE `movimento`
  ADD PRIMARY KEY (`id_movimento`),
  ADD KEY `carteira_origem` (`carteira_origem`),
  ADD KEY `carteira_destino` (`carteira_destino`);

--
-- Índices para tabela `rota`
--
ALTER TABLE `rota`
  ADD PRIMARY KEY (`id_rota`),
  ADD KEY `id_autocarro` (`id_autocarro`);

--
-- Índices para tabela `utilizador`
--
ALTER TABLE `utilizador`
  ADD PRIMARY KEY (`id_utilizador`),
  ADD UNIQUE KEY `nome_utilizador` (`nome_utilizador`),
  ADD UNIQUE KEY `email` (`email`),
  ADD UNIQUE KEY `telemovel` (`telemovel`);

--
-- Índices para tabela `validacoes`
--
ALTER TABLE `validacoes`
  ADD PRIMARY KEY (`id_validacao`),
  ADD UNIQUE KEY `nome_utilizador` (`nome_utilizador`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Índices para tabela `viagens`
--
ALTER TABLE `viagens`
  ADD PRIMARY KEY (`id_viagem`),
  ADD KEY `id_rota` (`id_rota`);

--
-- AUTO_INCREMENT de tabelas despejadas
--

--
-- AUTO_INCREMENT de tabela `alertas`
--
ALTER TABLE `alertas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=18;

--
-- AUTO_INCREMENT de tabela `autocarro`
--
ALTER TABLE `autocarro`
  MODIFY `id_bus` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=106;

--
-- AUTO_INCREMENT de tabela `bilhete`
--
ALTER TABLE `bilhete`
  MODIFY `id_bilhete` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;

--
-- AUTO_INCREMENT de tabela `contacto`
--
ALTER TABLE `contacto`
  MODIFY `id_contacto` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT de tabela `movimento`
--
ALTER TABLE `movimento`
  MODIFY `id_movimento` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=53;

--
-- AUTO_INCREMENT de tabela `rota`
--
ALTER TABLE `rota`
  MODIFY `id_rota` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=197;

--
-- AUTO_INCREMENT de tabela `utilizador`
--
ALTER TABLE `utilizador`
  MODIFY `id_utilizador` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT de tabela `validacoes`
--
ALTER TABLE `validacoes`
  MODIFY `id_validacao` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT de tabela `viagens`
--
ALTER TABLE `viagens`
  MODIFY `id_viagem` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=127;

--
-- Restrições para despejos de tabelas
--

--
-- Limitadores para a tabela `bilhete`
--
ALTER TABLE `bilhete`
  ADD CONSTRAINT `bilhete_ibfk_1` FOREIGN KEY (`rota`) REFERENCES `rota` (`id_rota`) ON DELETE CASCADE,
  ADD CONSTRAINT `bilhete_ibfk_2` FOREIGN KEY (`cliente`) REFERENCES `utilizador` (`id_utilizador`) ON DELETE CASCADE;

--
-- Limitadores para a tabela `carteira`
--
ALTER TABLE `carteira`
  ADD CONSTRAINT `carteira_ibfk_1` FOREIGN KEY (`id_carteira`) REFERENCES `utilizador` (`id_utilizador`) ON DELETE CASCADE;

--
-- Limitadores para a tabela `movimento`
--
ALTER TABLE `movimento`
  ADD CONSTRAINT `movimento_ibfk_1` FOREIGN KEY (`carteira_origem`) REFERENCES `carteira` (`id_carteira`) ON DELETE SET NULL,
  ADD CONSTRAINT `movimento_ibfk_2` FOREIGN KEY (`carteira_destino`) REFERENCES `carteira` (`id_carteira`) ON DELETE SET NULL;

--
-- Limitadores para a tabela `rota`
--
ALTER TABLE `rota`
  ADD CONSTRAINT `rota_ibfk_1` FOREIGN KEY (`id_autocarro`) REFERENCES `autocarro` (`id_bus`) ON DELETE CASCADE;

--
-- Limitadores para a tabela `viagens`
--
ALTER TABLE `viagens`
  ADD CONSTRAINT `viagens_ibfk_1` FOREIGN KEY (`id_rota`) REFERENCES `rota` (`id_rota`) ON DELETE CASCADE;
COMMIT;