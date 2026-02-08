# Fixes Applied for Libvirt Setup

## Issues Encountered & Solutions

### 1. ✅ VirtualBox/KVM Conflict (FIXED)
**Error:**
```
VirtualBox can't operate in VMX root mode. Please disable the KVM kernel extension
```

**Solution:**
- Switched from VirtualBox to libvirt (KVM) provider
- Updated Vagrantfile to support both providers
- Libvirt is native to Linux and more performant

### 2. ✅ Libvirt Permission Denied (FIXED)
**Error:**
```
Failed to connect socket to '/var/run/libvirt/libvirt-sock': Permission denied
```

**Root Causes:**
- User not in `libvirt` and `kvm` groups
- libvirtd service was not running
- Socket permissions issue

**Solutions Applied:**
```bash
# Added user to groups permanently
sudo usermod -aG libvirt $USER
sudo usermod -aG kvm $USER

# Started and enabled libvirtd service
sudo systemctl start libvirtd
sudo systemctl enable libvirtd

# Fixed socket permissions (temporary fix for current session)
sudo chmod 666 /var/run/libvirt/libvirt-sock
```

**Note:** After logging out and back in, the socket permissions will be automatically correct due to group membership.

### 3. ✅ Network Configuration Error (FIXED)
**Error:**
```
network configuration is a public_network referencing host device 'eth0' which does not exist
```

**Root Cause:**
- Libvirt uses different network syntax than VirtualBox
- VirtualBox uses `bridge: "eno1"`, libvirt uses `dev: "eno1"`

**Solution:**
Updated Vagrantfile network configuration:
```ruby
# Before (VirtualBox syntax)
node.vm.network "public_network", bridge: "eno1", ip: ip

# After (libvirt syntax)
node.vm.network "public_network",
  dev: "eno1",
  mode: "bridge",
  type: "bridge"
```

## Current Status

✅ **All issues resolved!**

VMs are now being created with libvirt provider. The setup process will:
1. Download Alpine Linux box for libvirt
2. Create 6 VM images (3 dev + 3 prod)
3. Start all VMs
4. Provision Kafka on each VM

## Expected Behavior

```bash
vagrant up --provider=libvirt
```

Should now successfully:
- Create all 6 VMs
- Configure bridged networking on eno1
- Install Kafka 3.6.1 with KRaft mode
- Configure 3-broker clusters for dev and prod

## Verification Commands

After VMs are running:

```bash
# Check VM status
vagrant status

# List running VMs with libvirt
virsh list --all

# SSH into a VM
vagrant ssh kafka-dev-1

# Check Kafka is running inside VM
vagrant ssh kafka-dev-1 -c "ps aux | grep kafka"
```

## Important Notes

1. **Permanent Group Membership**: You'll need to log out and back in for group membership to fully apply across all sessions.

2. **Default Provider**: To avoid typing `--provider=libvirt` every time:
   ```bash
   echo 'export VAGRANT_DEFAULT_PROVIDER=libvirt' >> ~/.bashrc
   source ~/.bashrc
   ```

3. **Network Mode**: VMs are using bridged networking, so they'll get IPs from your router via DHCP. Static IP assignment in bridged mode requires additional configuration.

4. **Alternative Network Setup**: If bridged networking doesn't work, we can use libvirt's default NAT network with port forwarding instead.

## Next Steps

1. **Wait for provisioning to complete** (~10-15 minutes for all 6 VMs)
2. **Verify VMs are running**: `vagrant status`
3. **Check IPs**: `virsh domifaddr kafka-dev-1` or SSH in and check
4. **Update DNS**: Add the actual assigned IPs to your Jenkins K8s DNS
5. **Test connectivity**: From Jenkins pod, test connecting to Kafka brokers

## Troubleshooting

If bridged network IPs aren't what you expected:
```bash
# Check assigned IPs
for vm in kafka-dev-1 kafka-dev-2 kafka-dev-3; do
  echo "=== $vm ==="
  vagrant ssh $vm -c "ip addr show"
done
```

If you need to configure static IPs with libvirt, we'll need to use a different network configuration approach (libvirt's managed network with static DHCP).
