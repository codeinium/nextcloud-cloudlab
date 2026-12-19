# Сценарий скринкаста КР № 2 (до 15 минут)

Перед записью настройте Yandex Cloud CLI, установите зависимости, создайте SSH-ключ при необходимости и убедитесь, что все ресурсы КР2 удалены. Подготовьте открытый терминал в `cw02` и браузер. Команды и подробная подготовка приведены в [README.md](README.md).

Подготовьте пароли до записи, затем используйте тот же терминал.

```bash
source .venv/bin/activate
export YC_TOKEN="$(yc iam create-token)"
export TF_VAR_folder_id="$(yc config get folder-id)"
export NEXTCLOUD_DB_PASSWORD="$(openssl rand -hex 24)"
export NEXTCLOUD_ADMIN_PASSWORD="$(openssl rand -hex 24)"
```

Сохраните пароль администратора для входа в браузере. Выполняйте показ без отображения секретов. Длительное ожидание создания ВМ или установки пакетов можно вырезать при монтаже.

## 0:00–2:30. Terraform

Откройте `variables.tf`, `main.tf` и `outputs.tf`. Покажите Ubuntu, прерываемость, сеть, параметры ВМ и правила группы безопасности. Покажите чтение существующей DNS-зоны и A-запись, значение которой берётся из сетевого интерфейса ВМ.

```bash
terraform init
terraform validate
terraform plan -out=deploy.tfplan
terraform apply deploy.tfplan
terraform output
```

Голосовое пояснение. «Все пять ресурсов создаёт один корневой модуль Terraform. ВМ имеет 4 vCPU, 8 ГБ оперативной памяти и SSD на 20 ГБ. Домен `files.vvot21.itiscl.ru` указывает на публичный IP ВМ. Существующая DNS-зона остаётся в каталоге».

## 2:30–6:00. Ansible

```bash
./inventory.sh
cat inventory.ini
ansible-playbook playbook.yml
```

До завершения выполнения покажите `playbook.yml`, шаблон `templates/nextcloud.conf.j2` и `requirements.yml`. После выполнения покажите итоговую строку `PLAY RECAP` с `failed=0`.

Голосовое пояснение. «Инвентарь генерируется из IP-адреса Terraform. Ansible устанавливает Apache, PostgreSQL 16 и PHP 8.3, создаёт базу и роль, распаковывает официальный архив Nextcloud 30.0.17 и выполняет установку утилитой `occ` под пользователем `www-data`. Конфигурация сайта формируется из шаблона, каталог данных расположен вне корня сайта».

## 6:00–8:00. DNS и веб-интерфейс

```bash
VM_IP=$(terraform output -raw vm_public_ip)
DOMAIN=$(terraform output -raw nextcloud_domain)
dig +short "$DOMAIN"
yc dns zone list-records vvot21
curl -sI "http://$DOMAIN/"
curl -sI "http://$VM_IP/"
curl -fsS "http://$DOMAIN/status.php"
```

Покажите совпадение вывода `dig` с IP-адресом Terraform. Откройте [http://files.vvot21.itiscl.ru/](http://files.vvot21.itiscl.ru/), введите `admin` и подготовленный пароль. Покажите интерфейс файлов. Откройте также `http://<IP>/`.

Голосовое пояснение. «DNS-запись разрешается в публичный IPv4 ВМ. Происходит HTTP-переход на страницу входа. Nextcloud установлен, учётная запись администратора уже создана Ansible, оба адреса добавлены в доверенные домены».

## 8:00–10:00. Проверка ВМ

```bash
ssh -o UserKnownHostsFile=./.known_hosts ubuntu@"$VM_IP"
sudo ls -ld /var/www/nextcloud /var/www/nextcloud-data
sudo cat /etc/apache2/sites-available/nextcloud.conf
sudo ls -l /etc/apache2/sites-enabled/
sudo -u postgres psql -l
sudo -u postgres psql -d nextcloud -c '\dt'
sudo -u www-data php8.3 /var/www/nextcloud/occ status
sudo -u www-data php8.3 /var/www/nextcloud/occ config:system:get trusted_domains
exit
```

Покажите два каталога, включённый виртуальный хост, базу с таблицами Nextcloud и подтверждение версии. В файле виртуального хоста обратите внимание на `DocumentRoot`, `ServerName`, `ServerAlias` и правила переписывания URL.

## 10:00–11:30. Идемпотентность

```bash
terraform apply
ansible-playbook playbook.yml
```

Покажите `No changes` и повторный `PLAY RECAP`. Объясните, что установка `occ maintenance:install` пропущена благодаря проверке `config/config.php`, а настройки меняются только при различии текущего и требуемого значения.

## 11:30–13:30. Удаление ресурсов

```bash
terraform destroy
terraform state list
yc dns zone list-records vvot21
```

Подтвердите удаление собственных ресурсов и покажите пустой state. Проверьте, что запись `files` удалена, а существующая зона и прежние записи сохранились.

## Сдача

Запись с голосовым пояснением должна длиться не более 15 минут. Вместе с публичной ссылкой на репозиторий приложите публичную ссылку на скринкаст с Яндекс Диска в [форме сдачи](https://forms.yandex.ru/u/6b25ddbd97a377d76c1ea562). Срок приёма отчётов — 20 декабря 2026 года, 23:59:59 МСК.
