Был создана примерно следующая структура проекта:

```
game_analytics/
├── init/
│   ├── 01_schema.sql      # структура базы данных
│   ├── 02_seed.sql        # тестовые данные
├── solutions/
│   ├── task_1.sql         # решение задания 1
│   ├── task_2.sql         # решение задания 2
│   ├── task_3.sql         # решение задания 3
├── README.md
├── docker-compose.yml
```

В init/ содержатся файлы для создания схемы и заполнения данными.
В solutions/ содержатся решения заданий.
В docker-compose.yml содержится конфигурация для запуска контейнера с PostgreSQL. Бд создаётся на нестандартном порту 5433, чтобы не конфликтовать с другими постргес сервисами на хосте.
В самих тасках коментарии более формальные описаные с помощью ИИ.

Чтобы запустить проект, нужно выполнить команду:
```
docker-compose up -d
```

Если нужно пересоздать БД с нуля (например, после правок в seed):
```
docker compose down -v && docker compose up -d --build
```

А также команды для запуска заданий:
```
docker compose exec -T db psql -U analytics -d game_analytics < solutions/task_1.sql
docker compose exec -T db psql -U analytics -d game_analytics < solutions/task_2.sql
docker compose exec -T db psql -U analytics -d game_analytics < solutions/task_3.sql
```