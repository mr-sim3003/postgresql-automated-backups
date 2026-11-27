#!/bin/bash
# берет последний бэкап и разворачивает его в тестовую базу, чтобы убедиться, что архив не битый.
BACKUP_DIR="/var/backups/postgresql"
TEST_DB="test_restore_db"
DB_USER="postgres"

# Находим самый свежий файл бэкапа
LATEST_BACKUP=$(ls -t "$BACKUP_DIR"/*.sql.gz | head -n 1)

if [ -z "$LATEST_BACKUP" ]; then
    echo "ОШИБКА: Бэкапы не найдены!"
    exit 1
fi

echo "[$(date)] Тестирую восстановление из файла: $LATEST_BACKUP"

# Удаляем тестовую БД, если она осталась с прошлого раза, и создаем новую
dropdb -U "$DB_USER" --if-exists "$TEST_DB"
createdb -U "$DB_USER" "$TEST_DB"

# Восстанавливаем данные
gunzip -c "$LATEST_BACKUP" | psql -U "$DB_USER" -d "$TEST_DB" > /dev/null 2>&1

if [ $? -eq 0 ]; then
    echo "[$(date)] УСПЕХ: Восстановление прошло успешно. Бэкап валиден."
    # Можно удалить тестовую БД после проверки, чтобы не занимала место
    dropdb -U "$DB_USER" "$TEST_DB"
else
    echo "[$(date)] ОШИБКА: Бэкап поврежден или не может быть восстановлен!" >&2
    exit 1
fi
