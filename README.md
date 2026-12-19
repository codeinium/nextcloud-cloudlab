# КР № 2. Развёртывание Nextcloud

Решение для учебного каталога `vvot21` по [условию контрольной работы](https://docs.itiscl.ru/vvot/2026-2027/cw/cw02/index.html).

Terraform создаёт сеть, подсеть `10.77.21.0/24`, группу безопасности, прерываемую ВМ `standard-v3` с четырьмя vCPU, 8 ГБ RAM и SSD 20 ГБ, а также A-запись в существующей публичной DNS-зоне `vvot21`. Все ресурсы относятся к одному root-модулю и одному state-файлу. Ansible устанавливает Nextcloud на созданную ВМ через SSH.

| Компонент | Версия или значение |
| --- | --- |
| ОС | Ubuntu 24.04 LTS (`ubuntu-2404-lts`) |
| Nextcloud | 30.0.17, официальный архив `.tar.bz2` с проверкой SHA-256 |
| HTTP-сервер | Apache 2.4, PHP 8.3 (`mod_php`) |
| СУБД | PostgreSQL 16, база и роль `nextcloud` |
| Администратор | `admin`, пароль из окружения |
| Каталог приложения | `/var/www/nextcloud` |
| Каталог данных | `/var/www/nextcloud-data` |
| Адрес | `http://files.vvot21.itiscl.ru/` и публичный IPv4 ВМ |

Официальные руководства Nextcloud 30 включают [установку на Linux](https://docs.nextcloud.com/server/30/admin_manual/installation/source_installation.html), [установку через командную строку](https://docs.nextcloud.com/server/30/admin_manual/installation/command_line_installation.html) и [системные требования](https://docs.nextcloud.com/server/30/admin_manual/installation/system_requirements.html).

## 1. Подготовка

Нужны Terraform 1.5+, Yandex Cloud CLI с настроенным учебным каталогом, Python 3.12 и SSH. Команды далее выполняются из каталога решения в Bash или Zsh.

```bash
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install 'ansible-core>=2.19,<2.20'
ansible-galaxy collection install -r requirements.yml -p .ansible/collections
```

Публичный SSH-ключ по умолчанию берётся из `~/.ssh/id_ed25519.pub`. Если ключа ещё нет, его можно создать командой `ssh-keygen -t ed25519`. Используйте соответствующий приватный ключ при SSH-подключении. Для другого ключа укажите путь к `.pub` в `terraform.tfvars` по образцу [terraform.tfvars.example](terraform.tfvars.example).

Проверьте, что диапазон `10.77.21.0/24` свободен, DNS-зона существует и в ней нет ранее созданной записи `files`.

```bash
yc vpc subnet list
yc dns zone list-records vvot21
```

## 2. Инфраструктура Terraform

```bash
export YC_TOKEN="$(yc iam create-token)"
export TF_VAR_folder_id="$(yc config get folder-id)"

terraform init
terraform fmt -check
terraform validate
terraform plan -out=deploy.tfplan
terraform apply deploy.tfplan
```

`YC_TOKEN` действует максимум 12 часов. При истечении перевыпустите его той же командой. Значения `zone`, `prefix`, `domain`, `pub-key` заданы по умолчанию в `variables.tf`, их можно переопределить локальным `terraform.tfvars`. По умолчанию используется зона `ru-central1-d`. В выбранной зоне должна быть доступна квота в четыре vCPU и 8 ГБ RAM.

Из результата Terraform сформируйте Ansible-инвентарь с одним хостом.

```bash
terraform output
./inventory.sh
cat inventory.ini
```

## 3. Установка Nextcloud

Сгенерируйте два случайных пароля и передайте их через окружение управляющей машины. Выполните эти команды в одном терминале.

```bash
export NEXTCLOUD_DB_PASSWORD="$(openssl rand -hex 24)"
export NEXTCLOUD_ADMIN_PASSWORD="$(openssl rand -hex 24)"

ansible-playbook playbook.yml
```

Playbook ожидает появления SSH, устанавливает пакеты с помощью `apt`, создаёт пользователя и базу модулями PostgreSQL, скачивает и распаковывает закреплённую версию Nextcloud и настраивает Apache из Jinja2-шаблона. `occ maintenance:install` запускается под `www-data`, когда отсутствует `config/config.php`. Затем `occ` настраивает `trusted_domains`, а Ansible проверяет `/status.php` по обоим адресам. Пароли скрыты в выводе задач установки.

Администратор `admin` уже создан. Пароль для входа можно посмотреть в своём терминале вне записи экрана командой `printf '%s\n' "$NEXTCLOUD_ADMIN_PASSWORD"`.

## 4. Проверка

Проверьте DNS, HTTP и отсутствие изменений при повторном применении.

```bash
VM_IP=$(terraform output -raw vm_public_ip)
DOMAIN=$(terraform output -raw nextcloud_domain)

dig +short "$DOMAIN"
yc dns zone list-records vvot21

curl -sI "http://$DOMAIN/"
curl -sI "http://$VM_IP/"
curl -fsS "http://$DOMAIN/status.php"

terraform apply
ansible-playbook playbook.yml
```

DNS-запрос должен вернуть значение `VM_IP` (с учётом времени распространения записи). HTTP-запросы должны давать `200` или `302`, а `status.php` — сообщать о завершённой установке. Во втором запуске Terraform ожидается `No changes`, в Ansible — `failed=0` и `changed=0` для задач, на которые не влияют обновления APT.

Откройте `http://files.vvot21.itiscl.ru/` в браузере, войдите под `admin` и проверьте интерфейс файлов. Для демонстрации каталогов, конфигурации Apache и базы данных выполните следующие команды проверки по SSH.

```bash
ssh -o UserKnownHostsFile=./.known_hosts ubuntu@"$VM_IP"
```

```bash
sudo ls -ld /var/www/nextcloud /var/www/nextcloud-data
sudo cat /etc/apache2/sites-available/nextcloud.conf
sudo ls -l /etc/apache2/sites-enabled/
sudo -u postgres psql -l
sudo -u postgres psql -d nextcloud -c '\dt'
sudo -u www-data php8.3 /var/www/nextcloud/occ status
sudo -u www-data php8.3 /var/www/nextcloud/occ config:system:get trusted_domains
exit
```

Установка предназначена для временной учебной демонстрации по HTTP на порту 80 согласно заданию. Используйте созданную случайную учётную запись без личных файлов.

## 5. Удаление ресурсов

После демонстрации удалите ВМ, её загрузочный диск, созданную DNS-запись, группу безопасности, подсеть и сеть.

```bash
terraform destroy
terraform state list
yc dns zone list-records vvot21
unset YC_TOKEN NEXTCLOUD_DB_PASSWORD NEXTCLOUD_ADMIN_PASSWORD
```

`terraform state list` должен стать пустым. В существующей DNS-зоне останутся остальные записи. IAM-токены, пароли, локальный инвентарь, state-файлы, планы и служебные каталоги исключены из Git.

## Результаты контрольного запуска

19 декабря 2026 года выполнено развёртывание в учебном каталоге `vvot21` в зоне `ru-central1-d`.

| Проверка | Результат |
| --- | --- |
| `terraform validate` | Успешно |
| Повторный `terraform apply` | `No changes`, 0 создано, 0 изменено, 0 удалено |
| Ansible после установки | `failed=0`, `unreachable=0` |
| Повторный Ansible без паролей в окружении | `ok=14`, `changed=0`, `failed=0`, `skipped=5` |
| `dig` и DNS API | Домен указывал на публичный IPv4 ВМ |
| HTTP по домену и IP | `302`, страница входа `Login – Nextcloud` загружалась |
| `status.php` и `occ status` | Nextcloud 30.0.17, `installed=true`, `maintenance=false` |
| Конфигурация Apache | `Syntax OK`, включён `nextcloud.conf` |
| PostgreSQL и PHP | 125 таблиц Nextcloud, все требуемые PHP-модули присутствовали |
| Авторизация `admin` | Локальный WebDAV-запрос через SSH вернул `207` |
| `terraform destroy` | 5 ресурсов удалены, state пуст, первоначальные DNS-записи сохранены |

## Сдача

[Сценарий скринкаста](SCREENCAST.md) охватывает все пункты демонстрации. Опубликуйте файлы решения в публичном Git-репозитории, разместите запись на Яндекс Диске и приложите обе публичные ссылки к [форме сдачи](https://forms.yandex.ru/u/6b25ddbd97a377d76c1ea562).
