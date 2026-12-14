# Отчёт по лабораторной: JFrog Artifactory (дз1, задания 1-15)

Краснослободцев Егор

Репозиторий: https://github.com/escorpio1/IPR_labs

Делал всё у себя на Mac (Apple Silicon) в Docker Desktop. Полный вывод команд по каждому заданию сохранял через `tee` в папку `outputs/`, скрины интерфейса лежат в `screenshots/`. Ниже самое главное из них.

Пароль админа в скрипты не вписывал, чтобы он не уехал на гитхаб. Перед работой делаю `export ART_PASS='...'`, а в `upload.sh`, `info.sh` и `checked-upload.sh` стоит `PASSWORD="$ART_PASS"`.

## Задание 1. Запуск стенда

Перед запуском добавил в `docker-compose.yml` одну строку:

```yaml
      JF_JFBUS_ENABLED: "false"       # без этого свежий образ не стартует, jfbus не поднимается
```

Это я уже ловил на прошлой лабе: в последних версиях Artifactory роутер ждёт сервис `jfbus`, который в одном контейнере не запускается, и UI вечно отдаёт 503. С этой строкой стенд поднялся с первого раза.

```
$ docker compose ps
NAME                   IMAGE                                                   STATUS
artifactory            releases-docker.jfrog.io/jfrog/artifactory-oss:latest   Up 30 seconds (health: starting)
artifactory-postgres   postgres:16-alpine                                      Up 37 seconds (healthy)
```

Полный вывод: `outputs/task01.txt`. Artifactory узнаёт про базу через переменные `JF_SHARED_DATABASE_*`, там указан адрес `postgres:5432`, логин и пароль.

## Задание 2. Ожидание готовности

Сначала curl ничего не получал (`000`), потом пару минут шёл `503`, сервис уже слушал порт, но ещё грузился. В логе было видно, что роутер ждёт сервис интерфейса `jffe`, он поднялся последним. После этого:

```
$ curl -s -o /dev/null -w "health: %{http_code}\n" http://localhost:8082/router/api/v1/system/health
health: 200
$ curl -s -o /dev/null -w "ui: %{http_code}\n" http://localhost:8082/ui/
ui: 200
```

В JSON все сервисы (`jfrt`, `jfac`, `jfmd`, `jffe`, `jfob`, `jfcfg`, `jfevt`, `jftpl`) в состоянии `HEALTHY`. Весь ответ в `outputs/task02.txt`.

## Задание 3. Вход и смена пароля

Зашёл под `admin` / `password`, мастер сразу попросил новый пароль, остальное пропустил.

![](screenshots/task03.png)

## Задание 4. Репозиторий в интерфейсе

Создал local-репозиторий типа Generic `myapp-local`. В списке рядом с ним `example-repo-local` из коробки и служебный `artifactory-build-info`.

![](screenshots/task04.png)

## Задание 5. Список репозиториев через API

```
$ curl -s -u admin:$ART_PASS http://localhost:8081/artifactory/api/repositories
[ {
  "key" : "example-repo-local",
  "description" : "Example artifactory repository",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/example-repo-local",
  "packageType" : "Generic"
}, {
  "key" : "myapp-local",
  "description" : "",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/myapp-local",
  "packageType" : "Generic"
} ]
```

Попробовал и шаг 3, создать репозиторий через API. Получил 400 `This REST API is available only in Artifactory Pro`, то есть в бесплатной версии репозитории создаются только мышкой (`outputs/task05-step3.txt`).

## Задание 6. Приложение и архив

```
$ tar -tzf myapp-1.0.0.tar.gz
./
./VERSION
./main.py
```

Архив весит 209 байт.

## Задание 7. Публикация

Вписал в `upload.sh` пароль через переменную и запустил. Ответ сервера:

```json
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "created" : "2026-12-14T12:09:03.729Z",
  "createdBy" : "admin",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "209",
  "checksums" : {
    "sha1" : "d5db9b0530e2abe935d149667db0cccf8a6977fd",
    "md5" : "6c58f1429c829422f867dbcd45e8b2f2",
    "sha256" : "932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9"
  },
  "originalChecksums" : {
    "sha256" : "932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz"
}
```

## Задание 8. Артефакт в интерфейсе

Нашёл файл в дереве `myapp-local / myapp / 1.0.0`. SHA-256 на панели `932af99e...1295fe9`, та же, что вернул сервер в задании 7.

