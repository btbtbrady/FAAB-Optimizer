# ---------------------------------------------------------------------------
# Naming
# ---------------------------------------------------------------------------

# A random suffix keeps globally unique names (web app, storage, databases)
# from colliding with other students. Each workspace has its own state, so
# dev and prod get different suffixes.
resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

locals {
  name   = "${var.project}-${var.environment}"
  suffix = random_string.suffix.result

  tags = {
    project     = var.project
    environment = var.environment
    managed_by  = "terraform"
  }
}

# ---------------------------------------------------------------------------
# Resource group (rg)
# ---------------------------------------------------------------------------

resource "azurerm_resource_group" "rg" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags

  lifecycle {
    precondition {
      condition     = terraform.workspace == var.environment
      error_message = "Workspace and environment do not match. Run 'terraform workspace select ${var.environment}' or use the matching .tfvars file."
    }
  }
}

# ---------------------------------------------------------------------------
# Monitoring: Log Analytics workspace (law) + Application Insights (appi)
# ---------------------------------------------------------------------------

resource "azurerm_log_analytics_workspace" "law" {
  name                = "law-${local.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days
  tags                = local.tags
}

resource "azurerm_application_insights" "appi" {
  name                = "appi-${local.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  workspace_id        = azurerm_log_analytics_workspace.law.id
  application_type    = "web"
  tags                = local.tags
}

# ---------------------------------------------------------------------------
# App Service plan (asp) + web app
# ---------------------------------------------------------------------------

resource "azurerm_service_plan" "asp" {
  name                = "asp-${local.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  os_type             = "Linux"
  sku_name            = var.app_service_sku
  tags                = local.tags
}

resource "azurerm_linux_web_app" "app" {
  name                = "app-${local.name}-${local.suffix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  service_plan_id     = azurerm_service_plan.asp.id
  https_only          = true
  tags                = local.tags

  site_config {
    # The free tier (F1) does not support Always On.
    always_on = var.app_service_sku != "F1"

    # Configured for Python 3.11 to run FAAB_app.py instead of Node.js
    application_stack {
      python_version = "3.11"
    }

    # Launches Streamlit on port 8000 (Azure App Service's default Linux web port)
    app_command_line = "python -m streamlit run FAAB_app.py --server.port 8000 --server.address 0.0.0.0"
  }

  app_settings = {
    APPLICATIONINSIGHTS_CONNECTION_STRING = azurerm_application_insights.appi.connection_string
    ENVIRONMENT                           = var.environment
    SCM_DO_BUILD_DURING_DEPLOYMENT        = "true" # Installs requirements.txt on deploy
  }

  # Only added when the matching database is enabled.
  dynamic "connection_string" {
    for_each = var.enable_sql ? [1] : []
    content {
      name  = "SqlDb"
      type  = "SQLAzure"
      value = "Server=tcp:${azurerm_mssql_server.sql[0].fully_qualified_domain_name},1433;Database=${azurerm_mssql_database.sqldb[0].name};User ID=${azurerm_mssql_server.sql[0].administrator_login};Password=${random_password.sql[0].result};Encrypt=true;"
    }
  }

  dynamic "connection_string" {
    for_each = var.enable_postgres ? [1] : []
    content {
      name  = "PostgresDb"
      type  = "PostgreSQL"
      value = "Host=${azurerm_postgresql_flexible_server.psql[0].fqdn};Database=${azurerm_postgresql_flexible_server_database.psqldb[0].name};Username=${azurerm_postgresql_flexible_server.psql[0].administrator_login};Password=${random_password.psql[0].result};SslMode=Require"
    }
  }
}

# ---------------------------------------------------------------------------
# Storage account (st)
# ---------------------------------------------------------------------------

# Storage account names: 3-24 characters, lowercase letters and numbers only,
# globally unique. No hyphens allowed.
resource "azurerm_storage_account" "st" {
  name                            = "st${var.project}${var.environment}${local.suffix}"
  location                        = azurerm_resource_group.rg.location
  resource_group_name             = azurerm_resource_group.rg.name
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

# ---------------------------------------------------------------------------
# OPTIONAL: Azure SQL (sql + sqldb). Turn on with enable_sql = true.
# ---------------------------------------------------------------------------

resource "random_password" "sql" {
  count   = var.enable_sql ? 1 : 0
  length  = 24
  special = true
}

resource "azurerm_mssql_server" "sql" {
  count                        =
