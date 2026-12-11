<p align="center">
  <img src="media/banner.svg" width="100%" alt="platform-kit">
</p>

Small, boring building blocks for running services on Proxmox: one service per container, releases installed only after their checksum matches, and upgrades that reach one host at a time.

| Part | What it does |
|---|---|
| [`terraform/modules/lxc-service`](terraform/modules/lxc-service) | An unprivileged LXC container with fixed CPU, memory and disk limits, key-only SSH and a firewall that drops everything not listed. |
| [`ansible/roles/verified_release`](ansible/roles/verified_release) | Downloads a release archive, refuses to install it unless the sha256 matches, keeps the previous binary for rollback, installs a hardened systemd unit and waits for a health check. |
| [`ansible/playbooks/rollout.yml`](ansible/playbooks/rollout.yml) | Staged rollout: drain one host in haproxy, upgrade it, check it, put it back, then move to the next. A failed check stops the run. |
| [`ansible/playbooks/rollback.yml`](ansible/playbooks/rollback.yml) | Restores the previous binary on the hosts you choose. |

## How a rollout goes

```
rollout.yml, serial: 1

web-a   drain in haproxy → download → sha256 ok → install → restart → /health 200 → ready
web-b   drain in haproxy → download → sha256 ok → install → restart → /health 200 → ready

web-a   ... /health timeout → run stops, web-b keeps the old version
```

- The checksum is required. There is no "skip verification" switch.
- The binary being replaced is kept as `<name>.prev`, so a rollback is a copy and a restart, not a download.
- Hosts are drained, not cut: haproxy stops sending new requests and lets open ones finish.

## Containers with Terraform

The module uses the [bpg/proxmox](https://registry.terraform.io/providers/bpg/proxmox/latest) provider.

```hcl
module "api" {
  source = "github.com/lumarispro/platform-kit//terraform/modules/lxc-service"

  node_name        = "pve1"
  vm_id            = 230
  hostname         = "api"
  template_file_id = "local:vztmpl/ubuntu-24.04-standard_24.04-2_amd64.tar.zst"

  cores     = 4
  memory_mb = 4096
  disk_gb   = 32

  ipv4_cidr    = "10.10.0.30/24"
  ipv4_gateway = "10.10.0.1"

  ssh_public_keys = [file("~/.ssh/id_ed25519.pub")]
  admin_sources   = ["203.0.113.10"]

  firewall_rules = [
    { port = "8080", source = "10.10.0.5", comment = "http from load balancer" },
  ]
}
```

What you get:

- Unprivileged container, swap off by default, so a leaking service hits its limit instead of hiding in swap.
- No root password. SSH works only with the keys you pass, and only from `admin_sources`.
- Container firewall on with an inbound `DROP` policy. Only the ports in `firewall_rules` are open, each from the source you name.
- A newer OS template doesn't recreate a running container.

A full example with two web containers behind a load balancer is in [`terraform/examples/web-pair`](terraform/examples/web-pair).

## Releases with Ansible

```bash
cd ansible
cp inventory.example.ini inventory.ini
cp group_vars/app.yml.example group_vars/app.yml   # set the release and its sha256

ansible-playbook -i inventory.ini playbooks/rollout.yml
ansible-playbook -i inventory.ini playbooks/rollout.yml -e verified_release_version=1.9.0 -e verified_release_sha256=...
ansible-playbook -i inventory.ini playbooks/rollback.yml --limit web-b
```

Main variables of `verified_release`:

| Variable | Meaning |
|---|---|
| `verified_release_name` | Service name: binary, user and systemd unit. |
| `verified_release_version` | Version to install. |
| `verified_release_url` | Archive URL; may use `{{ verified_release_version }}`. |
| `verified_release_sha256` | Checksum from the project's published sums. Required. |
| `verified_release_binary_in_archive` | Path of the binary inside the archive. |
| `verified_release_args` | Command-line arguments for the service. |
| `verified_release_health_url` | URL that must answer 200 before the host goes back into rotation. |

For the haproxy drain, set `haproxy_backend` and `haproxy_socket`, and put the load balancers in the `lb` group. haproxy needs a stats socket with `level admin`.

## License

MIT
