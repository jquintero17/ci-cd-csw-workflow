
###################################################
###   Policy to internet to web service         ###
###################################################
resource "secureworkload_policies" "internet2web" {
  depends_on         = [secureworkload_cluster.dbservice]
  workspace_id       = secureworkload_workspace.eks-container-app.id
  consumer_filter_id = data.secureworkload_filter.any.id
  provider_filter_id = secureworkload_cluster.webpod.id
  policy_action      = "ALLOW"
}

resource "secureworkload_port" "internet2web" {
  depends_on = [secureworkload_policies.internet2web]
  policy_id  = secureworkload_policies.internet2web.id
  start_port = 8080
  end_port   = 8080
  proto      = 6
}

###################################################
###   Policy to allow web to app                ###
###################################################
resource "secureworkload_policies" "web2app" {
  depends_on         = [secureworkload_port.internet2web]
  workspace_id       = secureworkload_workspace.eks-container-app.id
  consumer_filter_id = secureworkload_cluster.webpod.id
  provider_filter_id = secureworkload_cluster.appservice.id
  policy_action      = "ALLOW"
}
resource "secureworkload_port" "web2app" {
  depends_on = [secureworkload_policies.web2app]
  policy_id  = secureworkload_policies.web2app.id
  start_port = 3000
  end_port   = 3000
  proto      = 6
}

###################################################
###   Policy to allow app to database           ###
###################################################
resource "secureworkload_policies" "app2database" {
  depends_on         = [secureworkload_port.web2app]
  workspace_id       = secureworkload_workspace.eks-container-app.id
  consumer_filter_id = secureworkload_cluster.apppod.id
  provider_filter_id = secureworkload_cluster.dbservice.id
  policy_action      = "ALLOW"
}
resource "secureworkload_port" "app2database" {
  depends_on = [secureworkload_policies.app2database]
  policy_id  = secureworkload_policies.app2database.id
  start_port = 3306
  end_port   = 3306
  proto      = 6
}

###################################################
###   Policy to allow pods to outbound access   ###
###################################################
resource "secureworkload_policies" "pods2internet" {
  depends_on         = [secureworkload_port.app2database]
  workspace_id       = secureworkload_workspace.eks-container-app.id
  consumer_filter_id = data.secureworkload_scope.eks-app-scope.id
  provider_filter_id = data.secureworkload_filter.any.id
  policy_action      = "ALLOW"
}
resource "secureworkload_port" "pods2internettcp" {
  depends_on = [secureworkload_policies.pods2internet]
  policy_id  = secureworkload_policies.pods2internet.id
  start_port = 443
  end_port   = 443
  proto      = 6
}
resource "secureworkload_port" "pods2internetudp" {
  depends_on = [secureworkload_port.pods2internettcp]
  policy_id  = secureworkload_policies.pods2internet.id
  start_port = 53
  end_port   = 53
  proto      = 17
}


##################################################################
# Enable enforcement on eks-container-app
##################################################################
resource "secureworkload_enforce" "enforced" {
  depends_on   = [secureworkload_port.pods2internetudp]
  workspace_id = secureworkload_workspace.eks-container-app.id
}
