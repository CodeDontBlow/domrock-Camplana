-- =============================================================================
-- Script consolidado de DDL + Seed Base + GRANTs para o ambiente `homolog` (Neon)
-- Schema: public (padrão do PostgreSQL e das migrations Flyway V1..V15)
-- Uso: colar e executar no SQL Editor da branch `homolog` (banco `neondb`) no Neon.
-- 100% idempotente (IF NOT EXISTS + ON CONFLICT DO NOTHING).
-- =============================================================================

BEGIN;

-- 1. DDL das tabelas base (equivalente a V1__create_dados_base.sql + V6__create_evento_rh.sql)
CREATE TABLE IF NOT EXISTS public.marca (
    id SERIAL PRIMARY KEY,
    cod_marca VARCHAR(10) NOT NULL,
    descr_marca VARCHAR(100) NOT NULL,
    CONSTRAINT uk_marca_cod UNIQUE (cod_marca)
);

CREATE TABLE IF NOT EXISTS public.cargo (
    id SERIAL PRIMARY KEY,
    cod_cargo VARCHAR(10) NOT NULL,
    descr_cargo VARCHAR(100) NOT NULL,
    CONSTRAINT uk_cargo_cod UNIQUE (cod_cargo)
);

CREATE TABLE IF NOT EXISTS public.funcionario (
    id SERIAL PRIMARY KEY,
    matricula VARCHAR(20) NOT NULL,
    data_admissao DATE NOT NULL,
    data_demissao DATE,
    CONSTRAINT uk_funcionario_matricula UNIQUE (matricula)
);

CREATE TABLE IF NOT EXISTS public.loja (
    id SERIAL PRIMARY KEY,
    cod_loja VARCHAR(10) NOT NULL,
    descr_loja VARCHAR(100) NOT NULL,
    marca_id INT NOT NULL,
    CONSTRAINT uk_loja_cod UNIQUE (cod_loja),
    CONSTRAINT fk_loja_marca FOREIGN KEY (marca_id) REFERENCES public.marca (id)
);

CREATE TABLE IF NOT EXISTS public.marca_cargo (
    marca_id INT NOT NULL,
    cargo_id INT NOT NULL,
    date_ref DATE NOT NULL,
    pct_comiss NUMERIC(5,2) NOT NULL,
    PRIMARY KEY (marca_id, cargo_id, date_ref),
    CONSTRAINT fk_marca_cargo_marca FOREIGN KEY (marca_id) REFERENCES public.marca (id),
    CONSTRAINT fk_marca_cargo_cargo FOREIGN KEY (cargo_id) REFERENCES public.cargo (id)
);

CREATE TABLE IF NOT EXISTS public.funcionario_loja (
    funcionario_id INT NOT NULL,
    loja_id INT NOT NULL,
    date_ref DATE NOT NULL,
    PRIMARY KEY (funcionario_id, loja_id, date_ref),
    CONSTRAINT fk_funcionario_loja_funcionario FOREIGN KEY (funcionario_id) REFERENCES public.funcionario (id),
    CONSTRAINT fk_funcionario_loja_loja FOREIGN KEY (loja_id) REFERENCES public.loja (id)
);

CREATE TABLE IF NOT EXISTS public.funcionario_cargo (
    funcionario_id INT NOT NULL,
    cargo_id INT NOT NULL,
    date_ref DATE NOT NULL,
    PRIMARY KEY (funcionario_id, cargo_id, date_ref),
    CONSTRAINT fk_funcionario_cargo_funcionario FOREIGN KEY (funcionario_id) REFERENCES public.funcionario (id),
    CONSTRAINT fk_funcionario_cargo_cargo FOREIGN KEY (cargo_id) REFERENCES public.cargo (id)
);

CREATE TABLE IF NOT EXISTS public.venda (
    id SERIAL PRIMARY KEY,
    funcionario_id INT NOT NULL,
    date_ref DATE NOT NULL,
    vlr_venda NUMERIC(10,2) NOT NULL,
    CONSTRAINT fk_venda_funcionario FOREIGN KEY (funcionario_id) REFERENCES public.funcionario (id)
);

CREATE INDEX IF NOT EXISTS idx_venda_funcionario_date_ref ON public.venda (funcionario_id, date_ref);
CREATE INDEX IF NOT EXISTS idx_funcionario_loja_funcionario_date_ref ON public.funcionario_loja (funcionario_id, date_ref);
CREATE INDEX IF NOT EXISTS idx_funcionario_cargo_funcionario_date_ref ON public.funcionario_cargo (funcionario_id, date_ref);

CREATE TABLE IF NOT EXISTS public.evento_rh (
    id SERIAL PRIMARY KEY,
    matricula VARCHAR(20) NOT NULL,
    tipo VARCHAR(30) NOT NULL,
    data_inicio DATE,
    data_fim DATE,
    cod_loja VARCHAR(10),
    dias INT,
    origem VARCHAR(255) NOT NULL,
    CONSTRAINT ck_evento_rh_tipo CHECK (tipo IN ('afastamento', 'ferias', 'licenca_maternidade', 'cobertura_loja', 'demissao')),
    CONSTRAINT uk_evento_rh UNIQUE NULLS NOT DISTINCT (matricula, tipo, data_inicio, data_fim, cod_loja, origem)
);

CREATE INDEX IF NOT EXISTS idx_evento_rh_matricula ON public.evento_rh (matricula);

-- 2. Carga inicial (DML) de marcas, cargos, lojas, funcionários, comissões e vendas (nov-dez/2025)
INSERT INTO public.marca (cod_marca, descr_marca) VALUES
    ('10', 'PRETO'),
    ('20', 'BRANCO'),
    ('30', 'AZUL'),
    ('40', 'VERMELHO'),
    ('50', 'AMARELO'),
    ('60', 'CINZA')
