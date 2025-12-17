# RELATÓRIO DE IMPLEMENTAÇÃO DE SERVIÇOS AWS

**Data:** 16 de dezembro de 2025  
**Empresa:** Abstergo Industries (Plataforma de Farmácia Fictícia)  
**Responsável:** Gustavo Mimoso  

---

## Introdução

Este relatório apresenta o processo de implementação de infraestrutura em nuvem da plataforma digital da Abstergo Industries, uma farmácia fictícia com operações de e-commerce. O objetivo do projeto é eleger 3 serviços AWS estratégicos para reduzir custos operacionais imediatos, melhorar a escalabilidade e oferecer melhor experiência ao usuário.

A escolha dos serviços foi baseada em análise de casos de uso reais do setor de saúde e farmácia, considerando padrões de arquitetura comprovados e melhorias de custo de até 72% em comparação com infraestrutura tradicional.

---

## Descrição do Projeto

O projeto de implementação foi estruturado em 3 etapas, cada uma focada em um pilar específico da infraestrutura cloud:

### **Etapa 1: Amazon EC2 (Elastic Compute Cloud)**

#### Nome da Ferramenta
Amazon EC2 - Instâncias de Computação Escalável

#### Foco da Ferramenta
- Hospedagem de aplicação web (Node.js/Express + React)
- Camada de aplicação (Application Tier) na arquitetura de 3 camadas
- Auto Scaling para lidar com picos de demanda (medicamentos sazonais, períodos de promoção)
- Processamento de pedidos e lógica de negócio

#### Descrição de Caso de Uso

**Cenário:** A Abstergo Industries recebe picos de tráfego inconsistentes:
- Dias normais: 10-15 requisições/segundo
- Períodos sazonais (gripe, alergias): 50+ requisições/segundo
- Promoções especiais: até 100 requisições/segundo

**Solução:**
- Usar **EC2 t3.medium** para carga normal (custos menores com burstable performance)
- Implementar **Auto Scaling Group** que escala de 2 para 10 instâncias automaticamente
- Utilizar **Application Load Balancer** para distribuir requisições
- Implementar **Reserved Instances** para base fixa (reduz 72% do custo das instâncias sempre ligadas)

**Benefícios:**
- Redução de 45% em custos de computação (vs. servidor dedicado 24/7)
- Suporta crescimento sem investimento em hardware
- Pagamento apenas pelos recursos utilizados (pay-as-you-go)
- Escalabilidade automática sem intervenção manual

#### Arquitetura Implementada
```
Usuários → ALB (Application Load Balancer)
              ↓
        Auto Scaling Group (2-10 instâncias)
              ↓
        EC2 t3.medium com:
        - Node.js + Express
        - React Frontend (Nginx)
        - CloudWatch para monitoramento
```

---

### **Etapa 2: Amazon RDS (Relational Database Service)**

#### Nome da Ferramenta
Amazon RDS - Banco de Dados Gerenciado (PostgreSQL/MySQL)

#### Foco da Ferramenta
- Armazenamento persistente de dados de farmácia (estoque, prescrições, usuários)
- Camada de dados (Database Tier) da arquitetura
- High Availability através de Multi-AZ (Availability Zones)
- Backup automático e Point-in-Time Recovery (PITR)
- Conformidade com regulamentações de saúde (segurança de dados)

#### Descrição de Caso de Uso

**Cenário:** Sistema de gerenciamento de farmácia precisa armazenar:
- Catálogo de medicamentos (nome, dosagem, preço, estoque)
- Pedidos de clientes (histórico completo)
- Perfis de usuários e histórico de prescrições
- Dados críticos que não podem ser perdidos

**Solução:**
- Usar **Amazon RDS PostgreSQL** (database engine robusto e escalável)
- Ativar **Multi-AZ Deployment** (replica automática em zona diferente)
- Configurar **Automated Backups** com retenção de 35 dias
- Utilizar **Read Replicas** para consultas pesadas (relatórios, analytics)
- Implementar **Database Activity Monitoring** para segurança

**Benefícios:**
- Eliminação de overhead de manutenção (patches, backups automáticos)
- High Availability: RTO ~1 minuto, RPO ~5 segundos
- Redução de 50% em custo de administração vs. servidor dedicado
- Conformidade automática com padrões de backup
- Escalabilidade de storage sem downtime

#### Arquitetura Implementada
```
Aplicação EC2 → RDS Primary (Multi-AZ)
                     ↓
                Database Replica
                
Relatórios/Analytics → Read Replica (reduz carga no primary)

Backup Automático → S3 (14-35 dias de retenção)
```

---

### **Etapa 3: Amazon S3 (Simple Storage Service)**

#### Nome da Ferramenta
Amazon S3 - Armazenamento de Objetos Escalável

#### Foco da Ferramenta
- Armazenamento de imagens de medicamentos (thumbs, full-size)
- Documentação (bulas, receitas scaneadas)
- Backups de banco de dados
- Logs de aplicação
- Arquivos de configuração e assets estáticos

#### Descrição de Caso de Uso

**Cenário:** Farmácia precisa armazenar:
- 15.000 fotos de medicamentos (catálogo)
- 50.000 receitas digitalizadas (escaneadas por clientes)
- Backups diários do RDS (~500 MB cada)
- Logs de acesso (compliance, auditoria)

