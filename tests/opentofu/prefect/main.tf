variable "scenario" {
  type = object({
    initial         = optional(bool, false)
    changed         = optional(bool, true)
    installed       = optional(list(string), ["prefect", "flows", "ml"])
    active_job      = optional(bool, false)
    server_failure  = optional(bool, false)
    pending         = optional(bool, false)
    expect_rotation = bool
    expect_restarts = list(string)
  })
}

resource "terraform_data" "exercise" {
  triggers_replace = var.scenario

  provisioner "local-exec" {
    working_dir = "${path.module}/../../.."
    command     = "uv run --frozen python tests/opentofu/prefect/rollout.py"
    environment = {
      SCENARIO = jsonencode(var.scenario)
    }
  }
}
