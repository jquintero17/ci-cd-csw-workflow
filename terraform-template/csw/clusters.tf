
data "secureworkload_scope" "eks-app-scope" {
  exact_name = "CSW-TME:ACME:AWS:netsec-project:production-vpcs:eks-cluster-demo:eks-container-app"
}
data "secureworkload_filter" "any" {
  name = "Any-IPV4"
}
# data "secureworkload_filter" "eks-node-pool" {
#   name = "eks-node-pool"
# }

resource "secureworkload_workspace" "eks-container-app" {
  app_scope_id = data.secureworkload_scope.eks-app-scope.id
  name         = "eks-container-app"
  description  = "Demo description for workspace"
}

##################################################################
# Workspace cluster creation
################################################################## 

resource "secureworkload_cluster" "webpod" {
  depends_on   = [secureworkload_workspace.eks-container-app]
  workspace_id = secureworkload_workspace.eks-container-app.id
  name         = "web-pods"
  description  = "Testing feature"
  approved     = false
  query        = <<EOF
                {
                 "type":"contains",
                 "field": "user_orchestrator_system/pod_name",
                 "value": "webpod"
                 }
            EOF
}

resource "secureworkload_cluster" "webservice" {
  depends_on   = [secureworkload_cluster.webpod]
  workspace_id = secureworkload_workspace.eks-container-app.id
  name         = "web-service"
  description  = "Testing feature"
  approved     = false
  query        = <<EOF
                {
                 "type":"contains",
                 "field": "user_orchestrator_system/service_name",
                 "value": "web-lb-service"
                 }
            EOF
}

resource "secureworkload_cluster" "apppod" {
  depends_on   = [secureworkload_cluster.webservice]
  workspace_id = secureworkload_workspace.eks-container-app.id
  name         = "app-pods"
  description  = "Testing feature"
  approved     = false
  query        = <<EOF
                {
                 "type":"contains",
                 "field": "user_orchestrator_system/pod_name",
                 "value": "coreapp"
                 }
            EOF
}

resource "secureworkload_cluster" "appservice" {
  depends_on   = [secureworkload_cluster.apppod]
  workspace_id = secureworkload_workspace.eks-container-app.id
  name         = "app-service"
  description  = "Testing feature"
  approved     = false
  query        = <<EOF
                {
                 "type":"contains",
                 "field": "user_orchestrator_system/service_name",
                 "value": "app"
                 }
            EOF
}

resource "secureworkload_cluster" "dbpod" {
  depends_on   = [secureworkload_cluster.appservice]
  workspace_id = secureworkload_workspace.eks-container-app.id
  name         = "db-pods"
  description  = "Testing feature"
  approved     = false
  query        = <<EOF
                {
                 "type":"contains",
                 "field": "user_orchestrator_system/pod_name",
                 "value": "mysql"
                 }
            EOF
}

resource "secureworkload_cluster" "dbservice" {
  depends_on   = [secureworkload_cluster.dbpod]
  workspace_id = secureworkload_workspace.eks-container-app.id
  name         = "db-service"
  description  = "Testing feature"
  approved     = false
  query        = <<EOF
                {
                 "type":"contains",
                 "field": "user_orchestrator_system/service_name",
                 "value": "db"
                 }
            EOF
}
