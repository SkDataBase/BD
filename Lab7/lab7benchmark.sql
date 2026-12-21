-- ЛР7, вариант 13. Запуск на подготовленной базе ЛР5:
-- psql -X -d lab4_translit -f lab7_benchmark.sql > lab7_plans_translit.txt 2>&1
\set ON_ERROR_STOP on
\pset pager off
\pset format unaligned

BEGIN;
CREATE SCHEMA lab7zamery;
SET LOCAL search_path TO lab7zamery, pg_catalog;

-- Копируем справочники и делаем 200 копий документов. Смещение
-- идентификаторов одинаково для шапок, строк и ссылок передачи на заказ.
DO $setup$
DECLARE
    imyarelatsii text;
BEGIN
    FOREACH imyarelatsii IN ARRAY ARRAY[
        'torgovoepredpriyatie', 'tovar', 'zakaz', 'pozitsiyazakaza',
        'dokumentperedachi', 'pozitsiyaperedachi', 'tovarnayanakladnaya', 'pozitsiyanakladnoy',
        'dokumentperemeshcheniya', 'pozitsiyaperemeshcheniya'
    ] LOOP
        EXECUTE format('CREATE TABLE %I (LIKE lab4.%I INCLUDING INDEXES INCLUDING CONSTRAINTS)',
                       imyarelatsii, imyarelatsii);
    END LOOP;
END;
$setup$;

INSERT INTO torgovoepredpriyatie SELECT * FROM lab4.torgovoepredpriyatie;
INSERT INTO tovar SELECT * FROM lab4.tovar;

CREATE TEMP TABLE lab7kopii ON COMMIT DROP AS
SELECT nomerkopii * GREATEST(
    (SELECT COALESCE(MAX(zakazid), 0) FROM lab4.zakaz),
    (SELECT COALESCE(MAX(dokumentperedachiid), 0) FROM lab4.dokumentperedachi),
    (SELECT COALESCE(MAX(tovarnayanakladnayaid), 0) FROM lab4.tovarnayanakladnaya),
    (SELECT COALESCE(MAX(dokumentperemeshcheniyaid), 0) FROM lab4.dokumentperemeshcheniya),
    1
) AS smeshchenieid
FROM generate_series(0, 199) AS kopii(nomerkopii);

INSERT INTO zakaz (zakazid, torgovoepredpriyatieid, firmapostavshchikid, sotrudnikid, dataoformleniya)
SELECT o.zakazid + c.smeshchenieid, o.torgovoepredpriyatieid, o.firmapostavshchikid, o.sotrudnikid, o.dataoformleniya
FROM lab4.zakaz o CROSS JOIN lab7kopii c;
INSERT INTO pozitsiyazakaza (zakazid, artikul, kolichestvo, srokpostavki)
SELECT i.zakazid + c.smeshchenieid, i.artikul, i.kolichestvo, i.srokpostavki
FROM lab4.pozitsiyazakaza i CROSS JOIN lab7kopii c;

INSERT INTO dokumentperedachi (dokumentperedachiid, skladid, torgovoepredpriyatieid, sotrudnikid, dataoformleniya, zakazid)
SELECT d.dokumentperedachiid + c.smeshchenieid, d.skladid, d.torgovoepredpriyatieid, d.sotrudnikid,
       d.dataoformleniya, d.zakazid + c.smeshchenieid
FROM lab4.dokumentperedachi d CROSS JOIN lab7kopii c;
INSERT INTO pozitsiyaperedachi (dokumentperedachiid, artikul, kolichestvo, tsenazaedinitsu)
SELECT i.dokumentperedachiid + c.smeshchenieid, i.artikul, i.kolichestvo, i.tsenazaedinitsu
FROM lab4.pozitsiyaperedachi i CROSS JOIN lab7kopii c;

INSERT INTO tovarnayanakladnaya (tovarnayanakladnayaid, skladid, firmapostavshchikid, sotrudnikid, nomerdokumentapostavshchika, tipoperatsii, dataoperatsii)
SELECT d.tovarnayanakladnayaid + c.smeshchenieid, d.skladid, d.firmapostavshchikid, d.sotrudnikid,
       d.nomerdokumentapostavshchika, d.tipoperatsii, d.dataoperatsii
