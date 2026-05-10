# personal-ansible-workstation-config

Ansible playbook that provisions a Pop!_OS / Ubuntu workstation with dev tools, CLI utilities, and desktop apps.

## What It Installs

| Category | Tools |
|---|---|
| Essentials | zsh, oh-my-zsh + powerlevel10k, neovim, htop, peek, Fira Code font, WireGuard |
| Input | fcitx5 + mozc (Japanese input) |
| Languages | Go (tarball), Node.js (via Volta) |
| Cloud/Infra | Docker, Terraform, Azure CLI, gcloud + kubectl |
| Dev tools | VS Code, GitHub CLI, ngrok |
| Apps | Google Chrome, Slack, ScreenRec, Tailscale |

## Prerequisites

Ubuntu / Pop!_OS with Ansible installed:

```bash
sudo apt update
sudo apt install software-properties-common
sudo apt-add-repository --yes --update ppa:ansible/ansible
sudo apt install ansible
```

For linting (optional but recommended):

```bash
pip install ansible-lint
```

## Quick Start

```bash
# Run the full playbook
ansible-playbook local.yml -v

# Run only specific tools (tags match filenames)
ansible-playbook local.yml --tags "go,docker,gh"

# Lint
ansible-lint local.yml
```

## Testing

Two test types: **ansible-lint** (fast syntax check) and **Vagrant VM integration** (full end-to-end). Both can be run locally or via CI.

### Vagrant Prerequisites

Install Vagrant and a VM provider:

```bash
# Option A: libvirt/KVM (recommended on Linux — faster, native)
sudo apt install qemu-kvm libvirt-daemon-system vagrant vagrant-libvirt
sudo usermod -aG libvirt $USER
# Log out and back in for group membership to take effect

# Option B: VirtualBox
sudo apt install virtualbox vagrant
```

Verify:

```bash
vagrant --version
# For libvirt: virsh list --all
# For VirtualBox: VBoxManage --version
```

### Running Tests Locally

```bash
# Full test: apply → idempotency check → binary verification
# Keeps the VM running for debugging after completion
./test.sh

# Same, but destroys the VM after a successful run
./test.sh --destroy
```

**First run takes ~10-15 minutes** (downloads the Ubuntu 24.04 box + installs everything). Subsequent runs are faster if the box is cached.

### What the Test Validates

After installing Ansible in the VM, the test runs three provisioners in sequence:

1. **apply** — runs `ansible-playbook local.yml` on a fresh Ubuntu 24.04 VM
2. **idempotency** — runs the same playbook again and asserts `changed=0`
3. **verify** — checks that 17 tools are actually installed (Go, Node, gh, az, terraform, Docker, Chrome, VS Code, etc.)

If any step fails, the VM stays running. Inspect it:

```bash
vagrant ssh                  # SSH into the VM
vagrant provision --provision-with verify  # Re-run only the verify step
```

### Debugging Failures

```bash
# SSH into the failed VM
vagrant ssh

# Check what ansible-playbook would do (dry run)
cd /vagrant && ansible-playbook local.yml --check -v

# Re-run a specific tag
cd /vagrant && ansible-playbook local.yml --tags "docker" -v

# When done debugging
vagrant destroy -f
```

If the VM gets into a bad state:

```bash
# Nuclear option: destroy and start fresh
vagrant destroy -f
./test.sh

# If libvirt VMs are orphaned
virsh list --all
virsh destroy ansible-test
virsh undefine ansible-test
```

### CI

GitHub Actions runs two jobs on every push/PR and monthly:

1. **ansible-lint** — fast syntax and style check (~30s)
2. **Vagrant + KVM** — full VM integration test (~10-15 min)

See `.github/workflows/test.yml`. Manual trigger also available via `workflow_dispatch`.