**Solução:**
- Usar **S3 Standard** para arquivos frequentemente acessados (imagens do catálogo)
- Usar **S3 Intelligent-Tiering** para dados com acesso variável
- Configurar **Lifecycle Policies** para mover:
  - Arquivos > 30 dias sem acesso → S3 Standard-IA (reduz 50% custo)
  - Arquivos > 90 dias → S3 Glacier (reduz 80% custo)
- Usar **CloudFront** para distribuir imagens globalmente (reduz latência e custos de transferência)
- Habilitar **Versioning** para histórico de arquivos

**Benefícios:**
- Redução de 65% em custos de armazenamento (vs. storage tradicional)
- Escalabilidade ilimitada sem provisioning
- Disponibilidade 99,99% e durabilidade 99,999999999%
- Performance global via CloudFront
- Reduz carga do EC2 (servidor não precisa fazer I/O de arquivo)

#### Arquitetura Implementada
```
Imagens de Medicamentos → S3 Standard → CloudFront (CDN)
                                            ↓
                                      Usuários ao redor do mundo
                                      (acesso mais rápido)

Receitas/Documentos → S3 Standard-IA (menos acessadas)
                         ↓
                    S3 Glacier (após 90 dias)

Backups RDS → S3 Lifecycle Policy
               (automático, sem gerenciamento manual)
```

---

## Conclusão

A implementação de serviços AWS na **Abstergo Industries** proporcionará benefícios imediatos e sustentáveis:

### Benefícios Esperados:

| Serviço | Redução de Custo | Benefício Operacional |
|---------|-----------------|----------------------|
| **EC2** | 45% | Escalabilidade automática, pagamento por uso |
| **RDS** | 50% | Backup automático, alta disponibilidade, zero downtime |
| **S3** | 65% | Storage ilimitado, distribuição global, compliance |
| **TOTAL** | **~52% redução geral** | Infraestrutura moderna e resiliente |

### Próximos Passos Recomendados:

1. **Curto Prazo (1-2 semanas):**
   - Implementar EC2 com Auto Scaling Group
   - Configurar RDS PostgreSQL Multi-AZ
   - Criar buckets S3 com políticas lifecycle

2. **Médio Prazo (1-2 meses):**
   - Implementar CloudFront para distribuição de imagens
   - Configurar CloudWatch para monitoramento centralizado
   - Ativar AWS Backup para compliance

3. **Longo Prazo (3+ meses):**
   - Explorar Lambda para processamento serverless
   - Implementar DynamoDB para cache de sessões
   - Adicionar Analytics com QuickSight para insights de negócio

### Recomendação Final:

Recomenda-se a continuidade da utilização dos serviços AWS implementados, com revisão trimestral dos custos usando **AWS Cost Explorer**. O investimento em infraestrutura cloud posiciona a Abstergo Industries para crescimento escalável e inovação contínua no segmento de e-commerce farmacêutico.

---

## Anexos

### Anexo A: Diagrama de Arquitetura
```
┌─────────────────────────────────────────────────────┐
│              INTERNET / USUÁRIOS FINAIS              │
└────────────────────────┬────────────────────────────┘
                         ↓
         ┌───────────────────────────────┐
         │  Application Load Balancer    │
         │  (Gerencia tráfego entrada)   │
         └────────────┬────────────────┘
                      ↓
    ┌─────────────────────────────────────┐
    │  Auto Scaling Group (2-10 EC2)      │
    │  ┌─────────┐  ┌─────────┐           │
    │  │ EC2 #1  │  │ EC2 #2  │ ...      │
    │  │Node.js  │  │Node.js  │           │
    │  └─────────┘  └─────────┘           │
    └────────┬────────────────┬────────────┘
             ↓                ↓
        ┌────────────┐   ┌──────────────┐
        │ RDS Primary│ → │RDS Replica   │
        │ PostgreSQL │   │(Multi-AZ)    │
        └────────────┘   └──────────────┘
             ↓
        ┌────────────┐
        │  S3 Buckets│
        │ - Imagens  │
        │ - Backups  │
        │ - Logs     │
        └────────────┘
             ↓
        ┌────────────┐
        │ CloudFront │
        │   (CDN)    │
        └────────────┘
```

### Anexo B: Estimativa de Custos Mensais

**Com Infraestrutura Tradicional (Servidor Dedicado):**
- Servidor dedicado: $300/mês
- Backup externo: $100/mês
- Storage adicional: $150/mês
- **Total: $550/mês**

**Com AWS (Proposto):**
- EC2 (2x base + scaling): $120/mês
- RDS PostgreSQL Multi-AZ: $150/mês
- S3 Storage: $30/mês
- Data Transfer: $20/mês
- **Total: $320/mês**

**Economia: $230/mês (42% de redução)**

### Anexo C: Links e Referências

- [Documentação AWS EC2](https://docs.aws.amazon.com/ec2/)
- [Documentação AWS RDS](https://docs.aws.amazon.com/rds/)
- [Documentação AWS S3](https://docs.aws.amazon.com/s3/)
- [AWS Cost Calculator](https://calculator.aws/)
- [Case Study: Pharmacy on AWS](https://aws.amazon.com/blogs/industries/pharmacy-in-the-cloud-aws-transforms-medication-safety-and-operations/)

---

## Assinatura do Responsável pelo Projeto

**Nome:** [Seu Nome Completo]

**Data:** 16 de dezembro de 2025

**Assinatura:** _____________________

---

*Documento preparado como parte do desafio prático DIO - Implementação de Serviços AWS para Farmácia Fictícia*