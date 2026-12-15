#!/usr/bin/env bats

@test "hello.sh greets the given name" {
  run scripts/hello.sh DevKit
  [[ $status -eq 0 ]]
  [[ $output == 'Hello, DevKit!' ]]
}