FROM lab4.tovarnayanakladnaya d CROSS JOIN lab7kopii c;
INSERT INTO pozitsiyanakladnoy (tovarnayanakladnayaid, artikul, kolichestvo)
SELECT i.tovarnayanakladnayaid + c.smeshchenieid, i.artikul, i.kolichestvo
FROM lab4.pozitsiyanakladnoy i CROSS JOIN lab7kopii c;

INSERT INTO dokumentperemeshcheniya (dokumentperemeshcheniyaid, skladotpravitelid, skladpoluchatelid, sotrudnikid, dataoformleniya)
SELECT d.dokumentperemeshcheniyaid + c.smeshchenieid, d.skladotpravitelid, d.skladpoluchatelid,
       d.sotrudnikid, d.dataoformleniya
FROM lab4.dokumentperemeshcheniya d CROSS JOIN lab7kopii c;
INSERT INTO pozitsiyaperemeshcheniya (dokumentperemeshcheniyaid, artikul, kolichestvo)
SELECT i.dokumentperemeshcheniyaid + c.smeshchenieid, i.artikul, i.kolichestvo
FROM lab4.pozitsiyaperemeshcheniya i CROSS JOIN lab7kopii c;

-- Контрольные строки. Есть товар без движений, предприятие без документов,
-- а также заказ и связанный документ передачи, у которых нет позиций.
INSERT INTO tovar (artikul, brendid, skladid, nazvanie)
SELECT 'LAB7-EMPTY', brendid, skladid, 'Товар без движений'
FROM tovar ORDER BY artikul LIMIT 1;

INSERT INTO torgovoepredpriyatie (torgovoepredpriyatieid, nazvanie, adres, spetsializatsiya)
SELECT COALESCE(MAX(torgovoepredpriyatieid), 0) + 1, 'Предприятие без документов', 'Учебный адрес', 'Тест'
FROM torgovoepredpriyatie;

WITH pustoyzakaz AS (
    INSERT INTO zakaz (zakazid, torgovoepredpriyatieid, firmapostavshchikid, sotrudnikid, dataoformleniya)
    SELECT (SELECT MAX(zakazid) + 1 FROM zakaz),
           torgovoepredpriyatieid, firmapostavshchikid, sotrudnikid, dataoformleniya
    FROM zakaz ORDER BY zakazid LIMIT 1
    RETURNING zakazid, torgovoepredpriyatieid
)
INSERT INTO dokumentperedachi (dokumentperedachiid, skladid, torgovoepredpriyatieid, sotrudnikid, dataoformleniya, zakazid)
SELECT (SELECT MAX(dokumentperedachiid) + 1 FROM dokumentperedachi),
       d.skladid, o.torgovoepredpriyatieid, d.sotrudnikid, d.dataoformleniya, o.zakazid
FROM pustoyzakaz AS o
JOIN dokumentperedachi AS d USING (torgovoepredpriyatieid)
ORDER BY d.dokumentperedachiid LIMIT 1;

-- Внешние ключи, существенные для соединений в исследуемых запросах.
ALTER TABLE zakaz ADD FOREIGN KEY (torgovoepredpriyatieid) REFERENCES torgovoepredpriyatie;
ALTER TABLE pozitsiyazakaza ADD FOREIGN KEY (zakazid) REFERENCES zakaz,
    ADD FOREIGN KEY (artikul) REFERENCES tovar;
ALTER TABLE dokumentperedachi ADD FOREIGN KEY (torgovoepredpriyatieid) REFERENCES torgovoepredpriyatie,
    ADD FOREIGN KEY (zakazid, torgovoepredpriyatieid) REFERENCES zakaz (zakazid, torgovoepredpriyatieid);
ALTER TABLE pozitsiyaperedachi ADD FOREIGN KEY (dokumentperedachiid) REFERENCES dokumentperedachi,
    ADD FOREIGN KEY (artikul) REFERENCES tovar;
ALTER TABLE pozitsiyanakladnoy ADD FOREIGN KEY (tovarnayanakladnayaid) REFERENCES tovarnayanakladnaya,
    ADD FOREIGN KEY (artikul) REFERENCES tovar;
