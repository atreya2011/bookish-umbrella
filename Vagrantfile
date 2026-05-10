# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|
  config.vm.box = "generic/ubuntu2404"
  config.vm.hostname = "ansible-test"

  config.vm.provider :libvirt do |libvirt|
    libvirt.memory = 4096
    libvirt.cpus = 2
  end

  # Also support VirtualBox for environments without libvirt
  config.vm.provider :virtualbox do |vb|
    vb.memory = 4096
    vb.cpus = 2
  end

  # Copy playbook files into the VM
  config.vm.synced_folder ".", "/vagrant", type: "rsync",
    rsync__exclude: [".git/", ".vagrant/"]

  # Install Ansible inside the VM
  config.vm.provision "install-ansible", type: "shell", inline: <<-SHELL
    apt-get update
    apt-get install -y software-properties-common
    apt-add-repository --yes --update ppa:ansible/ansible
    apt-get install -y ansible
  SHELL

  # Run the playbook (first run - apply)
  config.vm.provision "apply", type: "shell", privileged: false, inline: <<-SHELL
    cd /vagrant
    ansible-playbook local.yml -v
  SHELL

  # Run the playbook again (idempotency check)
  config.vm.provision "idempotency", type: "shell", privileged: false, inline: <<-SHELL
    cd /vagrant
    # Capture output and check for changed=0
    OUTPUT=$(ansible-playbook local.yml -v 2>&1)
    echo "$OUTPUT"
    CHANGED=$(echo "$OUTPUT" | grep -oP 'changed=\K[0-9]+' | tail -1)
    if [ "$CHANGED" != "0" ]; then
      echo ""
      echo "FAIL: Idempotency check failed. changed=$CHANGED (expected 0)"
      exit 1
    fi
    echo ""
    echo "PASS: Idempotency check passed (changed=0)"
  SHELL

  # Verify installed binaries
  config.vm.provision "verify", type: "shell", privileged: false, inline: <<-SHELL
    FAILED=0

    verify() {
      local desc="$1"
      shift
      if "$@" > /dev/null 2>&1; then
        echo "  PASS: $desc"
      else
        echo "  FAIL: $desc"
        FAILED=1
      fi
    }

    echo "=== Verification checks ==="
    verify "zsh is installed"               zsh --version
    verify "Go is installed"                /usr/local/go/bin/go version
    verify "Node is installed"              bash -c "$HOME/.volta/bin/node --version"
    verify "Volta is installed"             bash -c "$HOME/.volta/bin/volta --version"
    verify "oh-my-zsh is installed"         test -d "$HOME/.oh-my-zsh"
    verify "powerlevel10k is installed"     test -d "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
    verify "gh is installed"                gh --version
    verify "az is installed"                az --version
    verify "terraform is installed"         terraform --version
    verify "ngrok is installed"             ngrok --version
    verify "gcloud is installed"            gcloud --version
    verify "kubectl is installed"           kubectl version --client
    verify "docker is installed"            docker --version
    verify "Google Chrome is installed"     google-chrome --version
    verify "VS Code is installed"           code --version
    verify "neovim is installed"            nvim --version
    verify "htop is installed"              htop --version

    echo ""
    if [ "$FAILED" -ne 0 ]; then
      echo "FAIL: Some verification checks failed"
      exit 1
    fi
    echo "ALL VERIFICATION CHECKS PASSED"
  SHELL
end
