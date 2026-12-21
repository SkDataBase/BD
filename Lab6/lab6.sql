\set ON_ERROR_STOP on
BEGIN;
CREATE OR REPLACE VIEW lab4.lab6ostatki AS
WITH dvizheniya AS (
	SELECT i.skladid, ii.artikul, ii.kolichestvo AS izmenenie
	FROM lab4.tovarnayanakladnaya AS i
	JOIN lab4.pozitsiyanakladnoy AS ii USING (tovarnayanakladnayaid)
	WHERE i.tipoperatsii = 'receipt'
	UNION ALL
	SELECT d.skladid, di.artikul, -di.kolichestvo
	FROM lab4.dokumentperedachi AS d
	JOIN lab4.pozitsiyaperedachi AS di USING (dokumentperedachiid)
	UNION ALL
	SELECT side.skladid, ti.artikul, side.izmenenie
	FROM lab4.dokumentperemeshcheniya AS t
	JOIN lab4.pozitsiyaperemeshcheniya AS ti USING (dokumentperemeshcheniyaid)
	CROSS JOIN LATERAL (
		VALUES (t.skladotpravitelid, -ti.kolichestvo),
			   (t.skladpoluchatelid, ti.kolichestvo)
	) AS side(skladid, izmenenie)
)
SELECT skladid, artikul, SUM(izmenenie) AS ostatok
FROM dvizheniya
GROUP BY skladid, artikul;

--Триггер 1
CREATE OR REPLACE FUNCTION lab4.proveritostatokperemeshcheniya()
RETURNS trigger LANGUAGE plpgsql
AS $function$
DECLARE
	oshibka record;
BEGIN
	PERFORM pg_advisory_xact_lock(60413, 1);
	WITH zatronutye AS (
		SELECT t.skladotpravitelid AS skladid, n.artikul
		FROM novyepozitsii AS n
		JOIN lab4.dokumentperemeshcheniya AS t USING (dokumentperemeshcheniyaid)
		GROUP BY t.skladotpravitelid, n.artikul
	),
	postupleniyavpakete AS (
		SELECT t.skladpoluchatelid AS skladid, n.artikul, SUM(n.kolichestvo) AS kolichestvo
		FROM novyepozitsii AS n
		JOIN lab4.dokumentperemeshcheniya AS t USING (dokumentperemeshcheniyaid)
		GROUP BY t.skladpoluchatelid, n.artikul
	)
	SELECT a.skladid, a.artikul,
		COALESCE(s.ostatok, 0) - COALESCE(b.kolichestvo, 0) AS balans
	INTO oshibka
	FROM zatronutye AS a
	LEFT JOIN lab4.lab6ostatki AS s USING (skladid, artikul)
	LEFT JOIN postupleniyavpakete AS b USING (skladid, artikul)

	WHERE COALESCE(s.ostatok, 0) < COALESCE(b.kolichestvo, 0)
	ORDER BY a.skladid, a.artikul
	LIMIT 1;

	IF FOUND THEN
		RAISE EXCEPTION USING
			ERRCODE = '23514',
			CONSTRAINT = 'lab6ostatokperemeshcheniya',
			MESSAGE = format('Перемещение невозможно: склад %s, товар %s, не хватает %s ед.', oshibka.skladid, oshibka.artikul, -oshibka.balans);
	END IF;
	RETURN NULL;
END;
$function$;
DROP TRIGGER IF EXISTS lab6proverkaperemeshcheniya ON lab4.pozitsiyaperemeshcheniya;
CREATE TRIGGER lab6proverkaperemeshcheniya
AFTER INSERT ON lab4.pozitsiyaperemeshcheniya
REFERENCING NEW TABLE AS novyepozitsii
FOR EACH STATEMENT
EXECUTE FUNCTION lab4.proveritostatokperemeshcheniya();

--Триггер 2
CREATE OR REPLACE FUNCTION lab4.proveritlimityperedachi()
RETURNS trigger LANGUAGE plpgsql
AS $function$
DECLARE
	oshibka record;
