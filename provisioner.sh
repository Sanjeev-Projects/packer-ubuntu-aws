#!/usr/bin/env bash

set -e

echo "=== Updating system ==="

sudo apt-get update -y
sudo apt-get upgrade -y

echo "=== Installing basic packages ==="

sudo apt-get install -y \
    git \
    curl \
    wget \
    ca-certificates

echo "=== Configuring SSM Agent ==="

if snap list amazon-ssm-agent >/dev/null 2>&1; then

    echo "SSM Agent is already installed via Snap"

    sudo snap refresh amazon-ssm-agent

    sudo systemctl enable snap.amazon-ssm-agent.amazon-ssm-agent.service
    sudo systemctl start snap.amazon-ssm-agent.amazon-ssm-agent.service

elif dpkg -s amazon-ssm-agent >/dev/null 2>&1; then

    echo "SSM Agent is already installed via DEB"

    sudo systemctl enable amazon-ssm-agent
    sudo systemctl start amazon-ssm-agent

else

    echo "SSM Agent not found - installing DEB package"

    cd /tmp

    wget -O amazon-ssm-agent.deb \
        https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/debian_amd64/amazon-ssm-agent.deb

    sudo dpkg -i amazon-ssm-agent.deb

    sudo systemctl enable amazon-ssm-agent
    sudo systemctl start amazon-ssm-agent

    rm -f amazon-ssm-agent.deb

fi

echo "=== Verifying SSM Agent ==="

if snap list amazon-ssm-agent >/dev/null 2>&1; then

    echo "SSM Agent installed via Snap"

    sudo systemctl is-active snap.amazon-ssm-agent.amazon-ssm-agent.service

elif dpkg -s amazon-ssm-agent >/dev/null 2>&1; then

    echo "SSM Agent installed via DEB"

    sudo systemctl is-active amazon-ssm-agent

else

    echo "ERROR: SSM Agent is not installed"
    exit 1

fi

echo "=== Installing CloudWatch Agent ==="

cd /tmp

wget -O amazon-cloudwatch-agent.deb \
    https://amazoncloudwatch-agent.s3.amazonaws.com/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb

sudo dpkg -i amazon-cloudwatch-agent.deb

rm -f amazon-cloudwatch-agent.deb

echo "=== Installing Docker ==="

sudo apt-get remove -y \
    docker.io \
    docker-compose \
    docker-compose-v2 \
    docker-doc \
    podman-docker \
    containerd \
    runc || true

echo "=== Adding Docker repository ==="

sudo install -m 0755 -d /etc/apt/keyrings

sudo curl -fsSL \
    https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc

sudo chmod a+r /etc/apt/keyrings/docker.asc

sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

sudo apt-get update -y

sudo apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

echo "=== Enabling Docker ==="

sudo systemctl enable docker
sudo systemctl start docker

echo "=== Verification ==="

echo "Git:"
git --version

echo "Docker:"
docker --version

echo "SSM Agent:"

if snap list amazon-ssm-agent >/dev/null 2>&1; then
    sudo systemctl is-active snap.amazon-ssm-agent.amazon-ssm-agent.service
else
    sudo systemctl is-active amazon-ssm-agent
fi

echo "CloudWatch Agent:"
sudo test -f /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl

echo "Docker Service:"
sudo systemctl is-active docker

echo "=== Golden AMI provisioning completed ==="