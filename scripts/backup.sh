#!/bin/bash

# Настройки 
BACKUP_DIR="/var/backups/postgresql"
DB_NAME="my_django_db"
DB_USER="postgres"

# Пароль берем из переменной окружения PGPASSWORD (стандарт для Postgres)
# Экспорт: export PGPASSWORD='your_password'

# Создаем папку, если её нет
mkdir -p "$BACKUP_DIR"

# Имя файла с текущей датой
DATE=$(date +"%Y-%m-%d_%H-%M-%S")
FILENAME="db_backup_${DATE}.sql.gz"

echo "[$(date)] Начинаю бэкап базы $DB_NAME..."

# Делаем дамп и сразу сжимаем его через gzip
pg_dump -U "$DB_USER" -h localhost "$DB_NAME" | gzip > "$BACKUP_DIR/$FILENAME"

# Проверяем, успешно ли прошел дамп
if [ ${PIPESTATUS[0]} -eq 0 ]; then
    echo "[$(date)] Бэкап успешно создан: $FILENAME"
    
    # Удаляем бэкапы старше 7 дней (ротация)
    find "$BACKUP_DIR" -type f -name "*.sql.gz" -mtime +7 -delete
    echo "[$(date)] Старые бэкапы (старше 7 дней) удалены."
else
    echo "[$(date)] ОШИБКА: Не удалось сделать бэкап базы $DB_NAME!" >&2
    exit 1
fi
