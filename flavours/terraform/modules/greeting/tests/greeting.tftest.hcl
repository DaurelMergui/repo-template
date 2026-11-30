# Runs with `terraform test`. No cloud account or credentials are needed.

run "greeting_contains_name" {
  command = apply

  variables {
    name  = "demo"
    words = 2
  }

  assert {
    condition     = startswith(output.greeting, "hello-demo-")
    error_message = "greeting should start with hello-<name>-"
  }

  assert {
    condition     = length(split("-", output.greeting)) == 4
    error_message = "greeting should be hello, the name and two random words"
  }
}

run "rejects_bad_name" {
  command = plan

  variables {
    name = "Not Valid!"
  }

  expect_failures = [var.name]
}