![](screenshots/task08.png)

## Задание 9. Скачивание

```
$ ls -la myapp-1.0.0.tar.gz
-rw-r--r--  1 scorpion4ek  staff  209 14 дек.  15:10 myapp-1.0.0.tar.gz
```

Размер тот же, 209 байт.

## Задание 10. Проверка sha256

Моя сумма и сумма в Artifactory совпали:

```
моя сумма:
932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9  myapp-1.0.0.tar.gz
сумма в artifactory:
    "sha256" : "932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9"
```

Потом дописал в файл строку мусора, сумма сразу стала другой. Удалил файл, скачал заново, сумма опять правильная:

```
после подмены:
5687d441839f8c9ae6b31d4a1cef07c1f4e6cf2f55d050bbe8f0a164ac1e08ce  myapp-1.0.0.tar.gz
скачал заново:
932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9  myapp-1.0.0.tar.gz
```

## Задание 11. Версия 1.0.1

Поменял `main.py` и `VERSION`, собрал `myapp-1.0.1.tar.gz` (218 байт) и залил в `myapp/1.0.1/`. Сумма у новой версии `5b297ad7...9eb990`, у 1.0.0 была `932af99e...`, разные, как и должно быть. Обе версии лежат рядом:

![](screenshots/task11.png)

## Задание 12. Паспорт артефакта

```json
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "created" : "2026-12-14T12:09:03.729Z",
  "createdBy" : "admin",
  "lastModified" : "2026-12-14T12:09:03.729Z",
  "modifiedBy" : "admin",
  "lastUpdated" : "2026-12-14T12:09:03.941Z",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "209",
  "checksums" : {
    "sha1" : "d5db9b0530e2abe935d149667db0cccf8a6977fd",
    "md5" : "6c58f1429c829422f867dbcd45e8b2f2",
    "sha256" : "932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9"
  },
  "originalChecksums" : {
    "sha256" : "932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9"
  },
  "uri" : "http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz"
}
```

Отсюда видно размер, кто загрузил (`admin`), когда, все три суммы и ссылку для скачивания. Запрос к папке `myapp/` вернул `children` с двумя версиями, `/1.0.0` и `/1.0.1` (`outputs/task12-folder.txt`).

## Задание 13. Конвейер

В `info.sh` вписал в `grep` поле `sha256`. Итоговая строка:

```bash
curl -s -u admin:$PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz \
  | grep "sha256" | cut -d'"' -f4 | sort -u
```

Результат, одна строка без JSON:

```
932af99e2cd1d0aaa0b604601f8b95f368c5f79e3fb4ac0183f13362f1295fe9
```

`sort -u` нужен, потому что sha256 в ответе встречается два раза, в `checksums` и в `originalChecksums`.

## Задание 14. Загрузка с проверкой суммы

С правильной суммой в заголовке `X-Checksum-Sha256` файл приняли:

```
HTTP-код: 201
```

Поменял сумму на `0000`, сервер отказал:

```
"status" : 409,
"message" : "Checksum policy 'LocalRepoChecksumPolicy: CLIENT' rejected the artifact 'myapp-local:myapp/1.0.1-checked/myapp-1.0.1.tar.gz'. ... SHA-256=ChecksumInfo{type=SHA-256, original='0000', actual='5b297ad70e9d0b59e744cd1fff9c019141b1a946d7540ff8c9ccb83bf59eb990'}..."
HTTP-код: 409
```

На сервере после этого осталась хорошая сумма `5b297ad7...9eb990`, а не `0000`, то есть битый файл в хранилище не попал. Потом вернул в скрипт правильную сумму. Полный вывод в `outputs/task14.txt`.

## Задание 15. AQL

Первый запрос по имени `myapp*` нашёл три файла: `myapp/1.0.0`, `myapp/1.0.1` и `myapp/1.0.1-checked` (из задания 14).

Итоговый запрос только по версии 1.0.0:

```
items.find({"repo": "myapp-local", "path": {"$match": "myapp/1.0.0*"}})
```

Он вернул ровно один файл:

```json
"results" : [ {
  "repo" : "myapp-local",
  "path" : "myapp/1.0.0",
  "name" : "myapp-1.0.0.tar.gz",
  "type" : "file",
  "size" : 209,
  ...
} ],
"range" : { "start_pos" : 0, "end_pos" : 1, "total" : 1 }
```
