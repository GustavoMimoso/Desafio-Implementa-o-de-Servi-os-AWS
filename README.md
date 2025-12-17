# 🏥 Abstergo Industries - Plataforma de Farmácia em AWS

> Implementação de infraestrutura cloud escalável para e-commerce de farmácia fictícia usando serviços AWS

[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Status](https://img.shields.io/badge/status-Em%20Desenvolvimento-blue)](https://github.com)
[![AWS](https://img.shields.io/badge/AWS-Cloud-orange?logo=amazon)](https://aws.amazon.com)

---

## 📋 Visão Geral

Este projeto implementa uma arquitetura moderna em nuvem para a **Abstergo Industries**, uma plataforma de farmácia fictícia. Utilizamos **3 serviços principais da AWS** para criar uma solução escalável, resiliente e econômica.

### 🎯 Objetivos do Projeto

✅ Implementar infraestrutura em nuvem com redução de 45-50% de custos  
✅ Criar arquitetura de 3 camadas (Web, Application, Database)  
✅ Garantir high availability e disaster recovery  
✅ Documentar decisões técnicas e casos de uso  
✅ Servir como portfólio prático de cloud computing  

---

## 🏗️ Arquitetura

```
┌─────────────────────────────────────┐
│      Usuários Finais / Cliente      │
└────────────────┬────────────────────┘
                 ↓
         ┌───────────────────┐
         │ CloudFront (CDN)  │ ← Cache global
         └───────────┬───────┘
                     ↓
         ┌───────────────────────────┐
         │ Application Load Balancer │
         └───────────┬───────────────┘
                     ↓
    ┌────────────────────────────────────┐
    │  Auto Scaling Group (EC2)          │
    │  ┌──────────┐  ┌──────────┐       │
    │  │ t3.medium│  │ t3.medium│ ...  │
    │  │Node.js   │  │Node.js   │       │
    │  └──────────┘  └──────────┘       │
    └─────────┬──────────────────────────┘
              ↓
    ┌────────────────────────────────┐
    │  RDS PostgreSQL Multi-AZ       │
    │  ├─ Primary DB                 │
    │  └─ Standby Replica (Auto)     │
    └────────────┬───────────────────┘
                 ↓
    ┌────────────────────────────────┐
    │  S3 Storage                    │
    │  ├─ Imagens de medicamentos    │
    │  ├─ Receitas/Documentos        │
    │  └─ Backups automáticos        │
    └────────────────────────────────┘
```

### 📊 Stack Técnico

| Camada | Serviço | Tecnologia | Propósito |
|--------|---------|-----------|----------|
| **Presentation** | CloudFront | CDN | Distribuição de conteúdo estático |
| **Web/API** | EC2 + ALB | Node.js, Express | Aplicação web escalável |
| **Database** | RDS | PostgreSQL | Dados persistentes com HA |
| **Storage** | S3 | Object Storage | Arquivos e backups |
| **Monitoring** | CloudWatch | Observabilidade | Logs e métricas |

---

## 🚀 Serviços AWS Implementados

### 1️⃣ **Amazon EC2** - Computação Escalável

**Configuração:**
- Tipo de instância: `t3.medium`
- Quantidade: 2-10 (Auto Scaling)
- AMI: Amazon Linux 2 / Ubuntu 22.04
- Runtime: Node.js 18+ com Express.js

**Por que EC2?**
- ✅ Controle total sobre o ambiente
- ✅ Suporte a aplicações legacy
- ✅ Escalabilidade automática com Auto Scaling Groups
- ✅ Redução de 45% vs servidor dedicado
- ✅ Integração nativa com ALB

**Casos de Uso:**
```
Carga normal (dias úteis)       → 2-3 instâncias
Períodos sazonais (flu)         → 5-7 instâncias
Promoções/Black Friday         → 10 instâncias
```

**Economia Esperada:**
```
Servidor Dedicado 24/7: $300/mês
EC2 com Auto Scaling: $120/mês
Economia: 60% redução
```

---

### 2️⃣ **Amazon RDS** - Banco de Dados Gerenciado

**Configuração:**
- Engine: PostgreSQL 15.x
- Classe: db.t3.small Multi-AZ
- Storage: 100 GB com auto-scaling
- Backup: 35 dias de retenção

**Por que RDS?**
- ✅ Backups automáticos (zero configuração)
- ✅ High Availability: RTO ~1 min, RPO ~5 seg
- ✅ Patches automáticos com zero downtime
- ✅ Redução de 50% em custo de administração
- ✅ Conformidade com padrões de saúde (HIPAA)

**Arquivos de Dados:**
```
Tabelas principais:
├── users (perfis de clientes)
├── medications (catálogo de medicamentos)
├── prescriptions (receitas digitais)
├── orders (pedidos e histórico)
└── audit_logs (conformidade)
```

**Economia Esperada:**
```
DBA a tempo integral: $4.000-5.000/mês
RDS Managed: $150/mês
Economia: ~97% em custos de operação
```

---

### 3️⃣ **Amazon S3** - Armazenamento de Objetos

**Configuração:**
- Buckets: 3 (imagens, documentos, backups)
- Classes: Standard + Intelligent-Tiering
- Versionamento: Habilitado
- Lifecycle: Automático para Glacier

**Por que S3?**
- ✅ Escalabilidade ilimitada
- ✅ Durabilidade 99.999999999% (11 noves)
- ✅ Integração com CloudFront (CDN)
- ✅ Lifecycle policies (reduz custos automaticamente)
- ✅ Disponibilidade global

**Organização de Buckets:**
```
abstergo-pharmacy-images/
├── medications/     (Standard) → CloudFront
├── thumbnails/      (Standard) → CloudFront
└── prescriptions/   (Intelligent-Tiering)
    └─ 90+ dias → Glacier

abstergo-pharmacy-docs/
├── manuals/
├── receipts/
└── audit-logs/

abstergo-pharmacy-backups/
└─ RDS snapshots (automático)
```

**Economia Esperada:**
```
Storage tradicional: $300/mês
S3 + Lifecycle: $30/mês
Economia: 90% redução com melhor durabilidade
```

---

## 📁 Estrutura do Repositório

```
abstergo-pharmacy-aws/
├── 📄 README.md                      ← Este arquivo
├── 📋 RELATORIO.md                   ← Relatório técnico completo
├── 📊 ARQUITETURA.md                 ← Diagramas e detalhes
│
├── 📂 infraestrutura/
│   ├── terraform/                    ← IaC (Infrastructure as Code)
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── rds.tf
│   │   ├── ec2.tf
│   │   ├── s3.tf
│   │   └── outputs.tf
│   │
│   ├── cloudformation/               ← Templates CloudFormation
│   │   └── pharmacy-stack.yml
│   │
│   └── scripts/                      ← Scripts de setup
│       ├── init-database.sql
│       ├── deploy.sh
│       └── health-check.sh
│
├── 📂 aplicacao/
│   ├── backend/                      ← Node.js + Express
│   │   ├── src/
│   │   │   ├── server.js
│   │   │   ├── routes/
│   │   │   ├── controllers/
│   │   │   ├── models/
│   │   │   └── config/
│   │   ├── package.json
│   │   └── Dockerfile
│   │
│   └── frontend/                     ← React
│       ├── src/
│       ├── public/
│       ├── package.json
│       └── Dockerfile
│
├── 📂 banco-dados/
│   ├── schema.sql                    ← Estrutura das tabelas
│   ├── seeds.sql                     ← Dados de exemplo
│   └── migrations/
│
├── 📂 documentacao/
│   ├── API.md                        ← Especificação da API
│   ├── SETUP.md                      ← Guia de configuração
│   ├── TROUBLESHOOTING.md            ← Resolução de problemas
│   ├── DIAGRAMA-ARQUITETURA.md       ← Arquitetura visual
│   └── CASOS-USO.md                  ← Exemplos de uso
│
├── 📂 testes/
│   ├── unit/
│   ├── integration/
│   └── load-testing/
│
├── 📂 monitarização/
│   ├── cloudwatch-alarms.json
│   ├── dashboards/
│   └── logs/
│
├── 📄 .env.example                   ← Variáveis de ambiente
├── 📄 docker-compose.yml             ← Para desenvolvimento local
├── 📄 .gitignore
└── 📄 LICENSE
```

---

## 🛠️ Como Começar

### Pré-requisitos

- ✅ Conta AWS (com free tier disponível)
- ✅ CLI AWS configurada: `aws configure`
- ✅ Node.js 18+ instalado
- ✅ Docker (opcional, para desenvolvimento)
- ✅ Git configurado

### 1. Clone o Repositório

```bash
git clone https://github.com/seu-usuario/abstergo-pharmacy-aws.git
cd abstergo-pharmacy-aws
```

### 2. Configure as Variáveis de Ambiente

```bash
cp .env.example .env
# Edite .env com suas credenciais AWS
nano .env
```

### 3. Deploy da Infraestrutura (Terraform)

```bash
cd infraestrutura/terraform

# Inicializa Terraform
terraform init

# Visualiza plano de criação
terraform plan

# Cria recursos na AWS
terraform apply
```

### 4. Setup do Banco de Dados

```bash
# Conecta ao RDS e executa schema
psql -h <seu-rds-endpoint> -U admin -d pharmacy < ../../banco-dados/schema.sql

# Insere dados de exemplo (opcional)
psql -h <seu-rds-endpoint> -U admin -d pharmacy < ../../banco-dados/seeds.sql
```

### 5. Deploy da Aplicação

```bash
cd aplicacao/backend

npm install
npm start
```

### 6. Verifique a Saúde

```bash
# Health check
curl http://seu-alb-dns/health

# Logs da aplicação
aws logs tail /aws/ec2/pharmacy-app --follow
```

---

## 📈 Monitoramento e Observabilidade

### CloudWatch Dashboards

Visualize métricas em tempo real:
```bash
# Abra no console AWS
aws cloudwatch describe-dashboards --query 'DashboardEntries[0]'
```

### Alertas Configurados

| Alerta | Limite | Ação |
|--------|--------|------|
| CPU EC2 | > 80% | Scale up |
| RDS Connection | > 80 | Notificar |
| S3 Cost | > $50/dia | Notificar |
| API Latency | > 500ms | Investigar |

---

## 💰 Estimativa de Custos

### Custo Mensal Estimado

| Serviço | Cálculo | Valor |
|---------|---------|-------|
| **EC2** | 2 x t3.medium 730h + scaling | $120 |
| **RDS** | db.t3.small Multi-AZ 730h | $150 |
| **S3** | 100 GB storage + requests | $30 |
| **ALB** | 730h + 1GB/hora processado | $16 |
| **CloudFront** | 10 GB distribuído | $2 |
| **Data Transfer** | Saída AWS | $20 |
| **Backup/Snapshot** | RDS + S3 | $10 |
| **CloudWatch** | Logs e métricas | $5 |
| | **TOTAL** | **~$353/mês** |

### Economia vs Infraestrutura Tradicional

```
Servidor Dedicado (24/7):        $500/mês
DBA em tempo integral:           $5.000/mês
Storage gerenciado:             $150/mês
Backup externo:                 $100/mês
Conformidade/Segurança manual:  $200/mês
────────────────────────────────────────
TOTAL TRADICIONAL:              $5.950/mês

AWS (proposto):                 $353/mês
────────────────────────────────────────
ECONOMIA MENSAL:                $5.597 (94% redução!)
ECONOMIA ANUAL:                 $67.164
```

---

## 🔐 Segurança

### Implementações de Segurança

✅ **VPC** com subnets privadas para RDS/EC2  
✅ **Security Groups** restritivos  
✅ **IAM Roles** com princípio de least privilege  
✅ **Encrypted EBS** volumes  
✅ **RDS Encryption** em repouso  
✅ **SSL/TLS** para data em trânsito  
✅ **WAF** no CloudFront (opcional)  
✅ **VPC Flow Logs** para auditoria  

### Conformidade

- 📋 HIPAA (dados de saúde)
- 📋 LGPD/GDPR (privacidade)
- 📋 PCI-DSS (pagamentos)

---

## 📚 Documentação Adicional

- [📖 RELATÓRIO.md](./RELATÓRIO.md) - Relatório técnico completo
- [🏗️ ARQUITETURA.md](./ARQUITETURA.md) - Diagramas detalhados
- [🔧 SETUP.md](./documentacao/SETUP.md) - Guia passo a passo
- [📡 API.md](./documentacao/API.md) - Documentação da API
- [🐛 TROUBLESHOOTING.md](./documentacao/TROUBLESHOOTING.md) - Solução de problemas

---

## 🎓 Aprendizados Principais

1. **Arquitetura em Camadas** - Web, App, Database separadas
2. **Auto Scaling** - Adaptar recursos conforme demanda
3. **High Availability** - Multi-AZ, failover automático
4. **Cost Optimization** - Usar recursos apropriados para cada caso
5. **IaC** - Infraestrutura como código (Terraform)
6. **Monitoramento** - CloudWatch para observabilidade
7. **Disaster Recovery** - Backups automáticos e PITR

---

## 🤝 Contribuindo

Encontrou um bug ou quer melhorar? Abra uma **issue** ou **pull request**!

```bash
# Fork o projeto
# Crie uma branch (git checkout -b feature/AmazingFeature)
# Commit suas mudanças (git commit -m 'Add AmazingFeature')
# Push para a branch (git push origin feature/AmazingFeature)
# Abra um Pull Request
```

---

## 📞 Suporte

- 📧 Email: gustavomimoso@outlook.com
- 🐛 Issues: [GitHub Issues](https://github.com/GustavoMimoso/Desafio-Implementa-o-de-Servi-os-AWS.git)

---

## 📄 Licença

Este projeto está licenciado sob a licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes.

---

## 🙏 Agradecimentos

- 🎓 [DIO - Digital Innovation One](https://www.dio.me/)
- ☁️ [AWS Documentation](https://docs.aws.amazon.com/)
- 📚 Comunidade open-source

---

## 📊 Estatísticas do Projeto

![Status](https://img.shields.io/badge/Status-Em%20Desenvolvimento-blue)
![Commit Activity](https://img.shields.io/badge/Commits-15+-green)
![Last Update](https://img.shields.io/badge/Atualizado-Dez%202025-lightblue)
![AWS Services](https://img.shields.io/badge/Serviços%20AWS-3-orange)

---

**Desenvolvido com ❤️ para o desafio DIO - Implementação AWS**