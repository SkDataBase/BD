
BEGIN;
SET LOCAL search_path TO lab4, pg_catalog;

DO $demo$
DECLARE
    nomeravybrannyhperedach integer[];
    idvybrannogopredpriyatiya integer;
    iddemopostavshchika integer;
    iddemosotrudnika integer;
    vremyazakaza timestamp;
    idpolnogozakaza integer;
    idchastichnogozakaza integer;
BEGIN
    SELECT rc.torgovoepredpriyatieid INTO STRICT idvybrannogopredpriyatiya
    FROM torgovoepredpriyatie AS rc
    WHERE rc.nazvanie = 'Ангара Центр';

    SELECT ARRAY(
        SELECT d.dokumentperedachiid
        FROM dokumentperedachi AS d
        WHERE d.torgovoepredpriyatieid = idvybrannogopredpriyatiya
          AND d.zakazid IS NULL
          AND EXISTS (SELECT 1 FROM pozitsiyaperedachi AS i WHERE i.dokumentperedachiid = d.dokumentperedachiid)
        ORDER BY d.dataoformleniya DESC, d.dokumentperedachiid DESC
        LIMIT 3
    ) INTO nomeravybrannyhperedach;

    IF cardinality(nomeravybrannyhperedach) < 3 THEN
        RAISE EXCEPTION 'Для примера нужны три передачи со строками из генератора ЛР4';
    END IF;

    SELECT o.firmapostavshchikid, o.sotrudnikid
    INTO STRICT iddemopostavshchika, iddemosotrudnika
    FROM zakaz AS o
    WHERE o.torgovoepredpriyatieid = idvybrannogopredpriyatiya
    ORDER BY o.zakazid
    LIMIT 1;

    SELECT MIN(d.dataoformleniya) - INTERVAL '1 day' INTO vremyazakaza
    FROM dokumentperedachi AS d
    WHERE d.dokumentperedachiid = ANY(nomeravybrannyhperedach);

    INSERT INTO zakaz (torgovoepredpriyatieid, firmapostavshchikid, sotrudnikid, dataoformleniya)
    VALUES (idvybrannogopredpriyatiya, iddemopostavshchika, iddemosotrudnika, vremyazakaza)
    RETURNING zakazid INTO idpolnogozakaza;

    INSERT INTO pozitsiyazakaza (zakazid, artikul, kolichestvo, srokpostavki)
    SELECT idpolnogozakaza, i.artikul, SUM(i.kolichestvo), vremyazakaza::date + 7
    FROM pozitsiyaperedachi AS i
    WHERE i.dokumentperedachiid = ANY(nomeravybrannyhperedach[1:2])
    GROUP BY i.artikul;

    UPDATE dokumentperedachi AS d SET zakazid = idpolnogozakaza
    WHERE d.dokumentperedachiid = ANY(nomeravybrannyhperedach[1:2]);

    INSERT INTO zakaz (torgovoepredpriyatieid, firmapostavshchikid, sotrudnikid, dataoformleniya)
    VALUES (idvybrannogopredpriyatiya, iddemopostavshchika, iddemosotrudnika, vremyazakaza)
    RETURNING zakazid INTO idchastichnogozakaza;

    INSERT INTO pozitsiyazakaza (zakazid, artikul, kolichestvo, srokpostavki)
    SELECT idchastichnogozakaza, i.artikul, i.kolichestvo + 1, vremyazakaza::date + 7
    FROM pozitsiyaperedachi AS i
    WHERE i.dokumentperedachiid = nomeravybrannyhperedach[3];

    UPDATE dokumentperedachi AS d SET zakazid = idchastichnogozakaza
    WHERE d.dokumentperedachiid = nomeravybrannyhperedach[3];
END;
$demo$;

COMMIT;