BEGIN
	PERFORM pg_advisory_xact_lock(60413, 1);

	SELECT d.skladid, n.artikul, COALESCE(s.ostatok, 0) AS balans
	INTO oshibka
	FROM novyepozitsii AS n
	JOIN lab4.dokumentperedachi AS d USING (dokumentperedachiid)
	LEFT JOIN lab4.lab6ostatki AS s ON s.skladid = d.skladid AND s.artikul = n.artikul
	WHERE COALESCE(s.ostatok, 0) < 0
	ORDER BY d.skladid, n.artikul
	LIMIT 1;
	IF FOUND THEN
		RAISE EXCEPTION USING
			ERRCODE = '23514',
			CONSTRAINT = 'lab6ostatokperedachi',
			MESSAGE = format('Передача невозможна: склад %s, товар %s, не хватает %s ед.', oshibka.skladid, oshibka.artikul, -oshibka.balans);
	END IF;
	WITH zatronutye AS (
		SELECT DISTINCT d.torgovoepredpriyatieid, n.artikul
		FROM novyepozitsii AS n
		JOIN lab4.dokumentperedachi AS d USING (dokumentperedachiid)
	),
	zakazano AS (
		SELECT o.torgovoepredpriyatieid, oi.artikul, SUM(oi.kolichestvo) AS kolichestvo
		FROM zatronutye AS a
		JOIN lab4.zakaz AS o USING (torgovoepredpriyatieid)
		JOIN lab4.pozitsiyazakaza AS oi ON oi.zakazid = o.zakazid AND oi.artikul = a.artikul
		GROUP BY o.torgovoepredpriyatieid, oi.artikul
	),
	peredano AS (
		SELECT d.torgovoepredpriyatieid, di.artikul, SUM(di.kolichestvo) AS kolichestvo
		FROM zatronutye AS a
		JOIN lab4.dokumentperedachi AS d USING (torgovoepredpriyatieid)
		JOIN lab4.pozitsiyaperedachi AS di ON di.dokumentperedachiid = d.dokumentperedachiid AND di.artikul = a.artikul
		GROUP BY d.torgovoepredpriyatieid, di.artikul
	)
	SELECT t.torgovoepredpriyatieid, t.artikul, t.kolichestvo AS peredano,
		COALESCE(o.kolichestvo, 0) AS zakazano
	INTO oshibka
	FROM peredano AS t
	LEFT JOIN zakazano AS o USING (torgovoepredpriyatieid, artikul)
	WHERE t.kolichestvo > COALESCE(o.kolichestvo, 0)
	ORDER BY t.torgovoepredpriyatieid, t.artikul
	LIMIT 1;
	IF FOUND THEN
		RAISE EXCEPTION USING
			ERRCODE = '23514',
			CONSTRAINT = 'lab6limitperedachipozakazu',
			MESSAGE = format('Превышен объём заказа: предприятие %s, товар %s, передано %s, заказано %s.',
				oshibka.torgovoepredpriyatieid, oshibka.artikul, oshibka.peredano, oshibka.zakazano);
	END IF;
	RETURN NULL;
END;
$function$;
DROP TRIGGER IF EXISTS lab6proverkaperedachi ON lab4.pozitsiyaperedachi;
CREATE TRIGGER lab6proverkaperedachi
AFTER INSERT ON lab4.pozitsiyaperedachi
REFERENCING NEW TABLE AS novyepozitsii
FOR EACH STATEMENT
EXECUTE FUNCTION lab4.proveritlimityperedachi();

--Процедура 1
CREATE OR REPLACE PROCEDURE lab4.sozdatzakaziperemeshchenie(
	chastnazvaniya text,
	trebuemoekolichestvo integer,
	idpredpriyatiya integer
)
LANGUAGE plpgsql
AS $procedure$
DECLARE
	idskladapoluchatelya integer;
	idskladaotpravitelya integer;
	vybrannyyartikul text;
	idvybrannogopostavshchika integer;
	idmenedzherapozakupkam integer;
	idkoordinatora integer;
	idnovogozakaza integer;
	idnovogoperemeshcheniya integer;
