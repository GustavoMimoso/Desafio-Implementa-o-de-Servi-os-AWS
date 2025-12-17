-- ============================================
-- SCHEMA DO BANCO DE DADOS ABSTERGO PHARMACY
-- ============================================
-- PostgreSQL 12+
-- Data: 2025-12-16

-- ============================================
-- TABELAS PRINCIPAIS
-- ============================================

-- Tabela: Users (Perfis de Usuários)
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(255) NOT NULL,
  phone VARCHAR(20),
  birth_date DATE,
  gender VARCHAR(1),
  cpf VARCHAR(14) UNIQUE,
  address VARCHAR(255),
  city VARCHAR(100),
  state VARCHAR(2),
  postal_code VARCHAR(10),
  country VARCHAR(100) DEFAULT 'Brasil',
  user_type VARCHAR(20) DEFAULT 'customer', -- customer, pharmacist, admin
  status VARCHAR(20) DEFAULT 'active',
  email_verified BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_user_type ON users(user_type);

-- Tabela: Medications (Catálogo de Medicamentos)
CREATE TABLE medications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  active_ingredient VARCHAR(255) NOT NULL,
  strength VARCHAR(50), -- Ex: 500mg
  dosage_form VARCHAR(50), -- Ex: tablet, capsule, liquid
  manufacturer VARCHAR(255),
  batch_number VARCHAR(100),
  expiry_date DATE,
  price DECIMAL(10, 2) NOT NULL,
  quantity_in_stock INT DEFAULT 0,
  minimum_stock INT DEFAULT 10,
  requires_prescription BOOLEAN DEFAULT FALSE,
  contraindications TEXT,
  side_effects TEXT,
  usage_instructions TEXT,
  image_url VARCHAR(500),
  barcode VARCHAR(50) UNIQUE,
  supplier_id UUID,
  category VARCHAR(100),
  status VARCHAR(20) DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_medications_name ON medications(name);
CREATE INDEX idx_medications_barcode ON medications(barcode);
CREATE INDEX idx_medications_status ON medications(status);

-- Tabela: Prescriptions (Receitas Médicas)
CREATE TABLE prescriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id),
  medication_id UUID NOT NULL REFERENCES medications(id),
  doctor_name VARCHAR(255),
  crm VARCHAR(20),
  prescription_date DATE NOT NULL,
  expiry_date DATE,
  quantity INT NOT NULL,
  dosage VARCHAR(100),
  frequency VARCHAR(100), -- Ex: twice daily
  duration_days INT,
  notes TEXT,
  status VARCHAR(20) DEFAULT 'pending', -- pending, approved, used, expired
  image_url VARCHAR(500), -- URL da prescrição digitalizada
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_prescriptions_user_id ON prescriptions(user_id);
CREATE INDEX idx_prescriptions_medication_id ON prescriptions(medication_id);
CREATE INDEX idx_prescriptions_status ON prescriptions(status);

-- Tabela: Orders (Pedidos)
CREATE TABLE orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_number VARCHAR(50) UNIQUE NOT NULL,
  user_id UUID NOT NULL REFERENCES users(id),
  total_amount DECIMAL(10, 2) NOT NULL,
  status VARCHAR(20) DEFAULT 'pending', -- pending, processing, shipped, delivered, cancelled
  payment_method VARCHAR(50),
  payment_status VARCHAR(20) DEFAULT 'pending',
  shipping_address VARCHAR(500),
  estimated_delivery DATE,
  actual_delivery DATE,
  tracking_number VARCHAR(100),
  notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_orders_user_id ON orders(user_id);
CREATE INDEX idx_orders_order_number ON orders(order_number);
CREATE INDEX idx_orders_status ON orders(status);

-- Tabela: Order Items (Itens do Pedido)
CREATE TABLE order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  medication_id UUID NOT NULL REFERENCES medications(id),
  quantity INT NOT NULL,
  unit_price DECIMAL(10, 2) NOT NULL,
  subtotal DECIMAL(10, 2) NOT NULL,
  prescription_id UUID REFERENCES prescriptions(id),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_order_items_order_id ON order_items(order_id);

