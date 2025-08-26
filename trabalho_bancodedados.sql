CREATE DATABASE infos_contas;
USE infos_contas;

CREATE TABLE clientes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(200) NOT NULL,
    rgm VARCHAR(20),
    email VARCHAR(200) UNIQUE NOT NULL,
    telefone VARCHAR(15),
    genero ENUM('masculino', 'feminino') NOT NULL,
    data_nascimento DATE NOT NULL
);

CREATE TABLE contas_correntes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    data_abertura DATE NOT NULL,
    data_ultima_movimentacao DATE,
    cliente_id INT NOT NULL,
    saldo DECIMAL(10, 2) DEFAULT 0.00,
    limite_credito DECIMAL(10, 2) DEFAULT 0.00,
    FOREIGN KEY (cliente_id) REFERENCES clientes(id) ON DELETE CASCADE
);

CREATE TABLE movimentacoes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    tipo_movimento ENUM('Saque', 'Deposito') NOT NULL,
    data_movimento DATE NOT NULL,
    descricao VARCHAR(200),
    valor DECIMAL(10, 2) NOT NULL,
    conta_id INT NOT NULL,
    FOREIGN KEY (conta_id) REFERENCES contas_correntes(id) ON DELETE CASCADE
);

INSERT INTO clientes (nome, rgm, email, telefone, genero, data_nascimento)
VALUES
('Vinicius Domanoski', '40731642', 'vinidomanoski@yahoo.com', '43998391657', 'masculino', '2002-06-03'),
('Lis Barbosa', '12345678', 'liswb@yahoo.com', '43999798803', 'feminino', '1968-01-03'),
('Junius Cesar', '87654321', 'junius@yahoo.com', '41998391657', 'masculino', '1968-04-18');

INSERT INTO contas_correntes (data_abertura, cliente_id, saldo, limite_credito)
VALUES
('2024-03-12', 1, 1000.00, 5000.00),
('2024-07-15', 2, 1500.00, 0.00),
('2024-09-29', 3, 2000.00, 0.00);

INSERT INTO movimentacoes (tipo_movimento, data_movimento, descricao, valor, conta_id)
VALUES
('Deposito', '2024-01-13', 'Depósito inicial', 500.00, 1),
('Saque', '2024-05-23', 'Saque em caixa', 200.00, 1),
('Deposito', '2024-06-03', 'Transferência recebida', 300.00, 1),
('Deposito', '2024-03-04', 'Depósito inicial', 700.00, 2),
('Saque', '2024-06-08', 'Compra cartão débito', 150.00, 2),
('Deposito', '2024-09-17', 'Salário recebido', 800.00, 2),
('Deposito', '2024-02-06', 'Depósito inicial', 1000.00, 3),
('Saque', '2024-05-05', 'Compra supermercado', 250.00, 3),
('Deposito', '2024-07-21', 'Transferência de terceiros', 300.00, 3);

-- Caso esteja dando erro na hora de criar o user
DROP USER 'admin'@'localhost';
DROP USER 'correntista'@'localhost';

CREATE USER 'admin'@'localhost' IDENTIFIED BY 'senha_admin';
CREATE USER 'correntista'@'localhost' IDENTIFIED BY 'senha_correntista';

GRANT ALL PRIVILEGES ON infos_contas.* TO 'admin'@'localhost';
GRANT SELECT, INSERT ON infos_contas.clientes TO 'correntista'@'localhost';
GRANT SELECT, INSERT ON infos_contas.contas_correntes TO 'correntista'@'localhost';
GRANT SELECT, INSERT ON infos_contas.movimentacoes TO 'correntista'@'localhost';

FLUSH PRIVILEGES;

-- Procedimento para Depósito
DELIMITER $$

CREATE PROCEDURE Deposito(
    IN p_idCliente INT,
    IN p_valor DECIMAL(15,2)
)
BEGIN
    DECLARE v_idConta INT;

    -- Obter idConta com base no idCliente
    SELECT id INTO v_idConta
    FROM contas_correntes
    WHERE cliente_id = p_idCliente
    LIMIT 1;

    -- Verificar se a conta foi encontrada
    IF v_idConta IS NULL THEN
        SELECT CONCAT('Nenhuma conta encontrada para o cliente: ', p_idCliente) AS Resultado;
    ELSE
        -- Atualizar saldo
        UPDATE contas_correntes
        SET saldo = saldo + p_valor
        WHERE id = v_idConta;

        -- Registrar movimentação
        INSERT INTO movimentacoes (conta_id, tipo_movimento, valor, data_movimento)
        VALUES (v_idConta, 'Deposito', p_valor, NOW());

        SELECT 'Depósito realizado com sucesso' AS Resultado;
    END IF;
END$$

DELIMITER ;

-- Procedimento para Saque
DELIMITER $$

CREATE PROCEDURE Saque(
    IN p_contaID INT,
    IN p_valor DECIMAL(15,2)
)
BEGIN
    DECLARE v_saldoAtual DECIMAL(15,2);
    DECLARE v_limiteCredito DECIMAL(15,2);

    -- Obter saldo atual e limite de crédito da conta
    SELECT saldo, limite_credito 
    INTO v_saldoAtual, v_limiteCredito
    FROM contas_correntes
    WHERE id = p_contaID
    LIMIT 1;

    -- Verificar se a conta foi encontrada
    IF v_saldoAtual IS NULL OR v_limiteCredito IS NULL THEN
        SELECT CONCAT('Conta não encontrada: ', p_contaID) AS Resultado;
    ELSE
        -- Verificar se o saque pode ser realizado
        IF v_saldoAtual + v_limiteCredito >= p_valor THEN
            -- Atualizar saldo
            UPDATE contas_correntes
            SET saldo = saldo - p_valor
            WHERE id = p_contaID;
            
            -- Registrar movimentação
            INSERT INTO movimentacoes (conta_id, tipo_movimento, valor, data_movimento)
            VALUES (p_contaID, 'Saque', p_valor, NOW());
            
            SELECT 'Saque realizado com sucesso' AS Resultado;
        ELSE
            SELECT 'Saldo insuficiente para realizar o saque' AS Resultado;
        END IF;
    END IF;
END$$

DELIMITER ;

call saque(1,200);

call deposito(1,200);