BEGIN
	IF chastnazvaniya IS NULL OR btrim(chastnazvaniya) = '' OR trebuemoekolichestvo IS NULL OR trebuemoekolichestvo <= 0 THEN
		RAISE EXCEPTION 'Укажите непустую часть названия и положительное количество'
			USING ERRCODE = '22023';
	END IF;
	IF NOT EXISTS (SELECT 1 FROM lab4.torgovoepredpriyatie WHERE torgovoepredpriyatieid = idpredpriyatiya) THEN
		RAISE EXCEPTION 'Предприятие % не найдено', idpredpriyatiya USING ERRCODE = '22023';
	END IF;
	PERFORM pg_advisory_xact_lock(60413, 1);
	SELECT d.skladid INTO idskladapoluchatelya
	FROM lab4.dokumentperedachi AS d
	WHERE d.torgovoepredpriyatieid = idpredpriyatiya
	  AND EXISTS (SELECT 1 FROM lab4.pozitsiyaperedachi AS i WHERE i.dokumentperedachiid = d.dokumentperedachiid)
	ORDER BY d.dataoformleniya DESC, d.dokumentperedachiid DESC
	LIMIT 1;
	IF NOT FOUND THEN
		RAISE EXCEPTION 'У предприятия % нет предыдущей передачи для выбора склада назначения', idpredpriyatiya
			USING ERRCODE = '22023';
	END IF;
	SELECT s.skladid, s.artikul INTO idskladaotpravitelya, vybrannyyartikul
	FROM lab4.lab6ostatki AS s
	JOIN lab4.tovar AS p USING (artikul)
	WHERE s.skladid <> idskladapoluchatelya
		AND s.ostatok >= trebuemoekolichestvo
		AND strpos(lower(p.nazvanie), lower(btrim(chastnazvaniya))) > 0
	ORDER BY s.ostatok DESC, s.skladid, s.artikul
	LIMIT 1;
	IF NOT FOUND THEN
		RAISE EXCEPTION 'Товар с названием «%» в количестве % не найден',
						chastnazvaniya, trebuemoekolichestvo USING ERRCODE = '23514';
	END IF;
	SELECT i.firmapostavshchikid INTO idvybrannogopostavshchika
	FROM lab4.tovarnayanakladnaya AS i
	JOIN lab4.pozitsiyanakladnoy AS ii USING (tovarnayanakladnayaid)
	WHERE i.tipoperatsii = 'receipt' AND ii.artikul = vybrannyyartikul
	ORDER BY i.dataoperatsii DESC, i.tovarnayanakladnayaid DESC
	LIMIT 1;
	SELECT MIN(e.sotrudnikid) FILTER (WHERE p.nazvanie = 'Менеджер по закупкам'),
		MIN(e.sotrudnikid) FILTER (WHERE p.nazvanie = 'Координатор склада')
	INTO idmenedzherapozakupkam, idkoordinatora
	FROM lab4.sotrudnik AS e
	JOIN lab4.dolzhnost AS p USING (dolzhnostid);

	IF idvybrannogopostavshchika IS NULL OR idmenedzherapozakupkam IS NULL OR idkoordinatora IS NULL THEN
		RAISE EXCEPTION 'Не хватает сотрудников'
			USING ERRCODE = '22023';
	END IF;
	INSERT INTO lab4.zakaz (torgovoepredpriyatieid, firmapostavshchikid, sotrudnikid, dataoformleniya)
	VALUES (idpredpriyatiya, idvybrannogopostavshchika, idmenedzherapozakupkam, LOCALTIMESTAMP)
	RETURNING zakazid INTO idnovogozakaza;
	INSERT INTO lab4.pozitsiyazakaza (zakazid, artikul, kolichestvo, srokpostavki)
	VALUES (idnovogozakaza, vybrannyyartikul, trebuemoekolichestvo, CURRENT_DATE);
	INSERT INTO lab4.dokumentperemeshcheniya (skladotpravitelid, skladpoluchatelid, sotrudnikid, dataoformleniya)
	VALUES (idskladaotpravitelya, idskladapoluchatelya, idkoordinatora, LOCALTIMESTAMP)
	RETURNING dokumentperemeshcheniyaid INTO idnovogoperemeshcheniya;
	INSERT INTO lab4.pozitsiyaperemeshcheniya (dokumentperemeshcheniyaid, artikul, kolichestvo)
	VALUES (idnovogoperemeshcheniya, vybrannyyartikul, trebuemoekolichestvo);
	RAISE NOTICE 'Заказ № %, перемещение № %: % ед. товара % со склада % на склад %.',
				idnovogozakaza, idnovogoperemeshcheniya, trebuemoekolichestvo, vybrannyyartikul, idskladaotpravitelya, idskladapoluchatelya;
END;
$procedure$;

--Процедура 2
CREATE OR REPLACE PROCEDURE lab4.udalitpustyekategorii()
LANGUAGE plpgsql
AS $procedure$
DECLARE
	udalennayakategoriya record;
	chisloudalennyh integer := 0;
BEGIN
	FOR udalennayakategoriya IN
		WITH RECURSIVE ispolzuemyekategorii(kategoriyatovaraid) AS (
			SELECT pc.kategoriyatovaraid FROM lab4.tovarvkategorii AS pc
			UNION
			SELECT c.roditelskayakategoriyaid
			FROM lab4.kategoriyatovara AS c
			JOIN ispolzuemyekategorii AS u USING (kategoriyatovaraid)
			WHERE c.roditelskayakategoriyaid IS NOT NULL
		),
		udalennye AS (
			DELETE FROM lab4.kategoriyatovara AS c
			WHERE NOT EXISTS (SELECT 1 FROM ispolzuemyekategorii AS u WHERE u.kategoriyatovaraid = c.kategoriyatovaraid)
			RETURNING c.kategoriyatovaraid, c.nazvanie
		)
		SELECT nazvanie FROM udalennye ORDER BY nazvanie, kategoriyatovaraid
	LOOP
		RAISE NOTICE 'Удалена категория: %', udalennayakategoriya.nazvanie;
		chisloudalennyh := chisloudalennyh + 1;
	END LOOP;
	RAISE NOTICE 'Всего удалено категорий: %', chisloudalennyh;
END;
$procedure$;
COMMIT;
