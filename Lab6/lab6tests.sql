-- Запуск после установки lab6.sql. Все тестовые строки откатываются.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path TO lab4, pg_catalog;

DO $tests$
DECLARE
    testovyyartikul constant text := 'LAB6-DEMO';
    a integer;
    b integer;
    c integer;
    predpriyatie integer;
    firmapostavshchik integer;
    menedzherpozakupkam integer;
    koordinator integer;
    dispetcher integer;
    zaveduyushchiy integer;
    testovyybrend integer;
    nomerzakaza integer;
    pervoeperemeshchenie integer;
    vtoroeperemeshchenie integer;
    pervayaperedacha integer;
    vtorayaperedacha integer;
    ispolzuemyyroditel integer;
    ispolzuemyypotomok integer;
    pustoyroditel integer;
    pustoypotomok integer;
    pustoylist integer;
    chislokategoriy bigint;
    prichinaotkaza text;
    zakazovdo bigint;
    peremeshcheniydo bigint;
BEGIN
    SELECT MIN(firmapostavshchikid) INTO firmapostavshchik FROM lab4.firmapostavshchik;
    SELECT MIN(brendid) INTO testovyybrend FROM lab4.brend;
    SELECT MIN(e.sotrudnikid) FILTER (WHERE p.nazvanie = 'Менеджер по закупкам'),
           MIN(e.sotrudnikid) FILTER (WHERE p.nazvanie = 'Координатор склада'),
           MIN(e.sotrudnikid) FILTER (WHERE p.nazvanie = 'Диспетчер'),
           MIN(e.sotrudnikid) FILTER (WHERE p.nazvanie = 'Заведующий складом')
    INTO menedzherpozakupkam, koordinator, dispetcher, zaveduyushchiy
    FROM lab4.sotrudnik AS e
    JOIN lab4.dolzhnost AS p USING (dolzhnostid);

    INSERT INTO sklad (zaveduyushchiyid, adres, vmestimost, zanyatyemesta)
    VALUES (zaveduyushchiy, 'ЛР6: склад А', 100, 0) RETURNING skladid INTO a;
    INSERT INTO sklad (zaveduyushchiyid, adres, vmestimost, zanyatyemesta)
    VALUES (zaveduyushchiy, 'ЛР6: склад Б', 100, 0) RETURNING skladid INTO b;
    INSERT INTO sklad (zaveduyushchiyid, adres, vmestimost, zanyatyemesta)
    VALUES (zaveduyushchiy, 'ЛР6: склад В', 100, 0) RETURNING skladid INTO c;

    INSERT INTO torgovoepredpriyatie (nazvanie, adres, spetsializatsiya)
    VALUES ('ЛР6: тестовое предприятие', 'Тестовый адрес', 'Тест')
    RETURNING torgovoepredpriyatieid INTO predpriyatie;

    INSERT INTO tovar (artikul, brendid, skladid, nazvanie)
    VALUES (testovyyartikul, testovyybrend, a, 'ЛР6: чайник для проверки');

    WITH prihody AS (
        INSERT INTO tovarnayanakladnaya (skladid, firmapostavshchikid, sotrudnikid, nomerdokumentapostavshchika, tipoperatsii, dataoperatsii)
        VALUES (a, firmapostavshchik, koordinator, 'LAB6-DEMO-A', 'receipt', LOCALTIMESTAMP),
               (b, firmapostavshchik, koordinator, 'LAB6-DEMO-B', 'receipt', LOCALTIMESTAMP)
        RETURNING tovarnayanakladnayaid
    )
    INSERT INTO pozitsiyanakladnoy (tovarnayanakladnayaid, artikul, kolichestvo)
    SELECT tovarnayanakladnayaid, testovyyartikul, 10 FROM prihody;

    INSERT INTO zakaz (torgovoepredpriyatieid, firmapostavshchikid, sotrudnikid, dataoformleniya)
    VALUES (predpriyatie, firmapostavshchik, menedzherpozakupkam, LOCALTIMESTAMP) RETURNING zakazid INTO nomerzakaza;
    INSERT INTO pozitsiyazakaza (zakazid, artikul, kolichestvo, srokpostavki)
    VALUES (nomerzakaza, testovyyartikul, 12, CURRENT_DATE);

    -- Триггер 1. Успех, отказ для пачки и ровно весь остаток.
    INSERT INTO dokumentperemeshcheniya (skladotpravitelid, skladpoluchatelid, sotrudnikid, dataoformleniya)
    VALUES (a, c, koordinator, LOCALTIMESTAMP) RETURNING dokumentperemeshcheniyaid INTO pervoeperemeshchenie;
    INSERT INTO pozitsiyaperemeshcheniya VALUES (pervoeperemeshchenie, testovyyartikul, 4);
    ASSERT (SELECT ostatok FROM lab6ostatki WHERE skladid = a AND artikul = testovyyartikul) = 6;
    RAISE NOTICE 'Т1 +: 4 ед. перемещены из 10.';

    INSERT INTO dokumentperemeshcheniya (skladotpravitelid, skladpoluchatelid, sotrudnikid, dataoformleniya)
    VALUES (a, b, koordinator, LOCALTIMESTAMP) RETURNING dokumentperemeshcheniyaid INTO pervoeperemeshchenie;
    INSERT INTO dokumentperemeshcheniya (skladotpravitelid, skladpoluchatelid, sotrudnikid, dataoformleniya)
    VALUES (a, c, koordinator, LOCALTIMESTAMP) RETURNING dokumentperemeshcheniyaid INTO vtoroeperemeshchenie;
    prichinaotkaza := NULL;
    BEGIN
        INSERT INTO pozitsiyaperemeshcheniya VALUES (pervoeperemeshchenie, testovyyartikul, 4), (vtoroeperemeshchenie, testovyyartikul, 3);
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS prichinaotkaza = CONSTRAINT_NAME;
    END;
    ASSERT prichinaotkaza IS NOT DISTINCT FROM 'lab6ostatokperemeshcheniya';
    ASSERT NOT EXISTS (SELECT 1 FROM pozitsiyaperemeshcheniya WHERE dokumentperemeshcheniyaid IN (pervoeperemeshchenie, vtoroeperemeshchenie));
    RAISE NOTICE 'Т1 −: пачка 4 + 3 отклонена при остатке 6.';

    INSERT INTO pozitsiyaperemeshcheniya VALUES (vtoroeperemeshchenie, testovyyartikul, 6);
    ASSERT (SELECT ostatok FROM lab6ostatki WHERE skladid = a AND artikul = testovyyartikul) = 0;
    RAISE NOTICE 'Т1 граница: можно переместить ровно весь остаток.';

    -- Триггер 2. Положительная передача, две причины отказа, граница заказа.
    INSERT INTO dokumentperedachi (skladid, torgovoepredpriyatieid, sotrudnikid, dataoformleniya)
    VALUES (c, predpriyatie, dispetcher, LOCALTIMESTAMP) RETURNING dokumentperedachiid INTO pervayaperedacha;
    INSERT INTO pozitsiyaperedachi VALUES (pervayaperedacha, testovyyartikul, 5, 0);
    ASSERT (SELECT ostatok FROM lab6ostatki WHERE skladid = c AND artikul = testovyyartikul) = 5;
    RAISE NOTICE 'Т2 +: передано 5 ед. из 12 заказанных.';

    INSERT INTO dokumentperedachi (skladid, torgovoepredpriyatieid, sotrudnikid, dataoformleniya)
    VALUES (c, predpriyatie, dispetcher, LOCALTIMESTAMP) RETURNING dokumentperedachiid INTO pervayaperedacha;
    prichinaotkaza := NULL;
    BEGIN
        INSERT INTO pozitsiyaperedachi VALUES (pervayaperedacha, testovyyartikul, 6, 0);
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS prichinaotkaza = CONSTRAINT_NAME;
    END;
    ASSERT prichinaotkaza IS NOT DISTINCT FROM 'lab6ostatokperedachi';
    RAISE NOTICE 'Т2 −: 6 ед. отклонены при остатке 5.';

    INSERT INTO dokumentperedachi (skladid, torgovoepredpriyatieid, sotrudnikid, dataoformleniya)
    VALUES (b, predpriyatie, dispetcher, LOCALTIMESTAMP) RETURNING dokumentperedachiid INTO pervayaperedacha;
    INSERT INTO dokumentperedachi (skladid, torgovoepredpriyatieid, sotrudnikid, dataoformleniya)
    VALUES (b, predpriyatie, dispetcher, LOCALTIMESTAMP) RETURNING dokumentperedachiid INTO vtorayaperedacha;
    prichinaotkaza := NULL;
    BEGIN
        INSERT INTO pozitsiyaperedachi VALUES (pervayaperedacha, testovyyartikul, 4, 0), (vtorayaperedacha, testovyyartikul, 4, 0);
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS prichinaotkaza = CONSTRAINT_NAME;
    END;
    ASSERT prichinaotkaza IS NOT DISTINCT FROM 'lab6limitperedachipozakazu';
    ASSERT NOT EXISTS (SELECT 1 FROM pozitsiyaperedachi WHERE dokumentperedachiid IN (pervayaperedacha, vtorayaperedacha));
    RAISE NOTICE 'Т2 −: пачка 4 + 4 отклонена, поскольку со второго склада уже передано 5 из 12.';

    INSERT INTO pozitsiyaperedachi VALUES (pervayaperedacha, testovyyartikul, 3, 0), (vtorayaperedacha, testovyyartikul, 4, 0);
    ASSERT (SELECT SUM(di.kolichestvo) FROM pozitsiyaperedachi AS di JOIN dokumentperedachi AS d USING (dokumentperedachiid)
            WHERE d.torgovoepredpriyatieid = predpriyatie AND di.artikul = testovyyartikul) = 12;
    RAISE NOTICE 'Т2 граница: 5 + 3 + 4 с разных складов равны 12 заказанным.';

    -- Процедура 1. Проверяем создание обоих документов и остаток.
    SELECT COUNT(*) INTO zakazovdo FROM zakaz WHERE torgovoepredpriyatieid = predpriyatie;
    SELECT COUNT(*) INTO peremeshcheniydo FROM dokumentperemeshcheniya WHERE skladotpravitelid = c AND skladpoluchatelid = b;

    CALL lab4.sozdatzakaziperemeshchenie('ЧАЙНИК для проверки', 1, predpriyatie);
    ASSERT (SELECT COUNT(*) FROM zakaz WHERE torgovoepredpriyatieid = predpriyatie) = zakazovdo + 1;
    ASSERT (SELECT COUNT(*) FROM dokumentperemeshcheniya WHERE skladotpravitelid = c AND skladpoluchatelid = b) = peremeshcheniydo + 1;
    ASSERT (SELECT ostatok FROM lab6ostatki WHERE skladid = c AND artikul = testovyyartikul) = 4;
    RAISE NOTICE 'П1 +: новый заказ и перемещение созданы.';

    BEGIN
        CALL lab4.sozdatzakaziperemeshchenie('ЧАЙНИК для проверки', 5, predpriyatie);
        RAISE EXCEPTION 'П1: ожидался отказ из-за нехватки товара';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;
    ASSERT (SELECT COUNT(*) FROM zakaz WHERE torgovoepredpriyatieid = predpriyatie) = zakazovdo + 1;
    ASSERT (SELECT COUNT(*) FROM dokumentperemeshcheniya WHERE skladotpravitelid = c AND skladpoluchatelid = b) = peremeshcheniydo + 1;
    RAISE NOTICE 'П1 −: заказ на 5 ед. не создан при остатке 4.';

    CALL lab4.sozdatzakaziperemeshchenie('чайник для проверки', 4, predpriyatie);
    ASSERT (SELECT ostatok FROM lab6ostatki WHERE skladid = c AND artikul = testovyyartikul) = 0;
    RAISE NOTICE 'П1 граница: заказано ровно 4 оставшихся единицы.';

    -- Процедура 2. Пустая ветка удаляется, используемая сохраняется.
    INSERT INTO kategoriyatovara (nazvanie) VALUES ('ЛР6: отдельно пустая') RETURNING kategoriyatovaraid INTO pustoylist;
    INSERT INTO kategoriyatovara (nazvanie) VALUES ('ЛР6: пустой родитель') RETURNING kategoriyatovaraid INTO pustoyroditel;
    INSERT INTO kategoriyatovara (nazvanie, roditelskayakategoriyaid)
    VALUES ('ЛР6: пустой потомок', pustoyroditel) RETURNING kategoriyatovaraid INTO pustoypotomok;
    INSERT INTO kategoriyatovara (nazvanie) VALUES ('ЛР6: используемый родитель') RETURNING kategoriyatovaraid INTO ispolzuemyyroditel;
    INSERT INTO kategoriyatovara (nazvanie, roditelskayakategoriyaid)
    VALUES ('ЛР6: категория товара', ispolzuemyyroditel) RETURNING kategoriyatovaraid INTO ispolzuemyypotomok;
    INSERT INTO tovarvkategorii VALUES (ispolzuemyypotomok, testovyyartikul);

    CALL lab4.udalitpustyekategorii();
    ASSERT NOT EXISTS (SELECT 1 FROM kategoriyatovara WHERE kategoriyatovaraid = pustoylist);
    RAISE NOTICE 'П2 +: пустая категория удалена.';
    ASSERT (SELECT COUNT(*) FROM kategoriyatovara WHERE kategoriyatovaraid IN (ispolzuemyyroditel, ispolzuemyypotomok)) = 2;
    RAISE NOTICE 'П2 −: категория с товаром и её родитель сохранены.';
    ASSERT NOT EXISTS (SELECT 1 FROM kategoriyatovara WHERE kategoriyatovaraid IN (pustoyroditel, pustoypotomok));
    SELECT COUNT(*) INTO chislokategoriy FROM kategoriyatovara;
    CALL lab4.udalitpustyekategorii();
    ASSERT (SELECT COUNT(*) FROM kategoriyatovara) = chislokategoriy;
    RAISE NOTICE 'П2 граница: пустая ветка удалена целиком, повторный вызов удалил 0 категорий.';

    RAISE NOTICE 'Все проверки пройдены.';
END;
$tests$;

ROLLBACK;
