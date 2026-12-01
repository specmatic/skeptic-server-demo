# Interactive lint-server SIGTERM reproduction

This starts the local `specmatic/enterprise-snapshots:1.30.1` image with a valid local config/spec source and a small Nginx Insights stub. It returns 503 for report submissions and `DOWN` from `/actuator/health`, so one lint report remains queued without a retry loop.

## Terminal 1: start the fixtures and attached server

From this directory:

```sh
./prepare.sh
docker compose up -d mocks
docker compose up lint-server
```

Leave the last command attached. Its output is the live lint-server log.

## Check shutdown without submitting a lint request

Start the stack as above and leave Terminal 1 attached. Do not submit a lint
request. In Terminal 2, send SIGTERM directly to the lint-server container:

```sh
docker compose kill --signal=SIGTERM lint-server
```

With an empty queue, expect `server.stopping`, an Insights shutdown summary with
`outcome: "drained"` and `reportCount: 0`, then `server.stopped`. This isolates
the lifecycle logs from report publishing. Compose Ctrl-C stops the attached
stack; use the direct SIGTERM command when you want to exercise that signal
explicitly.

## Terminal 2: submit one valid lint request

```sh
curl -i -X POST http://localhost:8000/skeptic/lint/reports \
  -H 'Content-Type: application/json' \
  -H 'X-Request-Id: 11111111-1111-4111-8111-111111111111' \
  --data-binary @- <<'JSON'
{
  "config": {
    "git": {
      "url": "https://github.com/specmatic/central-linter-config.git",
      "branch": "main"
    }
  },
  "repository": {
    "id": "sigterm-repro",
    "name": "SIGTERM repro",
    "url": "https://example.test/repo",
    "branch": "main",
    "specifications": [
      {
        "id": "orders-api",
        "path": "orders.yaml",
        "profile": "default",
        "downloadUrl": "http://spec-source:9003/orders.yaml"
      }
    ]
  },
  "ci": {
    "buildId": "sigterm-repro"
  }
}
JSON
```

Expect HTTP 200. Confirm a 503 publish/retry or blocked event in Terminal 1.
Then press Ctrl-C there to stop the attached Compose stack; inspect whether the
shutdown lifecycle and final Insights summary are logged.

The server's configured SIGTERM drain defaults to 15 seconds. Compose's Ctrl-C stops the attached service and forwards shutdown to its container. To clean up the fixture container afterward, run `docker compose down -v --remove-orphans`.

If port 8000 or 9003 is occupied, stop the conflicting service before starting the fixture.
