#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
vm_ip=$(terraform output -raw vm_public_ip)
domain=$(terraform output -raw nextcloud_domain)

printf '[nextcloud]\n%s ansible_user=ubuntu nextcloud_domain=%s\n' \
  "$vm_ip" "$domain" > inventory.ini