ON CONFLICT (cod_marca) DO NOTHING;

INSERT INTO public.cargo (cod_cargo, descr_cargo) VALUES
    ('100', 'VENDEDOR LOJA'),
    ('150', 'GERENTE DE LOJA'),
    ('200', 'VENDEDOR BALCAO'),
    ('300', 'ASSISTENTE DE VENDAS')
ON CONFLICT (cod_cargo) DO NOTHING;

INSERT INTO public.loja (cod_loja, descr_loja, marca_id)
SELECT v.cod_loja, v.descr_loja, m.id
FROM (VALUES
    ('01', 'LOJA PRETO CENTRO', '10'),
    ('02', 'LOJA BRANCO SUL',   '20'),
    ('03', 'LOJA AZUL NORTE',   '30'),
    ('04', 'LOJA VERMELHO LESTE','40'),
    ('05', 'LOJA AMARELO OESTE','50'),
    ('06', 'LOJA CINZA SHOPPING','60')
) AS v(cod_loja, descr_loja, cod_marca)
JOIN public.marca m ON m.cod_marca = v.cod_marca
ON CONFLICT (cod_loja) DO NOTHING;

INSERT INTO public.funcionario (matricula, data_admissao, data_demissao) VALUES
    ('MATRIC-01', '2023-03-01', NULL),
    ('MATRIC-02', '2022-06-15', NULL),
    ('MATRIC-03', '2024-01-10', NULL),
    ('MATRIC-04', '2023-09-01', NULL),
    ('MATRIC-05', '2024-05-20', NULL),
    ('MATRIC-06', '2024-08-01', NULL)
ON CONFLICT (matricula) DO NOTHING;

-- Percentuais de comissão vigentes (2025-12-01)
INSERT INTO public.marca_cargo (marca_id, cargo_id, date_ref, pct_comiss)
SELECT m.id, c.id, DATE '2025-12-01',
       CASE c.cod_cargo
           WHEN '100' THEN 2.50
           WHEN '150' THEN 1.50
           WHEN '200' THEN 2.00
           ELSE 1.50
       END
FROM public.marca m
CROSS JOIN public.cargo c
ON CONFLICT (marca_id, cargo_id, date_ref) DO NOTHING;

-- Vínculos mensais de loja e cargo para 2025-11 e 2025-12
INSERT INTO public.funcionario_loja (funcionario_id, loja_id, date_ref)
SELECT f.id, l.id, d.date_ref
FROM (VALUES
    ('MATRIC-01', '01'),
    ('MATRIC-02', '01'),
    ('MATRIC-03', '02'),
    ('MATRIC-04', '03'),
    ('MATRIC-05', '04'),
    ('MATRIC-06', '05')
) AS map(matricula, cod_loja)
JOIN public.funcionario f ON f.matricula = map.matricula
JOIN public.loja l ON l.cod_loja = map.cod_loja
CROSS JOIN (VALUES (DATE '2025-11-01'), (DATE '2025-12-01')) AS d(date_ref)
ON CONFLICT (funcionario_id, loja_id, date_ref) DO NOTHING;

INSERT INTO public.funcionario_cargo (funcionario_id, cargo_id, date_ref)
SELECT f.id, c.id, d.date_ref
FROM (VALUES
    ('MATRIC-01', '100'),
    ('MATRIC-02', '150'),
    ('MATRIC-03', '200'),
    ('MATRIC-04', '100'),
    ('MATRIC-05', '300'),
    ('MATRIC-06', '100')
) AS map(matricula, cod_cargo)
JOIN public.funcionario f ON f.matricula = map.matricula
JOIN public.cargo c ON c.cod_cargo = map.cod_cargo
CROSS JOIN (VALUES (DATE '2025-11-01'), (DATE '2025-12-01')) AS d(date_ref)
ON CONFLICT (funcionario_id, cargo_id, date_ref) DO NOTHING;

-- Vendas de demonstração em nov/2025 e dez/2025 (insere apenas se a tabela estiver vazia)
INSERT INTO public.venda (funcionario_id, date_ref, vlr_venda)
SELECT f.id, v.date_ref, v.vlr_venda
FROM (VALUES
    ('MATRIC-01', DATE '2025-11-24', 185000.00),
    ('MATRIC-03', DATE '2025-11-25', 142000.00),
    ('MATRIC-04', DATE '2025-11-27', 210000.00),
    ('MATRIC-05', DATE '2025-11-28',  95000.00),
    ('MATRIC-01', DATE '2025-12-20', 420000.00),
    ('MATRIC-03', DATE '2025-12-22', 310000.00),
    ('MATRIC-04', DATE '2025-12-24', 285000.00),
    ('MATRIC-05', DATE '2025-12-27', 190000.00),
    ('MATRIC-06', DATE '2025-12-30', 165000.00)
) AS v(matricula, date_ref, vlr_venda)
JOIN public.funcionario f ON f.matricula = v.matricula
WHERE NOT EXISTS (SELECT 1 FROM public.venda LIMIT 1);

-- 3. Permissões somente leitura para lana_leitura (resiliente a bancos gerenciados)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lana_leitura') THEN
        CREATE ROLE lana_leitura LOGIN;
    END IF;
    GRANT USAGE ON SCHEMA public TO lana_leitura;
    GRANT SELECT ON public.marca, public.cargo, public.funcionario, public.loja,
                    public.marca_cargo, public.funcionario_loja, public.funcionario_cargo,
                    public.venda, public.evento_rh
        TO lana_leitura;
EXCEPTION
    WHEN insufficient_privilege OR undefined_object THEN
        RAISE NOTICE 'Sem privilégio para criar/conceder role lana_leitura; verifique no painel do Neon.';
END
$$;

COMMIT;
