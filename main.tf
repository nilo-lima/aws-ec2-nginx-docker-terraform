provider "aws" {
  region = var.aws_region
}

# Procura a AMI do Amazon Linux 2023 mais recente
data "aws_ami" "amazon_linux_2023" {
  most_recent = true

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  owners = ["137112412989"] # Amazon
}

# Busca a subnet default da primeira AZ da região configurada
data "aws_subnet" "default" {
  default_for_az    = true
  availability_zone = "${var.aws_region}a"
}

# Busca o Security Group existente pelo ID fornecido
data "aws_security_group" "existing_sg" {
  id = var.security_group_id
}

# Busca a Role IAM existente para SSM
data "aws_iam_role" "ssm_role" {
  name = var.ssm_iam_role_name
}

# Cria um Instance Profile para associar a Role SSM à instância EC2
# O prefixo project_name evita conflitos de nome (EntityAlreadyExists) em múltiplos projetos na mesma conta AWS
resource "aws_iam_instance_profile" "ssm_profile" {
  name = "${var.project_name}-ssm-instance-profile"
  role = data.aws_iam_role.ssm_role.name
}

# Cria a instância EC2
resource "aws_instance" "web_server" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  subnet_id              = data.aws_subnet.default.id
  key_name               = var.key_pair_name
  vpc_security_group_ids = [data.aws_security_group.existing_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name
  user_data              = file("${path.module}/user-data.sh")
  monitoring             = false

  root_block_device {
    volume_size           = 8
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # IMDSv2 obrigatório — protege contra SSRF no metadata service
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tags = {
    Name = "${var.project_name}-web-server"
  }
}
