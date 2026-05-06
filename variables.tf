variable "project_name" {
  description = "Nome único do projeto. Usado como prefixo em recursos compartilhados (ex: IAM Instance Profile) para evitar conflitos entre projetos na mesma conta AWS."
  type        = string
}

variable "aws_region" {
  description = "A região da AWS onde os recursos serão criados."
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "O tipo de instância EC2 a ser usado."
  type        = string
  default     = "t3.micro"
}

variable "key_pair_name" {
  description = "Nome do Key Pair da AWS para acesso SSH. Opcional — deixe null para usar apenas SSM (recomendado)."
  type        = string
  default     = null
}

variable "security_group_id" {
  description = "ID do Security Group existente a ser associado à instância."
  type        = string
}

variable "ssm_iam_role_name" {
  description = "Nome da Role IAM existente com permissões SSM (AmazonSSMManagedInstanceCore)."
  type        = string
}
