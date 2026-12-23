run "initial_install_without_modules" {
  module {
    source = "./../../tests/opentofu/prefect"
  }

  variables {
    scenario = {
      initial         = true
      installed       = []
      expect_rotation = true
      expect_restarts = []
    }
  }
}

run "unchanged_password" {
  module {
    source = "./../../tests/opentofu/prefect"
  }

  variables {
    scenario = {
      changed         = false
      expect_rotation = false
      expect_restarts = []
    }
  }
}

run "disabled_modules" {
  module {
    source = "./../../tests/opentofu/prefect"
  }

  variables {
    scenario = {
      installed       = []
      expect_rotation = true
      expect_restarts = []
    }
  }
}

run "active_job_blocks_rotation" {
  module {
    source = "./../../tests/opentofu/prefect"
  }

  variables {
    scenario = {
      active_job      = true
      expect_rotation = false
      expect_restarts = []
    }
  }
}

run "only_enabled_workers_restart" {
  module {
    source = "./../../tests/opentofu/prefect"
  }

  variables {
    scenario = {
      installed       = ["prefect", "ml"]
      expect_rotation = true
      expect_restarts = ["prefect", "ml"]
    }
  }
}

run "failed_server_restart_leaves_workers_alone" {
  module {
    source = "./../../tests/opentofu/prefect"
  }

  variables {
    scenario = {
      server_failure  = true
      expect_rotation = true
      expect_restarts = ["prefect"]
    }
  }
}

run "retry_interrupted_rollout" {
  module {
    source = "./../../tests/opentofu/prefect"
  }

  variables {
    scenario = {
      changed         = false
      pending         = true
      expect_rotation = false
      expect_restarts = ["prefect", "flows", "ml"]
    }
  }
}
