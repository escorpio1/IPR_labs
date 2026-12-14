#!/usr/bin/env bash
# publish.sh — упаковка и публикация артефакта с проверкой результата
# Использование: ./publish.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./publish.sh <версия>}"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"   # pro05: пароль только из окружения, в файле его нет
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"
ART_NAME="myapp-$VERSION.tar.gz"

# своя проверка: есть ли что паковать и совпадает ли версия в myapp/VERSION с аргументом,
# чтобы случайно не залить под номером 9.9.9 старый код
if [[ ! -f myapp/VERSION ]]; then
  echo "Ошибка: нет каталога myapp или файла myapp/VERSION" >&2
  exit 1
fi
if [[ "$(cat myapp/VERSION)" != "$VERSION" ]]; then
  echo "Ошибка: просили версию $VERSION, а в myapp/VERSION записано $(cat myapp/VERSION)" >&2
  exit 1
fi

# 1. упаковка каталога myapp (как в задании 6)
tar -czf "$ART_NAME" -C myapp .

# 2. Загружаем и запоминаем HTTP-код ответа
CODE=$(curl -s -u "admin:$PASSWORD" -o /dev/null -w "%{http_code}" \
  -T "$ART_NAME" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME")

# 3. успешная загрузка возвращает 201 Created
if [[ "$CODE" == "201" ]]; then
  echo "Опубликовано: $REPO/myapp/$VERSION/$ART_NAME"
else
  echo "Ошибка публикации: HTTP $CODE" >&2
  exit 1
fi

# бонус: скачиваю файл обратно и сверяю sha256 (задания 9-10)
LOCAL_SUM=$(shasum -a 256 "$ART_NAME" | cut -d' ' -f1)
curl -fsS -u "admin:$PASSWORD" -o "/tmp/check-$ART_NAME" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME"
REMOTE_SUM=$(shasum -a 256 "/tmp/check-$ART_NAME" | cut -d' ' -f1)
rm -f "/tmp/check-$ART_NAME"

if [[ "$LOCAL_SUM" == "$REMOTE_SUM" ]]; then
  echo "Проверка: скачал обратно, sha256 совпадает ($LOCAL_SUM)"
else
  echo "Ошибка: sha256 не совпадает, локально $LOCAL_SUM, в хранилище $REMOTE_SUM" >&2
  exit 1
fi
