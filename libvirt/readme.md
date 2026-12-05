# Infrastructure Baseline: KVM Provisioning and Hardening with Terraform, Ansible
Tested working Fedora 44


### 1. KVM and libvirt
```bash
sudo dnf install -y @virtualization      
sudo dnf install -y guestfs-tools 
```

### 2. Terraform 
```bash
sudo dnf install -y dnf-plugins-core
sudo dnf config-manager addrepo --from-repofile=https://rpm.releases.hashicorp.com/fedora/hashicorp.repo
sudo dnf install -y terraform
```

### 3. Python, for the Ansible virtualenv
```bash
sudo dnf install -y python3 python3-pip
```

### 4. General tools
```bash
sudo dnf install -y git make jq curl openssh-clients
sudo dnf install -y gh lazygit graphviz   # optional: GitHub CLI, git TUI, terraform graph rendering
```

**Turn on libvirt.** 
```bash
sudo systemctl enable --now virtqemud.socket virtnetworkd.socket virtstoraged.socket
sudo usermod -aG libvirt $USER && newgrp libvirt
virt-host-validate qemu          
```

**Start the default network:**
```bash
virsh -c qemu:///system net-start default
virsh -c qemu:///system net-autostart default
```

**Set up the Ansible virtualenv** 
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install ansible ansible-lint
ansible-galaxy collection install community.general ansible.posix
```

### SSH key

An ed25519 key at `~/.ssh/id_ed25519.pub` (or set `ssh_public_key_path`):

```bash
ssh-keygen -t ed25519
```

## Setup using makefile
```bash
make up; make harden; make verify
```