# homelab-gitops

GitOps repository for my Talos Kubernetes homelab, managed with Argo CD.

## Repository structure

- `terraform/` – Talos cluster provisioning with Terraform (IPs and secrets are gitignored).
- `clusters/` – Argo CD app-of-apps per cluster (currently `staging`): `root.yaml` plus one `Application` per component in `clusters/staging/apps/`.
- `apps/` – Application manifests (e.g. Linkding, Mealie) with base and environment overlays.
- `infrastructure/` – Shared platform services: Argo CD itself, storage, networking and Cloudflare Tunnel.
- `monitoring/` – kube-prometheus-stack (Prometheus, Alertmanager, Grafana) plus cluster-specific configuration.

## Cluster provisioning

The Talos cluster is provisioned using Terraform. Sensitive files (IPs, state, configs) are gitignored.

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars  # Fill in your IPs
make init
make apply
make export-configs
```

## GitOps with Argo CD

Argo CD watches `main` and syncs every `Application` in `clusters/staging/apps` (automated, prune + self-heal).
Sync waves replace Flux's `dependsOn`: Argo CD (`-1`), then infrastructure / networking / storage /
metrics-server / monitoring namespace (`0`), then kube-prometheus-stack and the apps (`1`).

Helm charts (csi-driver-nfs, metrics-server, kube-prometheus-stack) are Argo CD `Application`s with a chart
source; chart versions and values live in `clusters/staging/apps/*.yaml`.

### Secrets (SOPS + KSOPS)

Secrets stay SOPS-encrypted with age (see the `.sops.yaml` files). Each encrypted file is referenced by a
`secret-generator.yaml` (KSOPS) instead of being listed under `resources`; the Argo CD repo-server decrypts
them at render time with the age key from the `sops-age` Secret in the `argocd` namespace.

```bash
# edit a secret (needs the age private key locally)
sops apps/staging/n8n/n8n-secrets.sops.yaml
# render a path exactly like Argo CD does
kustomize build --enable-alpha-plugins --enable-exec apps/staging
```

### Bootstrap (new cluster)

```bash
kubectl create namespace argocd
kubectl -n argocd create secret generic sops-age --from-file=age.agekey=/path/to/age.agekey
kubectl apply --server-side -k infrastructure/argocd
kubectl apply -f clusters/staging/root.yaml
```

UI: https://argocd.homekube.dev (Cloudflare tunnel; needs a proxied CNAME `argocd` → `<tunnel-id>.cfargotunnel.com`),
user `admin`, initial password (change it after the first login):
`kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d`.

## Tech stack & focus

- Talos Linux, Kubernetes, Argo CD, Kustomize, Helm
- Terraform for cluster provisioning
- GitOps-driven deployments and upgrades (incl. Renovate)
- SOPS-encrypted secrets (KSOPS) and Cloudflare-backed ingress
- Goal: treat the homelab as production-like IaC to practice cloud-native platform engineering.
