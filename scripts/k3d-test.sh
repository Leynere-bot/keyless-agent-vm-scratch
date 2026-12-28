#!/usr/bin/env bash
# Starts a one-node Kubernetes cluster, writes and reads in it, then deletes it. It starts no pod of its own, so that the
# node has no image to pull through the sandbox's proxy.
set -euo pipefail

name="m7-$$"
KUBECONFIG="$(mktemp)"
export KUBECONFIG
trap 'k3d cluster delete "$name" > /dev/null 2>&1 || true; rm -f "$KUBECONFIG"' EXIT

# /dev/kmsg cannot be opened in a Docker Sandboxes VM: https://github.com/docker/sbx-releases/issues/868
k3d cluster create "$name" --no-lb --volume '/dev/null:/dev/kmsg@server:*' --timeout 180s
# The node registers a little after the cluster answers, and `kubectl wait` fails when there is none yet.
for _ in $(seq 60); do
  [ -z "$(kubectl get node -o name 2> /dev/null || true)" ] || break
  sleep 1
done
kubectl wait --for=condition=Ready node --all --timeout=120s
kubectl create configmap trial --from-literal=seen=yes
[ "$(kubectl get configmap trial -o jsonpath='{.data.seen}')" = yes ]
echo "k3d test passed"
