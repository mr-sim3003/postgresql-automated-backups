#!/bin/bash

# --- Проверка аргументов ---
if [ "$#" -ne 3 ]; then
    echo "Использование: $0 <путь_к_проекту> <имя_контейнера_db> <имя_базы>"
    echo "Пример: $0 /home/user1/finance-tracker db tracker_db"
    exit 1
fi

PROJECT_DIR=$1
DB_CONTAINER=$2
DB_NAME=$3
BACKUP_DIR="/var/backups/postgresql"

# Создаем папку, если её нет
mkdir -p "$BACKUP_DIR"

# Имя файла с текущей датой
DATE=$(date +"%Y-%m-%d_%H-%M-%S")
FILENAME="${DB_NAME}_${DATE}.sql.gz"

echo "[$(date)] Начинаю бэкап базы $DB_NAME (контейнер: $DB_CONTAINER)..."

# Переходим в папку проекта и делаем дамп
cd "$PROJECT_DIR" || exit 1
docker compose exec -T "$DB_CONTAINER" pg_dump -U "$DB_USER" "$DB_NAME" | gzip > "$BACKUP_DIR/$FILENAME"

# Проверяем, что файл создался и он не пустой
if [ -s "$BACKUP_DIR/$FILENAME" ]; then
    echo "[$(date)] Бэкап успешно создан: $FILENAME"
    
    # Удаляем бэкапы старше 7 дней (ротация)
    find "$BACKUP_DIR" -type f -name "*.sql.gz" -mtime +7 -delete
    echo "[$(date)] Старые бэкапы (старше 7 дней) удалены."
else
    echo "[$(date)] ОШИБКА: Не удалось сделать бэкап базы $DB_NAME!" >&2
    rm -f "$BACKUP_DIR/$FILENAME"
    exit 1
fi
