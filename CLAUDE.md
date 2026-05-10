# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

Personal Ansible playbook that provisions a Pop!_OS / Ubuntu workstation with dev tools, CLI utilities, and desktop apps. Single playbook (`local.yml`) runs with `become: true` against localhost.

## Commands

```bash
# Run the full playbook on the current machine
ansible-playbook local.yml -v

# Run only specific tools (each task file has a tag matching its filename)
ansible-playbook local.yml --tags "go,docker,gh"

# Lint
ansible-lint local.yml

# Full test (Vagrant VM: apply → idempotency → binary verification)
./test.sh              # keeps VM running for debugging
./test.sh --destroy    # tears down VM after
```

## Architecture

```
local.yml                          # Entry point. pre_tasks set deb_architecture.
├── tasks/                         # One file per tool/app
│   ├── azure-cli.yml              # ┐
│   ├── gh.yml                     # │
│   ├── ngrok.yml                  # │ These 8 files use the shared
│   ├── screenrec.yml              # │ apt_repo_package role via include_role
│   ├── slack.yml                  # │
│   ├── tailscale.yml              # │
│   ├── terraform.yml              # │
│   ├── gcloud-cli-kubectl.yml     # ┘
│   ├── docker.yml                 # Standalone — uses DEB822 repo format
│   ├── chrome-vscode.yml          # Standalone — direct .deb downloads
│   ├── go.yml                     # Standalone — tarball install with version check
│   ├── oh-my-zsh.yml              # Standalone — shell script + git clone
│   └── volta-node.yml             # Standalone — shell script install
└── roles/
    └── apt_repo_package/          # Shared role: GPG key → apt_repository → apt install
        └── tasks/main.yml         #   Params: gpg_url, keyring_name, repo_line, repo_filename, packages
```

## Key Patterns

- **`deb_architecture`** is registered once in `pre_tasks` and referenced by all task files — never re-register it per-task.
- **`ansible_env.HOME` / `ansible_env.USER`** for user paths — never use `shell: echo $HOME` or `shell: whoami`.
- **`import_tasks`** (static) for all task includes — never `include_tasks`. Tags propagate correctly with `import_tasks`.
- **`state: latest`** is intentional — this is a personal workstation, always upgrade.
- **Idempotency matters.** Tasks that download/install scripts (oh-my-zsh, Volta) use `stat` checks to skip on re-runs.
- **Retry logic** for apt tasks lives in the shared role. `docker.yml` also has its own retry logic since it doesn't use the role. The dpkg lock contention workaround (`retries: 5, delay: 5`) is documented in the role.

## Adding a New Tool

**If it's installed via APT repo** (GPG key + PPA): create a task file using `include_role: apt_repo_package` with vars. See any of the 8 role-based task files for the pattern.

**If it needs custom install logic** (tarball, script, .deb): create a standalone task file. Use `deb_architecture.stdout` for arch, `ansible_env.HOME` for user home.

In both cases: add `import_tasks` + tag in `local.yml`, and add a verification check in the Vagrantfile `verify` provisioner.

## Testing

Two CI layers in `.github/workflows/test.yml`:
1. **ansible-lint** — fast syntax/style check
2. **Vagrant + KVM** — full VM integration test (apply, idempotency, binary verification)

Triggers: push to main, PRs, monthly schedule, manual dispatch.

Locally: `./test.sh` requires Vagrant with either libvirt or VirtualBox provider.