-- Tabela: Stock Movements (Controle de Estoque)
CREATE TABLE stock_movements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  medication_id UUID NOT NULL REFERENCES medications(id),
  movement_type VARCHAR(20), -- entrada, saída, devolução, ajuste
  quantity INT NOT NULL,
  reference_id UUID, -- ID do pedido ou prescrição
  reason TEXT,
  created_by UUID REFERENCES users(id),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_stock_movements_medication_id ON stock_movements(medication_id);

-- Tabela: Audit Logs (Auditoria e Compliance)
CREATE TABLE audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id),
  action VARCHAR(100) NOT NULL,
  resource_type VARCHAR(50),
  resource_id UUID,
  old_values JSONB,
  new_values JSONB,
  ip_address VARCHAR(50),
  user_agent TEXT,
  status VARCHAR(20),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at);

-- Tabela: Payment Transactions (Transações de Pagamento)
CREATE TABLE payment_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES orders(id),
  amount DECIMAL(10, 2) NOT NULL,
  payment_method VARCHAR(50),
  payment_gateway VARCHAR(100),
  transaction_id VARCHAR(100),
  status VARCHAR(20),
  error_message TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_payment_transactions_order_id ON payment_transactions(order_id);

-- Tabela: Reviews (Avaliações de Medicamentos)
CREATE TABLE reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  medication_id UUID NOT NULL REFERENCES medications(id),
  user_id UUID NOT NULL REFERENCES users(id),
  rating INT CHECK (rating >= 1 AND rating <= 5),
  title VARCHAR(255),
  comment TEXT,
  verified_purchase BOOLEAN DEFAULT FALSE,
  helpful_count INT DEFAULT 0,
  status VARCHAR(20) DEFAULT 'pending',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_reviews_medication_id ON reviews(medication_id);
CREATE INDEX idx_reviews_user_id ON reviews(user_id);

-- ============================================
-- VIEWS ÚTEIS
-- ============================================

-- View: Resumo de Pedidos do Usuário
CREATE VIEW user_orders_summary AS
SELECT 
  u.id,
  u.email,
  COUNT(o.id) as total_orders,
  SUM(o.total_amount) as total_spent,
  MAX(o.created_at) as last_order_date
FROM users u
LEFT JOIN orders o ON u.id = o.user_id
GROUP BY u.id, u.email;

-- View: Medicamentos com Estoque Baixo
CREATE VIEW low_stock_medications AS
SELECT 
  id,
  name,
  quantity_in_stock,
  minimum_stock,
  (minimum_stock - quantity_in_stock) as reorder_quantity
FROM medications
WHERE quantity_in_stock <= minimum_stock
AND status = 'active';

-- View: Receitas Expiradas
CREATE VIEW expired_prescriptions AS
SELECT 
  p.id,
  p.user_id,
  u.email,
  p.medication_id,
  m.name as medication_name,
  p.expiry_date,
  CURRENT_DATE - p.expiry_date as days_expired
FROM prescriptions p
JOIN users u ON p.user_id = u.id
JOIN medications m ON p.medication_id = m.id
WHERE p.expiry_date < CURRENT_DATE
AND p.status != 'expired';

-- ============================================
-- FUNÇÕES E TRIGGERS
-- ============================================

-- Função: Atualizar updated_at automaticamente
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Aplicar trigger a todas as tabelas que têm updated_at
CREATE TRIGGER users_updated_at BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER medications_updated_at BEFORE UPDATE ON medications
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER prescriptions_updated_at BEFORE UPDATE ON prescriptions
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER orders_updated_at BEFORE UPDATE ON orders
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER payment_transactions_updated_at BEFORE UPDATE ON payment_transactions
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Função: Registrar movimento de estoque ao criar pedido
CREATE OR REPLACE FUNCTION log_order_stock_movement()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO stock_movements (medication_id, movement_type, quantity, reference_id, reason)
  SELECT 
    oi.medication_id,
    'saída',
    oi.quantity,
    NEW.id,
    'Venda - Pedido ' || NEW.order_number
  FROM order_items oi
  WHERE oi.order_id = NEW.id;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER order_stock_movement AFTER INSERT ON orders
