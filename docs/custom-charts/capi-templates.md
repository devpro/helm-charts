# Cluster API Templates

This guide shows how to manage Kubernetes clusters with [Cluster API (CAPI)](https://cluster-api.sigs.k8s.io/).

> [!NOTE]
> Cluster API is a Kubernetes sub-project.
> It provides declarative APIs and tools to create, upgrade and operate several Kubernetes clusters.

## Repository

Add the **devpro** Helm repository:

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
```

## Usage

### Create a GKE (Google Kubernetes Engine) cluster

Initialize CAPI:

```bash
export GCP_B64ENCODED_CREDENTIALS=$(cat $GCLOUD_SERVICEACCOUNT_KEYSFILE | base64 | tr -d '\n')
export EXP_CAPG_GKE=true
clusterctl init --infrastructure gcp
```

Create the configuration file:

```bash
cat <<EOF > values_gke.yaml
name: gke-capi-$USER-demo
type: gke
googlecloud:
  project: $GCLOUD_PROJECT_ID
  region: $GCLOUD_REGION
  vpc: $GCLOUD_VPC
  zone: $GCLOUD_ZONE
  subnet:
    name: $GCLOUD_SUBNET
EOF
```

Create the cluster:

```bash
helm upgrade --install capi-gke-demo devpro/capi-templates -f values_gke.yaml --namespace demo --create-namespace
```

Watch the creation of the cluster:

```bash
kubectl get cluster -n demo
clusterctl describe cluster gke-capi-bthomas-demo -n demo
```

Delete the resources:

```bash
helm delete capi-gke-demo -n demo
while kubectl get cluster gke-capi-bthomas-demo -n demo &>/dev/null; do sleep 1; done
kubectl delete ns demo
```
