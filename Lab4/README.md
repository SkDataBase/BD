# Лабораторная работа № 4. Запуск и пересоздание базы данных

Инструкция рассчитана на Ubuntu или Ubuntu в WSL. Для запуска нужны работающий локальный сервер PostgreSQL, клиентские команды PostgreSQL и Python 3.

В инструкции используются база **lab4_translit** и схема **lab4**. В папке проекта должны быть три файла.

| Файл | Назначение |
|---|---|
| `lab4schema.sql` | Создаёт схему, таблицы и ограничения целостности. |
| `lab4seed.sql` | Загружает склады, сотрудников, товары и другие начальные данные. |
| `generate_data.py` | Генерирует SQL для заказов, накладных, передач и перемещений. |

В командах указаны имена файлов из папки `~/BD`. Если файлы называются `schema.sql` и `seed.sql`, подставьте эти имена после параметров `-f`.

## Первый запуск

**1. Перейдите в папку с файлами и создайте отдельную базу.**

```bash
cd ~/BD
sudo -u postgres createdb -O "$(id -un)" lab4_translit
```

Команда запускает создание базы от имени администратора PostgreSQL и назначает владельцем текущего пользователя Ubuntu. В вашей установке это роль `plamen`. Если база уже существует и её нужно очистить, см. раздел «Пересоздание».

**2. Сгенерируйте тестовые данные и загрузите три SQL-файла по порядку.**

```bash
python3 generate_data.py --seed 13 --base-date 2024-12-31 > test_data.sql &&
psql -X -v ON_ERROR_STOP=1 --single-transaction -d lab4_translit \
  -f lab4schema.sql -f lab4seed.sql -f test_data.sql
```

Файл `test_data.sql` создаётся в текущей папке. Фиксированные `--seed` и `--base-date` позволяют повторить тот же набор данных. Дата `2024-12-31` задаёт конец периода генерации. PostgreSQL выполняет загрузку в одной транзакции. При ошибке изменения загрузки откатываются.

## Пересоздание

**Пересоздание удаляет все данные из базы `lab4_translit`.** Выполняйте эти команды, когда нужен чистый экземпляр учебной базы.

Закройте подключения к `lab4_translit` в терминале и графических клиентах. Выполните эти команды в папке `~/BD`.

```bash
python3 generate_data.py --seed 13 --base-date 2024-12-31 > test_data.sql &&
sudo -u postgres dropdb --if-exists lab4_translit &&
sudo -u postgres createdb -O "$(id -un)" lab4_translit &&
psql -X -v ON_ERROR_STOP=1 --single-transaction -d lab4_translit \
  -f lab4schema.sql -f lab4seed.sql -f test_data.sql
```

Каждая следующая команда запускается только после успешного завершения предыдущей.

## Проверка

Начните со списка таблиц.

```bash
psql -X -d lab4_translit -c '\dt lab4.*'
```

Откройте сеанс `psql -X -d lab4_translit` и выполните запрос ниже.

```sql
SELECT 'sklad' AS tablica, COUNT(*) AS strok FROM lab4.sklad
UNION ALL SELECT 'tovar', COUNT(*) FROM lab4.tovar
UNION ALL SELECT 'zakaz', COUNT(*) FROM lab4.zakaz
UNION ALL SELECT 'tovarnayanakladnaya', COUNT(*) FROM lab4.tovarnayanakladnaya
UNION ALL SELECT 'dokumentperedachi', COUNT(*) FROM lab4.dokumentperedachi
UNION ALL SELECT 'dokumentperemeshcheniya', COUNT(*) FROM lab4.dokumentperemeshcheniya;
```

| Таблица | Ожидается строк |
|---|---:|
| `sklad` | 4 |
| `tovar` | 24 |
| `zakaz` | 144 |
| `tovarnayanakladnaya` | 240 |
| `dokumentperedachi` | 96 |
| `dokumentperemeshcheniya` | 64 |

Если загрузка прошла без ошибок и количества совпали, основные начальные записи и тестовые документы на месте. Для выхода из `psql` введите `\q`.

## Если возникла ошибка

| Сообщение | Что проверить |
|---|---|
| `permission denied to create database` | Используйте команду создания базы с `sudo -u postgres` из первого шага. |
| `database "lab4_translit" does not exist` | Убедитесь, что создание базы завершилось успешно, затем повторите загрузку. |
| `schema "lab4" already exists` | В этой базе схема уже загружена. Для чистого запуска используйте раздел «Пересоздание». |
| `database is being accessed by other users` | Закройте подключения к `lab4_translit` и повторите пересоздание. |
