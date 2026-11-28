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
TEST_DB="test_restore_${DB_NAME}"

# Находим самый свежий файл бэкапа именно для этой базы
LATEST_BACKUP=$(ls -t "$BACKUP_DIR"/${DB_NAME}_*.sql.gz 2>/dev/null | head -n 1)

if [ -z "$LATEST_BACKUP" ]; then
    echo "ОШИБКА: Бэкапы для базы $DB_NAME не найдены!"
    exit 1
fi

echo "[$(date)] Тестирую восстановление из файла: $LATEST_BACKUP"

cd "$PROJECT_DIR" || exit 1

# Удаляем тестовую БД, если она осталась с прошлого раза
docker compose exec -T "$DB_CONTAINER" dropdb -U "$DB_USER" --if-exists "$TEST_DB"

# Создаем новую тестовую БД
docker compose exec -T "$DB_CONTAINER" createdb -U "$DB_USER" "$TEST_DB"

# Восстанавливаем данные из архива
gunzip -c "$LATEST_BACKUP" | docker compose exec -T "$DB_CONTAINER" psql -U "$DB_USER" -d "$TEST_DB" > /dev/null 2>&1

if [ $? -eq 0 ]; then
    echo "[$(date)] УСПЕХ: Восстановление прошло успешно. Бэкап валиден."
    docker compose exec -T "$DB_CONTAINER" dropdb -U "$DB_USER" "$TEST_DB"
else
    echo "[$(date)] ОШИБКА: Бэкап поврежден или не может быть восстановлен!" >&2
    exit 1
fi
