#!/bin/bash
set -e

echo "=========================================="
echo "Setting up Vagrant with Libvirt (KVM)"
echo "=========================================="
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Check if KVM is available
echo -e "${YELLOW}→${NC} Checking KVM support..."
if [ ! -e /dev/kvm ]; then
    echo -e "${RED}✗${NC} KVM is not available on this system"
    echo "Please enable virtualization in your BIOS/UEFI"
    exit 1
fi
echo -e "${GREEN}✓${NC} KVM is available"

# Install required packages
echo ""
echo -e "${YELLOW}→${NC} Installing libvirt and dependencies..."
sudo apt-get update
sudo apt-get install -y \
    qemu-kvm \
    libvirt-daemon-system \
    libvirt-clients \
    bridge-utils \
    virtinst \
    virt-manager \
    libvirt-dev \
    ruby-dev \
    gcc \
    make

echo -e "${GREEN}✓${NC} Packages installed"

# Add user to libvirt groups
echo ""
echo -e "${YELLOW}→${NC} Adding user to libvirt groups..."
sudo usermod -aG libvirt $USER
sudo usermod -aG kvm $USER
echo -e "${GREEN}✓${NC} User added to libvirt and kvm groups"

# Start libvirt service
echo ""
echo -e "${YELLOW}→${NC} Starting libvirt service..."
sudo systemctl enable libvirtd
sudo systemctl start libvirtd
echo -e "${GREEN}✓${NC} Libvirt service is running"

# Install Vagrant if not already installed
if ! command -v vagrant &> /dev/null; then
    echo ""
    echo -e "${YELLOW}→${NC} Installing Vagrant..."
    wget -O- https://apt.releases.hashicorp.com/gpg | \
        sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
        sudo tee /etc/apt/sources.list.d/hashicorp.list
    
    sudo apt-get update
    sudo apt-get install -y vagrant
    echo -e "${GREEN}✓${NC} Vagrant installed"
else
    echo -e "${GREEN}✓${NC} Vagrant is already installed"
fi

# Install vagrant-libvirt plugin
echo ""
echo -e "${YELLOW}→${NC} Installing vagrant-libvirt plugin..."
vagrant plugin install vagrant-libvirt
echo -e "${GREEN}✓${NC} vagrant-libvirt plugin installed"

# Remove VirtualBox if installed (optional)
echo ""
if command -v vboxmanage &> /dev/null; then
    echo -e "${YELLOW}⚠${NC}  VirtualBox is installed. It conflicts with KVM."
    read -p "Do you want to remove VirtualBox? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo apt-get remove -y virtualbox virtualbox-* || true
        echo -e "${GREEN}✓${NC} VirtualBox removed"
    else
        echo -e "${YELLOW}⚠${NC}  VirtualBox kept. Remember: You cannot run VirtualBox and KVM simultaneously."
    fi
fi

# Verify installation
echo ""
echo "=========================================="
echo "Verifying Installation"
echo "=========================================="

if command -v vagrant &> /dev/null; then
    VAGRANT_VERSION=$(vagrant --version)
    echo -e "${GREEN}✓${NC} ${VAGRANT_VERSION}"
else
    echo -e "${RED}✗${NC} Vagrant not found"
fi

if systemctl is-active --quiet libvirtd; then
    echo -e "${GREEN}✓${NC} libvirtd service is running"
else
    echo -e "${RED}✗${NC} libvirtd service is not running"
fi

if vagrant plugin list | grep -q vagrant-libvirt; then
    echo -e "${GREEN}✓${NC} vagrant-libvirt plugin installed"
else
    echo -e "${RED}✗${NC} vagrant-libvirt plugin not found"
fi

echo ""
echo "=========================================="
echo -e "${GREEN}Setup Complete!${NC}"
echo "=========================================="
echo ""
echo -e "${YELLOW}IMPORTANT:${NC} You may need to log out and back in for group changes to take effect."
echo ""
echo "Next steps:"
echo "  1. Log out and back in (or run: newgrp libvirt)"
echo "  2. Run: vagrant up --provider=libvirt"
echo "  3. Check status: vagrant status"
echo ""