ALTER TABLE pozitsiyaperemeshcheniya ADD FOREIGN KEY (dokumentperemeshcheniyaid) REFERENCES dokumentperemeshcheniya,
    ADD FOREIGN KEY (artikul) REFERENCES tovar;

CREATE VIEW dvizhenietovara AS
SELECT i.skladid, ii.artikul, i.dataoperatsii AS datadvizheniya,
       i.tipoperatsii AS tipdvizheniya,
       CASE i.tipoperatsii WHEN 'receipt' THEN ii.kolichestvo ELSE -ii.kolichestvo END AS izmenenie
FROM tovarnayanakladnaya AS i
JOIN pozitsiyanakladnoy AS ii USING (tovarnayanakladnayaid)
UNION ALL
SELECT side.skladid, ti.artikul, t.dataoformleniya, side.tipdvizheniya, side.izmenenie
FROM dokumentperemeshcheniya AS t
JOIN pozitsiyaperemeshcheniya AS ti USING (dokumentperemeshcheniyaid)
CROSS JOIN LATERAL (
    VALUES
        (t.skladotpravitelid, 'transfer_out', -ti.kolichestvo),
        (t.skladpoluchatelid, 'transfer_in', ti.kolichestvo)
) AS side(skladid, tipdvizheniya, izmenenie);


\set lab7zagruzitpredstavleniya on
\ir lab7_queries.sql
\unset lab7zagruzitpredstavleniya

\echo === Условия эксперимента ===
SELECT current_setting('server_version') AS postgresql,
       current_setting('work_mem') AS work_mem,
       current_setting('shared_buffers') AS obshchiebufery;
SELECT 'torgovoepredpriyatie' AS tablitsa, COUNT(*) AS chislostrok FROM torgovoepredpriyatie
UNION ALL SELECT 'tovar', COUNT(*) FROM tovar
UNION ALL SELECT 'zakaz', COUNT(*) FROM zakaz
UNION ALL SELECT 'pozitsiyazakaza', COUNT(*) FROM pozitsiyazakaza
UNION ALL SELECT 'dokumentperedachi', COUNT(*) FROM dokumentperedachi
UNION ALL SELECT 'pozitsiyaperedachi', COUNT(*) FROM pozitsiyaperedachi
UNION ALL SELECT 'tovarnayanakladnaya', COUNT(*) FROM tovarnayanakladnaya
UNION ALL SELECT 'pozitsiyanakladnoy', COUNT(*) FROM pozitsiyanakladnoy
UNION ALL SELECT 'dokumentperemeshcheniya', COUNT(*) FROM dokumentperemeshcheniya
UNION ALL SELECT 'pozitsiyaperemeshcheniya', COUNT(*) FROM pozitsiyaperemeshcheniya
ORDER BY tablitsa;

ANALYZE torgovoepredpriyatie, tovar, zakaz, pozitsiyazakaza, dokumentperedachi,
        pozitsiyaperedachi, tovarnayanakladnaya, pozitsiyanakladnoy, dokumentperemeshcheniya, pozitsiyaperemeshcheniya;

-- Пять замеров каждой версии. Первый запуск выводит план и прогревает кеш.
CREATE FUNCTION pg_temp.lab7izmerit(etap text)
RETURNS TABLE (nomerzaprosa integer, versiyazaprosa text, nomerzamera integer,
               vremyavypolneniyams numeric, obshchiebufery bigint)
LANGUAGE plpgsql AS $measure$
DECLARE
    plan jsonb;
    povtor integer;
    zapis record;
BEGIN
    FOR povtor IN 1..5 LOOP
        FOR zapis IN
            SELECT versiya.q, versiya.imyapredstavleniya
            FROM (VALUES (2, 'before', 'zaprosdvado'), (2, 'after', 'zaprosdvaposle'),
                         (4, 'before', 'zaproschetyredo'), (4, 'after', 'zaproschetyreposle'))
                 AS versiya(q, kodversii, imyapredstavleniya)
            WHERE versiya.kodversii = etap
            ORDER BY versiya.q
        LOOP
            EXECUTE format('EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) SELECT * FROM %I',
                           zapis.imyapredstavleniya) INTO plan;
            nomerzaprosa := zapis.q;
            versiyazaprosa := etap;
            nomerzamera := povtor;
            vremyavypolneniyams := (plan->0->>'Execution Time')::numeric;
            obshchiebufery := (plan->0->'Plan'->>'Shared Hit Blocks')::bigint
                            + (plan->0->'Plan'->>'Shared Read Blocks')::bigint;
            RETURN NEXT;
        END LOOP;
    END LOOP;
