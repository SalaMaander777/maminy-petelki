# Деплой на VPS: домен и автообновление из GitHub

GitHub проверяет каждый PR и main. Владелец выпускает версию через Releases или запускает CI вручную. HTTPS обслуживает Caddy.

## 1. Домен
1. Купите домен (reg.ru, nic.ru, REG и т.п.).
2. В DNS-панели регистратора создайте A-записи на IP вашего VPS:
   - `@` → IP сервера
   - `www` → IP сервера
3. DNS обновляется от минут до нескольких часов. Проверка: `dig +short ваш-домен.ru`.

## 2. Подготовка VPS (один раз, Ubuntu/Debian)
```
# Docker
curl -fsSL https://get.docker.com | sh
# Файрвол: только SSH, HTTP, HTTPS
ufw allow OpenSSH && ufw allow 80/tcp && ufw allow 443 && ufw enable
# Код
git clone git@github.com:SalaMaander777/maminy-petelki.git /opt/mamini-petelki
cd /opt/mamini-petelki && cp .env.example .env && nano .env
```
Для `git clone` приватного репозитория на VPS нужен deploy key: `ssh-keygen -t ed25519 -f ~/.ssh/github_deploy -N ""`, публичную часть добавьте в GitHub → Settings → Deploy keys (read-only), и пропишите ключ в `~/.ssh/config` для `github.com`.

В `.env` на сервере:
```
ENVIRONMENT=production
SITE_DOMAIN=ваш-домен.ru
NEXT_PUBLIC_SITE_URL=https://ваш-домен.ru
ALLOWED_ORIGINS=https://ваш-домен.ru,https://www.ваш-домен.ru
COOKIE_SECURE=true
SECRET_KEY=<python3 -c "import secrets; print(secrets.token_urlsafe(48))">
ADMIN_PASSWORD=<надёжный пароль>
```
Первый запуск: `./scripts/deploy.sh` (когда DNS уже указывает на сервер, иначе Caddy не получит сертификат).

Сайт по `www` лучше перенаправить на основной адрес — при необходимости добавьте блок в `Caddyfile`.

## 3. Подключение production

После отдельного согласования доступа создайте в Settings → Environments окружение
`production`. Разрешите ветку `main` и теги `v*`. Сохраните в этом окружении:

- `DEPLOY_HOST`, `DEPLOY_USER` и `DEPLOY_PATH` — хост, отдельный пользователь выкладки и абсолютный путь к проекту без пробелов.
- `DEPLOY_SSH_KEY` — отдельный приватный ключ без парольной фразы. Публичная часть должна быть разрешена для пользователя выкладки.
- `DEPLOY_KNOWN_HOSTS` — запись known_hosts со сверенным отпечатком сервера.

Перед включением проверьте резервные копии SQLite и фотографий, доступ к origin
и поддержку `docker compose up --wait`. В Settings → Secrets and variables →
Actions → Variables задайте переменную репозитория `DEPLOY_ENABLED=true`.
Пока она отсутствует или равна `false`, шаг выкладки пропускается.

## 4. Выпуск версии

1. После слияния проверьте зелёный CI в main.
2. В Releases → Draft a new release создайте новый тег вида `v1.2.3` на текущем main.
   Опубликуйте стабильный релиз. Альтернатива для ручного выпуска — Actions → CI →
   Run workflow, ветка main. Оба способа заново запускают тесты и сборку.
3. Проверьте результат job deploy. Пропущенный шаг означает, что выкладки не было.
   Скрипт сверяет SHA с актуальным main, останавливается при расхождении
   или локальных правках и обновляет проект через fast-forward.
4. Проверьте главную, каталог и /api/health. Для отката оформите revert через PR
   и выпустите исправленную версию с новым тегом. База и фотографии находятся
   в отдельных томах и требуют собственного плана восстановления.

Публикацию выполняет владелец. Для остановки будущих выкладок задайте
`DEPLOY_ENABLED=false`. Уже запущенную выкладку проверьте отдельно в Actions.