FOR EACH ROW EXECUTE FUNCTION log_order_stock_movement();

-- ============================================
-- DADOS DE EXEMPLO (SEEDS)
-- ============================================

-- Usuários de exemplo
INSERT INTO users (email, password_hash, full_name, phone, user_type, email_verified)
VALUES 
  ('admin@abstergo.com', '$2b$10$...', 'Admin Abstergo', '11999999999', 'admin', TRUE),
  ('farmacista@abstergo.com', '$2b$10$...', 'Farmacista Maria', '11988888888', 'pharmacist', TRUE),
  ('cliente@example.com', '$2b$10$...', 'João Cliente', '11977777777', 'customer', TRUE),
  ('patient@example.com', '$2b$10$...', 'Maria Paciente', '11966666666', 'customer', FALSE)
ON CONFLICT (email) DO NOTHING;

-- Medicamentos de exemplo
INSERT INTO medications (name, active_ingredient, strength, dosage_form, manufacturer, price, quantity_in_stock, requires_prescription, category)
VALUES 
  ('Dipirona', 'Dipirona Sódica', '500mg', 'Tablet', 'EMS', 12.50, 150, FALSE, 'Analgésicos'),
  ('Amoxicilina', 'Amoxicilina Triidratada', '500mg', 'Capsule', 'Eurofarma', 35.00, 80, TRUE, 'Antibióticos'),
  ('Vitamina C', 'Ácido Ascórbico', '1000mg', 'Tablet', 'Puran', 25.00, 200, FALSE, 'Vitaminas'),
  ('Omeprazol', 'Omeprazol', '20mg', 'Capsule', 'Aché', 28.50, 120, TRUE, 'Antácidos'),
  ('Loratadina', 'Loratadina', '10mg', 'Tablet', 'Biosintética', 18.00, 95, FALSE, 'Antialérgicos')
ON CONFLICT (name) DO NOTHING;

-- ============================================
-- ÍNDICES ADICIONAIS PARA PERFORMANCE
-- ============================================

CREATE INDEX idx_medications_supplier_id ON medications(supplier_id);
CREATE INDEX idx_medications_category ON medications(category);
CREATE INDEX idx_orders_created_at ON orders(created_at);
CREATE INDEX idx_order_items_medication_id ON order_items(medication_id);

-- ============================================
-- PERMISSIONS (Restringir acesso por role)
-- ============================================

-- Criar roles se não existem
CREATE ROLE pharmacy_app WITH LOGIN PASSWORD 'your-secure-password';
CREATE ROLE pharmacy_readonly WITH NOLOGIN;

-- Conceder permissões de leitura
GRANT CONNECT ON DATABASE pharmacy TO pharmacy_app;
GRANT USAGE ON SCHEMA public TO pharmacy_app;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO pharmacy_readonly;

-- Conceder permissões de escrita
GRANT SELECT, INSERT, UPDATE ON users, medications, prescriptions, orders, order_items, stock_movements, audit_logs TO pharmacy_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO pharmacy_app;

-- ============================================
-- ESTATÍSTICAS E ANÁLISE
-- ============================================

-- Analisar banco após inserção de dados
ANALYZE;

-- View: Relatório de Vendas
CREATE VIEW sales_report AS
SELECT 
  DATE_TRUNC('day', o.created_at) as sale_date,
  COUNT(DISTINCT o.id) as orders_count,
  COUNT(DISTINCT o.user_id) as unique_customers,
  SUM(o.total_amount) as total_revenue,
  AVG(o.total_amount) as avg_order_value
FROM orders o
GROUP BY DATE_TRUNC('day', o.created_at)
ORDER BY sale_date DESC;