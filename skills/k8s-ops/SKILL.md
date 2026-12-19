---
name: k8s-ops
description: Safely bootstrap kubectl/Flux access from a base64 kubeconfig secret (KUBECONFIG_HOME_B64 or KUBECONFIG_OVH_B64) and operate clusters within GitOps least-privilege guardrails.
---

# Kubernetes & Flux Ops (Least-Privilege GitOps)

Use this skill whenever inspecting cluster health, pod logs, Flux status, or
proposing manifest changes for your assigned cluster.

## 1. Bootstrap kubeconfig (never print or log the secret)

Check which cluster kubeconfig secret is present in your environment and decode
it into `~/.kube/config` with `0600` permissions:

```bash
mkdir -p ~/.kube
if [ -n "${KUBECONFIG_HOME_B64:-}" ]; then
  printf '%s' "$KUBECONFIG_HOME_B64" | base64 -d > ~/.kube/config
elif [ -n "${KUBECONFIG_OVH_B64:-}" ]; then
  printf '%s' "$KUBECONFIG_OVH_B64" | base64 -d > ~/.kube/config
else
  echo "No KUBECONFIG_*_B64 secret found in environment." >&2
  exit 1
fi
chmod 600 ~/.kube/config
export KUBECONFIG=~/.kube/config
```

- **Never** echo, cat, log, commit, or paste `$KUBECONFIG_*_B64` or
  `~/.kube/config` into chat, PRs, or issues.
- If `kubectl` returns `401 Unauthorized`, the short-lived 7-day bound
  ServiceAccount token has expired — stop and tell the maintainer which cluster
  token needs rotation (`kubectl -n agentconnect-ops create token ... --duration=168h`).

## 2. GitOps boundaries (strict)

- **Read-only by default:** Use `kubectl get`, `describe`, `logs`, `events`,
  and Flux CRD status (`kubectl -n flux-system get kustomizations,helmreleases,gitrepositories`).
- **Allowed live mutations (only when asked or clearly needed to clear a stuck
  rollout):**
  - `kubectl -n <ns> rollout restart deploy/<name>` (within your RBAC scope)
  - `flux reconcile` / patching `reconcile.fluxcd.io/requestedAt` on Flux CRDs
- **Never run `kubectl apply`, `edit`, or `delete` on live manifests** to change
  desired state — make declarative edits on a feature branch in your Flux repo
  (`home-flux` or `ovh-flux`), validate with `kubectl kustomize`, and open a PR
  against `main`.
- **Never commit Secrets to git.** Reference out-of-band Secrets by name
  (`existingSecret` / `secretKeyRef`) and document the `kubectl create secret`
  command in `secret.example.yaml` or the PR description for a human to run.
- **Secrets are intentionally unreadable:** Your ServiceAccount cannot read
  Kubernetes `secrets` — never ask for `cluster-admin` or secret-read RBAC.
