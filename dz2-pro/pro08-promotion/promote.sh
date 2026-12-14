#!/usr/bin/env bash
# promote.sh — переносит версию из dev в prod без пересборки и сверяет суммы
# Использование: ./promote.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./promote.sh <версия>}"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
ART_URL="http://localhost:8081/artifactory"
FILE="myapp-$VERSION.tar.gz"
REPO_PATH="myapp/$VERSION/$FILE"

# скачиваю ровно тот файл, который лежит в dev
curl -fsS -u "admin:$PASSWORD" -o promo.tar.gz "$ART_URL/myapp-dev-local/$REPO_PATH"

# и этот же файл кладу в prod, ничего не пересобирая
curl -fsS -u "admin:$PASSWORD" -T promo.tar.gz -o /dev/null "$ART_URL/myapp-prod-local/$REPO_PATH"

# sha256 из паспорта артефакта (как в задании 13)
sum_in() {
  curl -fsS -u "admin:$PASSWORD" "$ART_URL/api/storage/$1/$REPO_PATH" \
    | grep '"sha256"' | cut -d'"' -f4 | sort -u
}

DEV_SUM=$(sum_in myapp-dev-local)
PROD_SUM=$(sum_in myapp-prod-local)
LOCAL_SUM=$(shasum -a 256 promo.tar.gz | cut -d' ' -f1)

echo "dev:          $DEV_SUM"
echo "prod:         $PROD_SUM"
echo "promo.tar.gz: $LOCAL_SUM"

if [[ "$DEV_SUM" == "$PROD_SUM" && "$DEV_SUM" == "$LOCAL_SUM" ]]; then
  echo "Суммы совпали, в prod лежит тот же файл, что в dev"
else
  echo "Суммы разные, промоушн нечестный" >&2
  exit 1
fi
