# Template Terraform — EC2 com Amazon Linux 2023 + Docker + Nginx

Template reutilizável para provisionar uma instância AWS EC2 rodando um site estático via Nginx em Docker, com acesso via SSM (sem SSH obrigatório).

---

## Finalidade

Este repositório serve como ponto de partida para projetos que precisam de uma instância EC2 simples com:

- **Amazon Linux 2023** como sistema operacional base
- **Docker** instalado via repositório oficial
- **Nginx** servindo um site estático em container
- **Acesso via AWS Systems Manager (SSM)** — sem necessidade de abrir porta 22
- **Volume root criptografado** (gp3, 8 GB)
- **IMDSv2 obrigatório** (proteção contra SSRF no metadata service)

---

## Pré-requisitos

| Requisito      | Detalhes                                                   |
|----------------|------------------------------------------------------------|
| Terraform      | >= 1.3                                                     |
| AWS CLI        | Configurado com credenciais válidas                        |
| Security Group | Deve existir previamente na conta AWS                      |
| IAM Role       | Deve ter a política `AmazonSSMManagedInstanceCore` anexada |

---

## Como usar como template

### 1. Clone o repositório

```bash
git clone https://github.com/nilo-lima/aws-ec2-nginx-docker-terraform.git
cd aws-ec2-nginx-docker-terraform
```

### 2. Crie o arquivo `terraform.tfvars`

Copie o arquivo de exemplo e preencha com os valores do seu ambiente:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Altere as variáveis abaixo de acordo com seu ambiente:

```hcl
project_name      = "meu-projeto"           # Prefixo único para este projeto
security_group_id = "sg-xxxxxxxxxxxxxxxxx"  # ID do seu Security Group
ssm_iam_role_name = "nome-da-sua-role-ssm"  # Nome da sua IAM Role

# Opcionais (já possuem valores padrão)
# aws_region    = "us-east-1"
# instance_type = "t3.micro"
# key_pair_name = "nome-do-key-pair"  # Deixe comentado para usar apenas SSM
```

### 3. Inicialize e aplique

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

> Após o `terraform apply`, aguarde aproximadamente **2 minutos** para o `user-data.sh` concluir a instalação do Docker e iniciar o container. O site ficará disponível em `http://<public_ip>`.

---

## Variáveis

| Variável            | Tipo   | Obrigatório | Padrão      | Descrição                                                       |
|---------------------|--------|-------------|-------------|-----------------------------------------------------------------|
| `project_name`      | string | sim         | —           | Prefixo único para recursos compartilhados (IAM Instance Profile). Evita conflitos entre projetos na mesma conta AWS.                                                                 |
| `security_group_id` | string | sim         | —           | ID do Security Group existente a ser associado à instância.     |
| `ssm_iam_role_name` | string | sim         | —           | Nome da IAM Role com permissão `AmazonSSMManagedInstanceCore`.  |
| `aws_region`        | string | não         | `us-east-1` | Região AWS onde os recursos serão criados.                      |
| `instance_type`     | string | não         | `t3.micro`  | Tipo da instância EC2.                                          |
| `key_pair_name`     | string | não         | `null`      | Nome do Key Pair para SSH. Opcional — recomenda-se usar SSM.    |

---

## Outputs

| Output       | Descrição                    |
|--------------|------------------------------|
| `public_ip`  | IP público da instância EC2  |
| `public_dns` | DNS público da instância EC2 |

---

## Comandos comuns

```bash
# Inicializar (baixar providers)
terraform init

# Pré-visualizar mudanças sem aplicar
terraform plan

# Aplicar infraestrutura
terraform apply

# Destruir todos os recursos criados
terraform destroy

# Formatar código Terraform
terraform fmt

# Validar sintaxe e configuração
terraform validate
```

---

## Acessando a instância via SSM

Sem necessidade de SSH ou porta 22 aberta:

```bash
# Obtenha o ID da instância
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=meu-projeto-web-server" \
  --query "Reservations[].Instances[].InstanceId" \
  --output text

# Inicie uma sessão SSM
aws ssm start-session --target i-xxxxxxxxxxxxxxxxx
```

---

## VPC e Subnet

O projeto usa a **VPC default** e a **subnet default** da primeira AZ da região configurada (`${aws_region}a`). Isso garante comportamento previsível ao copiar o template para outras regiões — a instância sempre fica na AZ `a` da região definida em `aws_region`.

O Security Group informado em `security_group_id` deve pertencer à mesma VPC default.

---

## Customizando o site

Edite o bloco `cat <<EOF > app/index.html` em `user-data.sh` antes de executar `terraform apply`. O script roda uma única vez no primeiro boot da instância.

---

## Segurança

- **IMDSv2**: `http_tokens = "required"` — protege contra ataques SSRF via metadata service.
- **Volume criptografado**: usa a chave KMS padrão da conta AWS (`encrypted = true`).
- **Sem SSH por padrão**: `key_pair_name` é `null`; acesso exclusivamente via SSM Session Manager.
- **IAM Instance Profile prefixado**: o `project_name` é usado no nome do profile para evitar erro `EntityAlreadyExists` ao usar o template em múltiplos projetos na mesma conta AWS.

---

## Arquitetura

```
┌──────────────────────────────────────────────┐
│                 AWS Account                  │
│                                              │
│  ┌───────────────────────────────────────┐   │
│  │            EC2 Instance               │   │
│  │  AMI: Amazon Linux 2023               │   │
│  │  Volume: 8 GB gp3 (encrypted)         │   │
│  │  IMDSv2: required                     │   │
│  │                                       │   │
│  │  ┌──────────────────────────────┐     │   │
│  │  │  Docker Container (Nginx)    │     │   │
│  │  │  Porta 80 → site estático    │     │   │
│  │  └──────────────────────────────┘     │   │
│  └───────────────────────────────────────┘   │
│       │ SSM Role          │ Security Group   │
│  ┌────┴────┐         ┌────┴─────────────┐    │
│  │IAM Role │         │  Security Group  │    │
│  │  (SSM)  │         │  (pré-existente) │    │
│  └─────────┘         └──────────────────┘    │
└──────────────────────────────────────────────┘
```
---

## 💖 Apoie este Projeto Open Source

Se você gosta dos meus projetos, considere:
- 🏆 Me indicar para o GitHub Stars [Indicar Aqui](https://stars.github.com/nominate/)
- ⭐ Dar uma estrela nos repositórios
- 🐛 Reportar bugs ou melhorias
- 🤝 Contribuir com código

---

## ⚖️ Licença

Distribuído sob a licença **Apache 2.0**. Esta licença oferece permissão para uso, modificação e distribuição, além de garantir proteção contra disputas de patentes para colaboradores e usuários. Veja o arquivo [LICENSE](LICENSE) para mais informações.
