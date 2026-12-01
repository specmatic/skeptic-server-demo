#!/bin/sh
set -eu
if [ ! -d config/.git ]; then
  git -C config init -b main
fi
cat > config/specmatic-linter.yaml <<'YAML'
profiles:
  default:
    rules:
      extends: [recommended]
YAML
git -C config add specmatic-linter.yaml
if ! git -C config diff --cached --quiet; then
  git -C config -c user.name='Lint Repro' -c user.email='lint-repro@example.test' -c commit.gpgsign=false commit -m 'Add lint config'
fi
