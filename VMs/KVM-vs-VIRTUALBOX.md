# Fixing VirtualBox/KVM Conflict

## The Problem

You're seeing this error:
```
VBoxManage: error: VirtualBox can't operate in VMX root mode. 
Please disable the KVM kernel extension
```

This happens because **VirtualBox and KVM cannot run at the same time** - they both need exclusive control of your CPU's virtualization features.

## Solution: Use Libvirt (KVM) - RECOMMENDED

Since KVM is already loaded on your system and is better integrated with Linux, **switch to libvirt instead of VirtualBox**.

### Quick Setup

```bash
# 1. Install libvirt and configure Vagrant
./setup-libvirt.sh

# 2. Log out and back in (to apply group changes)
# Or run: newgrp libvirt

# 3. Start VMs with libvirt provider
vagrant up --provider=libvirt

# 4. Set libvirt as default (optional)
echo 'export VAGRANT_DEFAULT_PROVIDER=libvirt' >> ~/.bashrc
source ~/.bashrc

# Now you can just run:
vagrant up
```

## Alternative: Disable KVM and Use VirtualBox

If you really want to use VirtualBox, you need to unload KVM:

### Temporarily (until reboot)
```bash
sudo modprobe -r kvm_intel kvm
vagrant up
```

### Permanently
```bash
# Blacklist KVM modules
echo "blacklist kvm" | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf
echo "blacklist kvm_intel" | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf

# Update initramfs and reboot
sudo update-initramfs -u
sudo reboot
```

⚠️ **Warning**: Disabling KVM will prevent you from using Docker Desktop, Kubernetes (kind/minikube with KVM), and other KVM-based tools.

## Comparison: Libvirt vs VirtualBox

| Feature | Libvirt (KVM) | VirtualBox |
|---------|---------------|------------|
| Performance | ⚡ Native Linux kernel | Slower (user-space) |
| Integration | ✅ Built into Linux | Requires kernel modules |
| Stability | ✅ Production-grade | Good for desktop |
| Docker/K8s | ✅ Compatible | ❌ Conflicts |
| Recommended for | Linux servers/desktops | Cross-platform |

## What Changed in Vagrantfile

The `Vagrantfile` now supports **both providers**:

```ruby
# Libvirt provider (default when KVM is available)
node.vm.provider "libvirt" do |lv|
  lv.memory = "2048"
  lv.cpus = 2
  lv.driver = "kvm"
end

# VirtualBox provider (fallback)
node.vm.provider "virtualbox" do |vb|
  vb.memory = "2048"
  vb.cpus = 2
end
```

## Using Libvirt Commands

### Start VMs
```bash
vagrant up --provider=libvirt
```

### Check Status
```bash
vagrant status
virsh list --all  # Direct libvirt command
```

### Manage VMs
```bash
vagrant ssh kafka-dev-1
vagrant halt kafka-dev-1
vagrant destroy kafka-dev-1
```

### View VM Info
```bash
virsh dominfo kafka-dev-1
virsh domifaddr kafka-dev-1  # Get IP address
```

## Networking with Libvirt

Libvirt handles networking differently than VirtualBox:

### Default Network (NAT)
- Automatic IP assignment
- VMs can reach internet
- Host can reach VMs

### Bridged Network (Like VirtualBox public_network)
- VMs get IP from your LAN DHCP
- Jenkins can reach VMs directly
- Configured automatically in Vagrantfile

## Troubleshooting

### Permission denied when starting VMs
```bash
# Add your user to libvirt group
sudo usermod -aG libvirt $USER
newgrp libvirt
```

### Cannot connect to libvirt
```bash
# Start libvirt service
sudo systemctl start libvirtd
sudo systemctl enable libvirtd
```

### vagrant-libvirt plugin errors
```bash
# Reinstall the plugin
vagrant plugin uninstall vagrant-libvirt
vagrant plugin install vagrant-libvirt
```

### Bridge network not working
```bash
# Check available bridges
brctl show

# Verify network interface
ip link show eno1
```

## Performance Tips for Libvirt

### CPU Pinning (optional)
Edit Vagrantfile to pin VMs to specific CPU cores:
```ruby
lv.cpus = 2
lv.cpuset = "0-1"  # Use cores 0 and 1
```

### Disk Cache Mode
```ruby
lv.storage :file, cache: 'writeback'
```

### Memory Backing
```ruby
lv.memorybacking :hugepages
```

## Migration from VirtualBox to Libvirt

If you already created VMs with VirtualBox:

```bash
# 1. Destroy existing VMs
vagrant destroy -f

# 2. Remove VirtualBox metadata
rm -rf .vagrant/

# 3. Start fresh with libvirt
vagrant up --provider=libvirt
```

## Summary

✅ **Use libvirt** - It's faster, more stable, and better for Linux  
❌ **Avoid VirtualBox on Linux** - Especially if you use Docker/K8s  
🚀 **KVM is already loaded** - Take advantage of it!

Run `./setup-libvirt.sh` to get started!
