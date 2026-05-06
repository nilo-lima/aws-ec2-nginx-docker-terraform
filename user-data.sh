#!/bin/bash
set -euxo pipefail

# Adiciona o repositório oficial do Docker para Amazon Linux 2023
# AL2023 retorna "2023.x" em $releasever, quebrando a detecção automática do repo RHEL.
# O sed substitui $releasever por "9" (RHEL 9), cujos pacotes são compatíveis com AL2023.
dnf install -y dnf-plugins-core
dnf config-manager --add-repo https://download.docker.com/linux/rhel/docker-ce.repo
sed -i 's/\$releasever/9/g' /etc/yum.repos.d/docker-ce.repo

# Instala Docker Engine e o plugin Docker Compose
dnf install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Inicia e habilita o serviço Docker
systemctl start docker
systemctl enable docker

# Adiciona o usuário padrão ao grupo docker
usermod -aG docker ec2-user

# Symlink para compatibilidade com scripts que chamam 'docker-compose' diretamente
ln -sf /usr/libexec/docker/cli-plugins/docker-compose /usr/local/bin/docker-compose

# Cria o diretório raiz do projeto e subdiretório para o conteúdo estático
mkdir -p /home/ec2-user/static-site/app
cd /home/ec2-user/static-site

chown -R ec2-user:ec2-user /home/ec2-user/static-site

# Cria o index.html
cat <<EOF > app/index.html
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Docker + Nginx - Servidor Web</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background-color: #f0f2f5;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
            margin: 0;
        }
        .card {
            background: white;
            padding: 2rem;
            border-radius: 12px;
            box-shadow: 0 4px 6px rgba(0,0,0,0.1);
            text-align: center;
            border-top: 5px solid #28a745;
        }
        h1 { color: #1a1a1a; }
        .status {
            color: #28a745;
            font-weight: bold;
            font-size: 1.2rem;
            margin: 1rem 0;
        }
        .details { color: #666; font-size: 0.9rem; }
    </style>
</head>
<body>
    <div class="card">
        <h1>🐳 Docker + Nginx</h1>
        <p class="status">✅ O servidor está online !!!</p>
        <p>Se você está vendo esta página, o mapeamento de portas e o container funcionaram perfeitamente.</p>
        <div class="details">
            <p>Servidor: Nginx (Amazon Linux)</p>
            <p>Ambiente: Containerizado via Docker</p>
        </div>
    </div>
</body>
</html>
EOF

# Cria o Dockerfile para o Nginx
cat <<EOF > Dockerfile
FROM nginx:alpine
COPY app/ /usr/share/nginx/html/
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
EOF

# Cria o docker-compose.yml
cat <<EOF > docker-compose.yml
services:
  web:
    build: .
    ports:
      - "80:80"
    restart: always
    container_name: static-site-nginx
    volumes:
      - ./app/index.html:/usr/share/nginx/html/index.html
EOF

# Inicia o serviço via Docker Compose
docker-compose up -d
