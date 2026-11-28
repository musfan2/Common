#!/bin/bash

# Обрываем выполнение скрипта при возникновении ошибки
set -e

echo "Остановка Docker-образов"
docker compose -f /home/amnezia_proxy_my/compose.yml down
echo "Запуск Docker-образов"
docker compose -f /home/amnezia_proxy_my/compose.yml up --build -d --remove-orphans

echo "Перезапуск выполнен успешно."