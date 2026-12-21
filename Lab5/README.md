# ЛР5. Аналитические запросы

Открой терминал в папке с файлами ЛР5. В базе `lab4_translit` уже должны быть загружены схема и данные ЛР4.

## Первый запуск

```bash
psql -X -v ON_ERROR_STOP=1 -d lab4_translit \
  -f lab5setup.sql -f lab5demo.sql -f lab5queries.sql
```

Команда подготовит базу, добавит демо-данные и выведет пять отчётов. Выполни её один раз.

## Повторный запуск отчётов

```bash
psql -X -v ON_ERROR_STOP=1 -d lab4_translit -f lab5queries.sql
```