END;
$measure$;

\echo === №2 ДО: исходный SQL и исходные индексы ===
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM zaprosdvado;
\echo === №4 ДО: исходный SQL и исходные индексы ===
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM zaproschetyredo;

CREATE TEMP TABLE lab7rezultatyzamerov ON COMMIT DROP AS
SELECT * FROM pg_temp.lab7izmerit('before');

\echo === Создание индексов на тестовых таблицах ===
-- №2: требования, связанные с заказами.
CREATE INDEX lab7peredachapozakazu
    ON dokumentperedachi (zakazid)
    WHERE zakazid IS NOT NULL;

-- №4: документы передачи и приходные накладные за заданный период.
CREATE INDEX lab7peredachapodate
    ON dokumentperedachi (dataoformleniya);

CREATE INDEX lab7prihodpodate
    ON tovarnayanakladnaya (dataoperatsii)
    WHERE tipoperatsii = 'receipt';

ANALYZE dokumentperedachi, tovarnayanakladnaya;

\echo === №2 ПОСЛЕ: переписанный SQL и новые индексы ===
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM zaprosdvaposle;
\echo === №4 ПОСЛЕ: переписанный SQL и новые индексы ===
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM zaproschetyreposle;

INSERT INTO lab7rezultatyzamerov
SELECT * FROM pg_temp.lab7izmerit('after');

\echo === Проверка результатов ===
CREATE TEMP TABLE lab7proverka ON COMMIT DROP AS
WITH razlichiyazaprosadva AS (
    (SELECT * FROM zaprosdvado EXCEPT ALL SELECT * FROM zaprosdvaposle)
    UNION ALL
    (SELECT * FROM zaprosdvaposle EXCEPT ALL SELECT * FROM zaprosdvado)
),
razlichiyazaprosachetyre AS (
    (SELECT * FROM zaproschetyredo EXCEPT ALL SELECT * FROM zaproschetyreposle)
    UNION ALL
    (SELECT * FROM zaproschetyreposle EXCEPT ALL SELECT * FROM zaproschetyredo)
)
SELECT 2 AS nomerzaprosa, (SELECT COUNT(*) FROM zaprosdvado) AS strokdo,
       (SELECT COUNT(*) FROM zaprosdvaposle) AS strokposle, (SELECT COUNT(*) FROM razlichiyazaprosadva) AS razlichiya
UNION ALL
SELECT 4, (SELECT COUNT(*) FROM zaproschetyredo), (SELECT COUNT(*) FROM zaproschetyreposle),
       (SELECT COUNT(*) FROM razlichiyazaprosachetyre);

TABLE lab7proverka;

DO $check$
BEGIN
    IF EXISTS (SELECT 1 FROM lab7proverka WHERE razlichiya > 0) THEN
        RAISE EXCEPTION 'Результаты до и после оптимизации различаются';
    END IF;
END;
$check$;

SELECT nazvanie, chislozakazov, chislopolnostyuobsluzhennyhzakazov, chislozakazovbezperedach, chislodokumentovperedachi
FROM zaprosdvaposle ORDER BY torgovoepredpriyatieid;
SELECT nazvanietovara, "Январь", "Октябрь", "Ноябрь", "Декабрь", "Итого"
FROM zaproschetyreposle WHERE nazvanietovara IN ('Чайник', 'Товар без движений') ORDER BY nazvanietovara;

\echo === Пять замеров каждой версии ===
SELECT nomerzaprosa, versiyazaprosa, ARRAY_AGG(vremyavypolneniyams ORDER BY nomerzamera) AS vremyavypolneniyams,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY vremyavypolneniyams)::numeric, 3) AS medianams,
       MIN(obshchiebufery) AS minbuferov, MAX(obshchiebufery) AS maksbuferov
FROM lab7rezultatyzamerov
GROUP BY nomerzaprosa, versiyazaprosa
ORDER BY nomerzaprosa, versiyazaprosa DESC;

ROLLBACK;
