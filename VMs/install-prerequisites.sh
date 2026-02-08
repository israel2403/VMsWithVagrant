#!/bin/bash
set -e

echo "=================================================="
echo "Installing Prerequisites for Kafka VMs"
echo "=================================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running on Ubuntu/Debian
if [ ! -f /etc/debian_version ]; then
    echo -e "${RED}Error: This script is designed for Ubuntu/Debian systems${NC}"
    exit 1
fi

echo -e "${YELLOW}→${NC} Updating package lists..."
sudo apt-get update

# Install VirtualBox
echo ""
echo -e "${YELLOW}→${NC} Installing Oracle VirtualBox..."

if command -v vboxmanage &> /dev/null; then
    VBOX_VERSION=$(vboxmanage --version | cut -d'r' -f1)
    echo -e "${GREEN}✓${NC} VirtualBox is already installed (version: ${VBOX_VERSION})"
else
    echo "  Adding Oracle VirtualBox repository..."
    wget -O- https://www.virtualbox.org/download/oracle_vbox_2016.asc | \
        sudo gpg --dearmor --yes --output /usr/share/keyrings/oracle-virtualbox-2016.gpg
    
    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/oracle-virtualbox-2016.gpg] https://download.virtualbox.org/virtualbox/debian $(lsb_release -cs) contrib" | \
        sudo tee /etc/apt/sources.list.d/virtualbox.list
    
    sudo apt-get update
    
    echo "  Installing VirtualBox 7.0..."
    sudo apt-get install -y virtualbox-7.0
    
    echo -e "${GREEN}✓${NC} VirtualBox installed successfully"
fi

# Install Vagrant
echo ""
echo -e "${YELLOW}→${NC} Installing Vagrant..."

if command -v vagrant &> /dev/null; then
    VAGRANT_VERSION=$(vagrant --version | cut -d' ' -f2)
    echo -e "${GREEN}✓${NC} Vagrant is already installed (version: ${VAGRANT_VERSION})"
else
    echo "  Adding HashiCorp repository..."
    wget -O- https://apt.releases.hashicorp.com/gpg | \
        sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
        sudo tee /etc/apt/sources.list.d/hashicorp.list
    
    sudo apt-get update
    
    echo "  Installing Vagrant..."
    sudo apt-get install -y vagrant
    
    echo -e "${GREEN}✓${NC} Vagrant installed successfully"
fi

# Add user to vboxusers group
echo ""
echo -e "${YELLOW}→${NC} Configuring permissions..."
if groups $USER | grep &>/dev/null '\bvboxusers\b'; then
    echo -e "${GREEN}✓${NC} User already in vboxusers group"
else
    sudo usermod -aG vboxusers $USER
    echo -e "${GREEN}✓${NC} User added to vboxusers group"
    echo -e "${YELLOW}⚠${NC}  You may need to log out and back in for group changes to take effect"
fi

# Install optional tools
echo ""
echo -e "${YELLOW}→${NC} Installing optional tools..."

# kafkacat for testing
if command -v kafkacat &> /dev/null || command -v kcat &> /dev/null; then
    echo -e "${GREEN}✓${NC} kafkacat is already installed"
else
    echo "  Installing kafkacat..."
    sudo apt-get install -y kafkacat 2>/dev/null || echo -e "${YELLOW}⚠${NC}  kafkacat not available in repositories (optional)"
fi

# Verify installations
echo ""
echo "=================================================="
echo "Verifying Installations"
echo "=================================================="

if command -v vboxmanage &> /dev/null; then
    VBOX_VERSION=$(vboxmanage --version)
    echo -e "${GREEN}✓${NC} VirtualBox: ${VBOX_VERSION}"
else
    echo -e "${RED}✗${NC} VirtualBox not found"
fi

if command -v vagrant &> /dev/null; then
    VAGRANT_VERSION=$(vagrant --version)
    echo -e "${GREEN}✓${NC} ${VAGRANT_VERSION}"
else
    echo -e "${RED}✗${NC} Vagrant not found"
fi

echo ""
echo "=================================================="
echo -e "${GREEN}Installation Complete!${NC}"
echo "=================================================="
echo ""
echo "Next steps:"
echo "  1. If you were added to vboxusers group, log out and back in"
echo "  2. Run 'vagrant up' to start the VMs"
echo "  3. See README.md for usage instructions"
echo ""
