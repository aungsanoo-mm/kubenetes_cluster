#!/bin/bash
set -e

# Update system
apt update -y
apt install -y apt-transport-https ca-certificates curl gnupg lsb-release

# Install containerd + runc
apt install -y containerd runc

# Configure containerd
mkdir -p /etc/containerd
sh -c 'containerd config default > /etc/containerd/config.toml'

sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

systemctl enable --now containerd

# Enable kernel modules
modprobe overlay
modprobe br_netfilter

# Sysctl configuration for Kubernetes networking
tee /etc/sysctl.d/99-kubernetes-cri.conf > /dev/null <<EOF
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF

sysctl --system

# Disable swap
swapoff -a
sed -i '/ swap / s/^/#/' /etc/fstab

# Install Kubernetes
mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /" \
 | tee /etc/apt/sources.list.d/kubernetes.list

apt update -y
apt install -y kubelet kubeadm kubectl cri-tools
apt-mark hold kubelet kubeadm kubectl

systemctl enable kubelet
sudo -u ubuntu kubectl label node $(hostname) node-role.kubernetes.io/worker=worker-node
