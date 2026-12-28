# pve-homelab

Automação de deploy para um laboratório de testes no Proxmox VE usando **Terraform** (ciclo de vida de VMs e LXCs) e **Ansible** (configuração pós-provisionamento). No momento, apenas a estrutura do Terraform está presente; a camada do Ansible será adicionada em seguida.

## Pré-requisitos

1. **Terraform** instalado na máquina (sem setup Docker por enquanto): [guia oficial de instalação](https://developer.hashicorp.com/terraform/install).
2. **Acesso ao Proxmox VE** com permissões para criar usuário, role, ACL e token de API.

## Configuração do API Token no Proxmox

```bash
pveum user add terraform@pve

pveum role add Terraform -privs "Realm.AllocateUser, VM.PowerMgmt, VM.GuestAgent.Unrestricted, Sys.Console, Sys.Audit, Sys.AccessNetwork, VM.Config.Cloudinit, VM.Replicate, Pool.Allocate, SDN.Audit, Realm.Allocate, SDN.Use, Mapping.Modify, VM.Config.Memory, VM.GuestAgent.FileSystemMgmt, VM.Allocate, SDN.Allocate, VM.Console, VM.Clone, VM.Backup, Datastore.AllocateTemplate, VM.Snapshot, VM.Config.Network, Sys.Incoming, Sys.Modify, VM.Snapshot.Rollback, VM.Config.Disk, Datastore.Allocate, VM.Config.CPU, VM.Config.CDROM, Group.Allocate, Datastore.Audit, VM.Migrate, VM.GuestAgent.FileWrite, Mapping.Use, Datastore.AllocateSpace, Sys.Syslog, VM.Config.Options, Pool.Audit, User.Modify, VM.Config.HWType, VM.Audit, Sys.PowerMgmt, VM.GuestAgent.Audit, Mapping.Audit, VM.GuestAgent.FileRead, Permissions.Modify"

pveum aclmod / -user terraform@pve -role Terraform

pveum user token add terraform@pve provider --privsep=0

```

## Como usar

```bash
cd Terraform
cp example.tfvars terraform.tfvars
# Edite terraform.tfvars

terraform init
terraform validate
terraform plan
terraform apply

```
![Showcase](./showcase.gif)
