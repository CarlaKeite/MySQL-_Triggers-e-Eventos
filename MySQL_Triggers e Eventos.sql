-- Para estas práticas, utilizaremos um cenário de Controle de Estoque e Auditoria.
CREATE DATABASE modulo10_automacao;
USE modulo10_automacao;

CREATE TABLE produtos (
    id_produto INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100),
    estoque INT DEFAULT 0,
    preco DECIMAL(10,2)
);

CREATE TABLE log_estoque (
    id_log INT PRIMARY KEY AUTO_INCREMENT,
    id_produto INT,
    mensagem TEXT,
    data_evento DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE auditoria_precos (
    id_auditoria INT PRIMARY KEY AUTO_INCREMENT,
    id_produto INT,
    preco_antigo DECIMAL(10,2),
    preco_novo DECIMAL(10,2),
    usuario VARCHAR(50),
    data_alteracao DATETIME DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO produtos (nome, estoque, preco) VALUES ('Teclado', 50, 150.00), ('Mouse', 100, 80.00);

-- 1. Trigger de Auditoria (AFTER UPDATE) Registra quem alterou o preço de um produto e qual era o valor anterior.

DELIMITER //
CREATE TRIGGER tr_auditoria_preco
AFTER UPDATE ON produtos
FOR EACH ROW
BEGIN
    IF OLD.preco <> NEW.preco THEN
        INSERT INTO auditoria_precos (id_produto, preco_antigo, preco_novo, usuario)
        VALUES (OLD.id_produto, OLD.preco, NEW.preco, USER());
    END IF;
END //
DELIMITER ;

-- 2. Trigger de Validação (BEFORE INSERT) Impede a inserção de produtos com estoque negativo.

DELIMITER //
CREATE TRIGGER tr_validar_estoque
BEFORE INSERT ON produtos
FOR EACH ROW
BEGIN
    IF NEW.estoque < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro: O estoque inicial não pode ser negativo!';
    END IF;
END //
DELIMITER ;

-- 3. Trigger de Log de Alteração (AFTER INSERT) Registra no log sempre que um novo produto é cadastrado.

CREATE TRIGGER tr_log_novo_produto
AFTER INSERT ON produtos
FOR EACH ROW
INSERT INTO log_estoque (id_produto, mensagem)
VALUES (NEW.id_produto, CONCAT('Produto ', NEW.nome, ' adicionado ao sistema.'));

-- 4. Trigger de Deleção (BEFORE DELETE) Impede a exclusão de produtos que ainda possuem estoque.
DELIMITER //
CREATE TRIGGER tr_impedir_delecao
BEFORE DELETE ON produtos
FOR EACH ROW
BEGIN
    IF OLD.estoque > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro: Não é possível excluir produtos com estoque disponível!';
    END IF;
END //
DELIMITER ;

-- 5. Habilitar o Agendador de Eventos- Comando obrigatório para que os eventos funcionem no MySQL.

SET GLOBAL event_scheduler = ON;

-- 6. Criar um Evento Único (One-time) Cria uma mensagem de log que será executada daqui a 1 minuto.

CREATE EVENT ev_limpeza_agendada
ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 1 MINUTE
DO
  INSERT INTO log_estoque (id_produto, mensagem) VALUES (NULL, 'Execução de manutenção única realizada.');
  
  -- 7. Criar um Evento Recorrente (Recurring) Limpa a tabela de logs todos os dias à meia-noite (mantendo apenas os últimos 30 dias).

CREATE EVENT ev_limpeza_diaria_logs
ON SCHEDULE EVERY 1 DAY
STARTS (TIMESTAMP(CURRENT_DATE) + INTERVAL 1 DAY)
DO
  DELETE FROM log_estoque WHERE data_evento < NOW() - INTERVAL 30 DAY;
  
  -- 8. Alterar e Desativar Eventos
  -- Desativar temporariamente
ALTER EVENT ev_limpeza_diaria_logs DISABLE;

-- Reativar
ALTER EVENT ev_limpeza_diaria_logs ENABLE;

-- 9. Visualização de Metadados de Triggers e Eventos

SHOW TRIGGERS;
SHOW EVENTS;

-- 10. Excluir Triggers e Eventos
DROP TRIGGER IF EXISTS tr_auditoria_preco;
DROP EVENT IF EXISTS ev_limpeza_diaria_logs;


