# Command Guide

Follow the commands in this guide in order to recreate the "regular vCluster" setup from the blogpost. 
All commands assume you are in the `/vcluster` directory.

### Starting minikube and creating namespaces

Begin by starting minikube, using `minikube start`

Afterwards, you need to create the 3 required namespaces:

```bash
kubectl create namespace monitoring
kubectl create namespace shop1
kubectl create namespace shop2
```

### Installing the kube-prometheus-stack in the host cluster

Lets proceed with installing the monitoring components in the host cluster:

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  -f prometheus-values.yaml
```

### Create Vclusters

Afterwards we need to create our two vclusters

```bash
helm repo add loft-sh https://charts.loft.sh
helm repo update

helm upgrade --install shop1 loft-sh/vcluster \
  --namespace shop1 \
  --version 0.30.0

helm upgrade --install shop2 loft-sh/vcluster \
  --namespace shop2 \
  --version 0.30.0
```

Now save the kubeconfigs for the vclusters locally, such that we dont need to switch between clusters everytime:

```bash
vcluster connect shop1 --namespace shop1 --print > ./shop1-kubeconfig.yaml
```

```bash
vcluster connect shop2 --namespace shop2 --print > ./shop2-kubeconfig.yaml
```


### Build and load docker images

**Note:** This step is only required if you are on an arm machine. Otherwise you can install the onlineboutique application directly via Helm into the 2 vclusters.

```bash
docker build -t checkoutservice:local ./microservices-demo/src/checkoutservice
docker build -t frontend:local ./microservices-demo/src/frontend
docker build -t productcatalog:local ./microservices-demo/src/productcatalogservice
docker build -t shippingservice:local ./microservices-demo/src/shippingservice
````
```bash
set -e
docker save checkoutservice:local | (eval $(minikube docker-env) && docker load)
docker save frontend:local     | (eval $(minikube docker-env) && docker load)
docker save productcatalog:local | (eval $(minikube docker-env) && docker load)
docker save shippingservice:local | (eval $(minikube docker-env) && docker load)
```

### Install Demo applications 

Install it in the first vcluster:

```bash
helm upgrade --install onlineboutique ./microservices-demo/helm-chart/ \
  --namespace onlineboutique \
  --create-namespace \
  -f ./microservices-demo/helm-chart/values.yaml \
  --kubeconfig ./shop1-kubeconfig.yaml
```

Install it in the second vcluster:

```bash
helm upgrade --install onlineboutique ./microservices-demo/helm-chart/ \
  --namespace onlineboutique \
  --create-namespace \
  -f ./microservices-demo/helm-chart/values.yaml \
  --kubeconfig ./shop2-kubeconfig.yaml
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
   - Shop1: `dashboard-shop1.json`
   - Shop2: `dashboard-shop2.json`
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


