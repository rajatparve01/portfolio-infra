#!/bin/bash
# Runs once when an app instance (in the private subnet) first boots.
# Installs Node.js, nginx, SSM agent (pre-installed on AL2023), clones the
# repo, starts the app with pm2, and configures nginx as a reverse proxy.

set -e
exec > /var/log/user-data.log 2>&1

dnf update -y
dnf install -y nginx git

# Install Node.js 20
curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
dnf install -y nodejs

npm install -g pm2

# Clone app code
mkdir -p /var/www
cd /var/www
git clone "${github_repo_url}" portfolio
cd portfolio
npm install
npm run build || true   # no-op if there's no build step

# Start app with pm2 on APP_PORT (Jenkins deploys will `pm2 restart` this)
PORT=${app_port} pm2 start npm --name portfolio -- start
pm2 startup systemd -u ec2-user --hp /home/ec2-user
pm2 save

# Configure nginx as reverse proxy: 80 -> app_port
cat > /etc/nginx/conf.d/portfolio.conf << NGINX
server {
    listen 80;
    server_name _;

    location / {
        proxy_pass http://127.0.0.1:${app_port};
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_cache_bypass \$http_upgrade;
    }
}
NGINX

systemctl enable nginx
systemctl restart nginx
