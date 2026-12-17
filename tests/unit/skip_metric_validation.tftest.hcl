# A metric that has never been reported cannot be validated: Azure answers
# 400 "Couldn't find a metric named ..." and names skipMetricValidation as the
# remedy. An alert on an application's own metric is created before the
# application has ever run, so the rule has to be creatable without it.
mock_provider "azurerm" {}
mock_provider "standesamt" {}
mock_provider "modtm" {}
mock_provider "random" {}

run "setup" {
  module {
    source = "./tests/unit/setup"
  }

  providers = {
    azurerm = azurerm
    modtm   = modtm
    random  = random
  }
}

variables {
  scopes              = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Insights/components/appi-test"]
  location            = "westeurope"
  resource_group_name = "rg-monitoring-test"
  environment         = "test"
  convention          = "passthrough"
  apply_default_rules = false

  custom_metric_alerts = {
    not_emitted_yet = {
      name                   = "runtime-failure"
      severity               = 1
      metric_namespace       = "azure.applicationinsights"
      target_resource_type   = "Microsoft.Insights/components"
      skip_metric_validation = true
      alert_criterias = [{
        metric_name = "component Failures"
        operator    = "GreaterThan"
        aggregation = "Total"
        threshold   = 0
      }]
    }
    platform_metric = {
      name                 = "requests-failed"
      severity             = 2
      metric_namespace     = "Microsoft.Insights/components"
      target_resource_type = "Microsoft.Insights/components"
      alert_criterias = [{
        metric_name = "requests/failed"
        operator    = "GreaterThan"
        aggregation = "Total"
        threshold   = 10
      }]
    }
  }
}

run "the_flag_reaches_the_criteria_and_defaults_to_false" {
  command = plan

  variables {
    naming_configuration = run.setup.naming_configuration
  }

  assert {
    condition     = one(azurerm_monitor_metric_alert.this["not_emitted_yet"].criteria).skip_metric_validation == true
    error_message = "an alert on a metric that has not been reported yet must skip validation"
  }

  assert {
    condition     = one(azurerm_monitor_metric_alert.this["platform_metric"].criteria).skip_metric_validation == false
    error_message = "validation stays on where nothing asked for it: it catches a misspelled metric"
  }
}
