# Command Guide

Follow the commands in this guide in order to recreate the private node setup from the blogpost. 
All commands assume you are in the `/private nodes` directory.

### Creating Infrastructure

The aws-cli needs to be authenticated with a valid session.
Afterwards replace the variables in `variables.tf` with your values for the subnets, your IP-address and the vpc in which the resources will be deployed. The 3 subnets need to be able to communicate with each other and have internet access.

After that run `terraform init` to initialize the project and afterwards `terraform apply` to create the infrastructure.

### Log into vcluster platform:

Once you have created the Kubernetes Cluster on AWS, the vclusters will be created. Therefore we need to authenticate with vcluster platform.

```bash
vcluster platform login <hostname>
```

### Configure vcluster 1:

We need to start by configuring the two virtual clusters and assigning 2 of the 3 nodes in our Kubernetes cluster to them as private nodes. Lets begin with the **vcluster shop-1**.

```bash
kubectl create namespace shop1
```

```bash
vcluster platform create vcluster shop1 -n shop1 --project <project_name> -f shop1-values.yaml
```

```bash
vcluster token create --expires=24h
```

Pick one of the EC2 instances that are used as nodes and ssm into it.

```bash
aws ssm start-session --target instance-id
```

```bash
sudo sh -c 'curl -fsSLk "<**URL from the vcluster token create command**>" | sh -s -- --force-join'
```

After that is done switch your kubernetes context back to the host cluster

### Configure vcluster 2:

Now the same steps will be repeated for the second vcluster. for the ssm command, pick another node.

```bash
kubectl create namespace shop2
```

```bash
vcluster platform create vcluster shop2 -n shop2 --project <project_name> -f shop2-values.yaml
```

```bash
vcluster token create --expires=24h
```

```bash
aws ssm start-session --target instance-id
```

```bash
sudo sh -c 'curl -fsSLk "<**URL from the vcluster token create command**>" | sh -s -- --force-join'
```

After that is done switch your kubernetes context back to the host cluster

### Creating the kube-prometheus-stack in the host cluster:

```bash
kubectl create namespace monitoring 
```

After a namespace for the kube-prometheus-stack was created, lets install it with a custom values.yaml.
This configures prometheus to be exposed as an internal load balancer, such that prometheus from the vclusters can send metrics to it.

```bash
helm install prometheus prometheus-community/kube-prometheus-stack -f prometheus-host.yaml -n monitoring
```

After that you need to extract the hostname of the AWS NLB that was created and put it in the [prometheus-vcluster.yaml file](./private%20nodes/prometheus-vcluster.yaml) such that the Prometheus servers in the vclusters forward metrics to the one in the host cluster.

### Install deployments in shop1:

Now we need to install our demo application, as well as prometheus in the first vcluster. Begin by switching the context back to vcluster shop1.

```bash
kubectl create namespace monitoring-shop1
```

```bash
kubectl apply -f rbac.yaml
```

```bash
helm install prometheus prometheus-community/prometheus -f prometheus-vcluster.yaml -n monitoring-shop1
```

```bash
kubectl create namespace onlineboutique-shop1
```

```bash
helm install onlineboutique ./microservices-demo/helm-chart --namespace onlineboutique-shop1
```

### Install deployments in shop2:

The same thing will be done for vcluster shop2. Make sure you switch the context to the vcluster.

```bash
kubectl create namespace monitoring-shop2
```

```bash
kubectl apply -f rbac.yaml
```

```bash
helm install prometheus prometheus-community/prometheus -f prometheus-vcluster.yaml -n monitoring-shop2
```

```bash
kubectl create namespace onlineboutique-shop2
```

```bash
helm install onlineboutique ./microservices-demo/helm-chart --namespace onlineboutique-shop2
```

### Configuring Grafana

Congratulations, you now have successfully created all components. To make sure we have a seperated monitoring, Grafana needs to be configured. There exist two dashboards under `./grafana/dashboards`, one for shop1 and one for shop2. 

---

## 1. Create Folders in Grafana

Each shop will have its own folder to keep dashboards organized:

1. Log in to Grafana.
2. Go to **Dashboards → Manage → New Folder**.
3. Create a folder for **Shop1 vCluster**:
   - **Title:** `shop1-vcluster`
4. Create a folder for **Shop2 vCluster**:
   - **Title:** `shop2-vcluster`

---

## 2. Import Dashboards

Each folder will contain its own vCluster dashboard:

1. Go to the folder you created for the shop.
2. Click **Import Dashboard → Upload JSON file**.
3. Select the corresponding dashboard JSON:
   - Shop1: `shop1-dashboard.json`
   - Shop2: `shop2-dashboard.json`
4. Click **Import**.
5. The dashboards will now show various metrics per vCluster.

---

## 3. Create Users

For each shop, create a Grafana user with **View-only** access:

1. Go to **Configuration → Users → New User**.
2. Create a user for Shop1:
   - **Name:** `shop1`
   - **Login:** `shop1`
   - **Email:** `shop1-viewer@example.com`
   - **Password:** `shop1`
   - **Role:** Viewer
3. Create a user for Shop2:
   - **Name:** `shop2`
   - **Login:** `shop2`
   - **Email:** `shop2-viewer@example.com`
   - **Password:** `shop2`
   - **Role:** Viewer

---

## 4. Set Folder Permissions

Restrict each shop’s users to only see their respective dashboards:

1. Go to **Dashboards → Manage → Folder → Permissions**.
2. For **Shop1 vCluster folder**:
   - Add user `shop1`
   - Permission: `View`
3. For **Shop2 vCluster folder**:
   - Add user `shop2`
   - Permission: `View`

---

## 5. Verify

- Log in as `shop1` and ensure you only see Shop1 dashboards.
- Log in as `shop2` and ensure you only see Shop2 dashboards.
