#!/usr/bin/env bash
source <(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/build.func)
# Copyright (c) 2025 community-scripts
# Modified by Hexios for ESS-Helm deployment
# License: MIT
# Source: https://github.com/element-hq/ess-helm

APP="Element Server Suite (ESS-Helm)"
var_tags="${var_tags:-matrix,chat}"
var_cpu="${var_cpu:-4}"
var_ram="${var_ram:-8192}"
var_disk="${var_disk:-40}"
var_os="${var_os:-debian}"
var_version="${var_version:-12}"
var_unprivileged="${var_unprivileged:-0}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  msg_warn "ESS-Helm updates should be done via Helm chart upgrades inside the container:"
  echo -e "${BL}helm repo update && helm upgrade --install ess oci://ghcr.io/element-hq/ess-helm/matrix-stack -n ess -f values.yaml${CL}"
  exit 0
}

start
build_container
description

msg_info "Installing prerequisites..."
$STD apt-get update
$STD apt-get install -y curl bash ca-certificates apt-transport-https gnupg lsb-release jq
msg_ok "Base dependencies installed."

msg_info "Installing k3s (lightweight Kubernetes)..."
curl -sfL https://get.k3s.io | sh -
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
echo 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml' >> /root/.bashrc
msg_ok "k3s installed and configured."

msg_info "Installing Helm..."
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
msg_ok "Helm installed."

msg_info "Preparing ESS namespace..."
kubectl create namespace ess || true
msg_ok "Namespace ready."

msg_info "Creating sample configuration..."
mkdir -p /root/ess-config
cat <<EOF >/root/ess-config/hostnames.yaml
matrix:
  domain: "matrix.local"
  public_baseurl: "https://matrix.local"
  mas:
    domain: "auth.matrix.local"
element:
  domain: "chat.matrix.local"
EOF
msg_ok "Sample hostnames.yaml created at /root/ess-config/."

msg_info "Deploying Element Server Suite (ESS-Helm)..."
helm upgrade --install ess oci://ghcr.io/element-hq/ess-helm/matrix-stack \
  -n ess \
  -f /root/ess-config/hostnames.yaml \
  --wait

msg_ok "ESS-Helm deployed successfully."

msg_info "Cluster summary:"
kubectl get pods -n ess
kubectl get svc -n ess

msg_ok "Completed Successfully!"
echo -e "${CREATING}${GN}${APP} setup finished!${CL}"
echo -e "${INFO}${YW} Once DNS points to this container, access via:${CL}"
echo -e "${TAB}${BGN}https://chat.matrix.local${CL}"
echo -e "${INFO} Use kubectl or Helm to manage upgrades and pods."
