# Python Loader — Инструкция

Краткое руководство по установке и управлению клиентской и серверной частями проекта.

**Расположение скриптов установки**
- Клиент: [installers/py-loader-client/install_client.sh](installers/py-loader-client/install_client.sh)
- Клиент (удаление): [py-loader-client/uninstall_client.sh](py-loader-client/uninstall_client.sh)
- Сервер: [installers/py-loader-server/install_server.sh](installers/py-loader-server/install_server.sh)
- Сервер (удаление): [py-loader-server/uninstall_server.sh](py-loader-server/uninstall_server.sh)
- Клиент Windows не имеет скрипта для установки. Его нужно скачать вручную и запустить [install_service.bat](py-loader-client-win/install_service.bat). Скрипт находится в папке `py-loader-client-win`. СКАЧАТЬ МОЖНО [КЛИКНУВ СЮДА](https://github.com/IAMVaniir/python-loader/releases/download/latest/py-loader-client-win.zip)

**Общая идея**
- В папке `installers` лежат `bash` скрипты для автоматической установки linux клиента и сервера.
- Скрипты скачивают только соответствующие подпапки репозитория `IAMVaniir/python-loader` через GitHub API, не клонируют весь репозиторий.
- Клиент настраивает задания `cron` для запуска `client.py` каждые 30 секунд.
- Сервер создаёт `systemd`-unit и запускает `main.py` как сервис.
- Клиент на **windows** использует механизмы служб windows для автоматизации запуска скрипта каждые 30 секунд.

**Предварительные требования**
- На машинах должны быть установлены `python3` и `pip`.
- Для клиента требуется `crontab` (cron).
- Для сервера требуется `systemd` (systemctl) для управления unit-ом.

---

**Установка клиента (Linux)**
1. Создайте и перейдите в каталог клиента:

```bash
cd py-loader-client
```

2. Скачайте скрипт:
```bash
wget https://raw.githubusercontent.com/IAMVaniir/python-loader/main/installers/py-loader-client/install_client.sh -O install_client.sh
```

3. Дайте права на исполнение скрипту:
```bash
sudo chmod +x install_client.sh
```

4. Запустите установку:

```bash
./install_client.sh
```

Скрипт скачает файлы из папки `py-loader-client`, создаст виртуальное окружение `.venv`, установит зависимости из `requirements.txt` в это окружение и добавит две записи в `crontab`, которые запускают `client.py` каждые 30 секунд.

**Удаление клиента (cron)**
1. Перейдите в каталог клиента и запустите:

```bash
sudo chmod +x uninstall_client.sh
./uninstall_client.sh
```

Скрипт удалит из `crontab` все записи, помеченные маркером для `python-loader-client`.

Если вы хотите также удалить загруженные файлы клиента, удалите вручную каталог установки или укажите путь при запуске uninstall.

---

**Установка клиента (Windows)**
1. Создайте и перейдите в каталог клиента
2. Скачайте файлы из папки данного репозитория `py-loader-client-win`
3. Поместите файлы в нужную директорию
4. Запустите `install_service.bat`

Скрипт автоматически создаст службу windows, которая будет запускать `py-loader-client.exe` каждые 30 секунд.

**Удаление сервиса в windows**
- Для того чтобы удалить сервис в windows и остановить выполнение скрипта по графику перейдите в папку с клиентом и запустите скрипт `uninstall_service.bat`. Данный скрипт автоматически удалит сервис.

---

**Установка сервера**
1. Создайте и перейдите в каталог сервера:

```bash
cd py-loader-server
```

2. Скачайте скрипт:
```bash
wget https://raw.githubusercontent.com/IAMVaniir/python-loader/main/installers/py-loader-server/install_server.sh -O install_server.sh
```

3. Дайте права на исполнение скрипту:
```bash
sudo chmod +x install_server.sh
```

4. Запустите установку (требуются права для создания unit-файла):

```bash
./install_server.sh
```

Скрипт скачает файлы из папки `py-loader-server`, создаст виртуальное окружение `.venv`, установит зависимости из `requirements.txt` в это окружение и создаст `systemd-unit` в `/etc/systemd/system/python-loader-server.service`. Unit будет включён и запущен. Скрипт использует `SUDO_USER` при запуске через `sudo` для выбора пользователя, от имени которого будет запущен сервис.

**Удаление сервера (systemd unit)**
1. Перейдите в каталог сервера и запустите:

```bash
sudo chmod +x uninstall_server.sh
./uninstall_server.sh
```

Скрипт остановит сервис (если он запущен), отключит автозапуск, удалит unit-файл и перезагрузит конфигурацию `systemd`.

---

**Замечания и безопасность**
- Скрипты записывают systemd unit в `/etc/systemd/system/` — для этого требуются права `root` (скрипт попросит `sudo`, если нужно).
- GitHub API имеет ограничения по числу запросов для неаутентифицированных вызовов — при большом числе одновременных установок может потребоваться токен.
