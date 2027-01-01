#!/usr/bin/env bash
# В Actions скрипт передаётся через stdin в каталоге проекта на VPS.
set -euo pipefail

if [[ -z "${1:-}" ]]; then
  cd "$(dirname "$0")/.."
fi
git fetch origin refs/heads/main
target=$(git rev-parse FETCH_HEAD)
if [[ "${1:-$target}" != "$target" ]]; then
  echo "Версия отличается от текущего main. Выпуск остановлен." >&2
  exit 1
fi
[[ "$(git branch --show-current)" == main ]]
git diff --quiet HEAD --
git merge --ff-only "$target"
[[ "$(git rev-parse HEAD)" == "$target" ]]

docker compose --profile proxy up -d --build --wait --wait-timeout 120

# Ждём, пока сайт начнёт отвечать.
for i in $(seq 1 30); do
  if docker compose exec -T frontend wget -qO /dev/null http://127.0.0.1:3000/robots.txt; then
    echo "Деплой завершён"
    exit 0
  fi
  sleep 3
done
echo "Сайт не ответил после деплоя" >&2
docker compose ps
exit 1
