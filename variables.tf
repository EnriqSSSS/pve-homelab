variable "proxmox_api_token" {
  type      = string
  sensitive = true
}

variable "proxmox_endpoint" {
  type    = string
}

variable "node_name" {
  type    = string
  default = "pve"
}

variable "bridge" {
  type    = string
  default = "vmbr0"
}
