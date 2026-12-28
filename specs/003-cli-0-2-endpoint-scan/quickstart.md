# Quickstart: validate the endpoint action

## Unit tests

```bash
bash tests/run.sh
shellcheck scripts/*.sh scripts/lib/*.sh tests/*.sh .github/scripts/*.sh
```

Expected: all pass, including the existing root action tests (SC-004).

## Root action with 0.2.0

In `test.yml`, run `uses: ./` with `lang: terraform` on a generated `.tf` file holding an
`aws_acm_certificate` with `key_algorithm = "RSA_2048"`. Expected: one finding or more, in that
file. The existing root cases pass.

## End to end (Ubuntu and Windows, in `test.yml`)

Start two TLS test servers on localhost: one that accepts no ML-KEM group, and one with a
certificate signed by a test CA created in the job. Both use `openssl s_server`; the first one with
`-groups X25519`, which must give `kx-classical-only` (high).

| Run | Expected |
|---|---|
| a targets file with one target | success; `findings` is 1 or more; `targets-measured` is 1 |
| `fail-on: high` | fails after the outputs are set |
| only a closed port | fails after the outputs are set; `targets-measured` is 0 |
| one reachable target and one closed port | success; `targets-total` is 2, `targets-measured` is 1 |
| the same with `strict: true` | fails |
| CA target with and without `ca-file` | measured both times; the summary counts a chain as not valid only without it |
| `timeout: 5` | fails before any connection |
| three steps with distinct names and `upload-artifacts: true` | three artifacts, distinct files |
| repeated `artifact-name` | the second upload fails |

After each run, the job summary holds no host name, address or certificate value. See
[contracts/action.md](contracts/action.md).
