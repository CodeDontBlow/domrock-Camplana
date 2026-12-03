-- =============================================================================
-- Seed idempotente de Usuários e Perfis para o ambiente `homolog` (Neon)
-- Schema compatível com Flyway V2__create_usuario.sql, V4 e V12.
-- Senha padrão de todos os usuários abaixo: 123456
-- =============================================================================

BEGIN;

CREATE TABLE IF NOT EXISTS public.usuario (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    senha VARCHAR(255) NOT NULL,
    perfil VARCHAR(30) NOT NULL,
    ativo BOOLEAN DEFAULT TRUE NOT NULL,
    CONSTRAINT uk_usuario_email UNIQUE (email)
);

INSERT INTO public.usuario (nome, email, senha, perfil, ativo) VALUES
    ('Gabriela', 'gabriela@camplana.com.br', '$2a$10$6Nm9z0bqXZeNPicMq.Pux.8vISzELW1lIDGMHQA10y40Z1b.XLon.', 'GERENTE',    true),
    ('Sérgio',   'sergio@camplana.com.br',   '$2a$10$6Nm9z0bqXZeNPicMq.Pux.8vISzELW1lIDGMHQA10y40Z1b.XLon.', 'SUPERVISOR', true),
    ('Sílvia',   'silvia@camplana.com.br',   '$2a$10$6Nm9z0bqXZeNPicMq.Pux.8vISzELW1lIDGMHQA10y40Z1b.XLon.', 'SUPERVISOR', true),
    ('Ana',      'ana@camplana.com.br',      '$2a$10$6Nm9z0bqXZeNPicMq.Pux.8vISzELW1lIDGMHQA10y40Z1b.XLon.', 'ADMIN',      true),
    ('Paulo',    'paulo@camplana.com.br',    '$2a$10$6Nm9z0bqXZeNPicMq.Pux.8vISzELW1lIDGMHQA10y40Z1b.XLon.', 'AUDITOR',    true)
ON CONFLICT (email) DO NOTHING;

COMMIT;
