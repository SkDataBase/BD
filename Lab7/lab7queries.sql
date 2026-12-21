\set ON_ERROR_STOP on

\if :{?lab7zagruzitpredstavleniya}
--Исходные версии
CREATE VIEW zaprosdvado AS
WITH itogipozakazam AS (
	SELECT o.torgovoepredpriyatieid, COUNT(DISTINCT o.zakazid) AS chislozakazov,
		COALESCE(SUM(i.kolichestvo), 0) AS zakazanoedinits
	FROM zakaz AS o
	LEFT JOIN pozitsiyazakaza AS i USING (zakazid)
	GROUP BY o.torgovoepredpriyatieid
),
itogipoperedacham AS (
	SELECT d.torgovoepredpriyatieid, COUNT(DISTINCT d.dokumentperedachiid) AS chislodokumentovperedachi,
		COALESCE(SUM(i.kolichestvo), 0) AS zatrebovanoedinits
	FROM dokumentperedachi AS d
	LEFT JOIN pozitsiyaperedachi AS i USING (dokumentperedachiid)
	GROUP BY d.torgovoepredpriyatieid
),
zakazysperedachami AS (
	SELECT DISTINCT zakazid
	FROM dokumentperedachi
	WHERE zakazid IS NOT NULL
),
zatrebovanopotovaram AS (
	SELECT d.zakazid, i.artikul, SUM(i.kolichestvo) AS zatrebovanoedinits
	FROM dokumentperedachi AS d
	JOIN pozitsiyaperedachi AS i USING (dokumentperedachiid)
	WHERE d.zakazid IS NOT NULL
	GROUP BY d.zakazid, i.artikul
),
polnostyuobsluzhennyezakazy AS (
	SELECT o.zakazid
	FROM zakaz AS o
	JOIN pozitsiyazakaza AS i USING (zakazid)
	JOIN zakazysperedachami AS l USING (zakazid)
	LEFT JOIN zatrebovanopotovaram AS r ON r.zakazid = o.zakazid AND r.artikul = i.artikul
	GROUP BY o.zakazid
	HAVING BOOL_AND(COALESCE(r.zatrebovanoedinits, 0) >= i.kolichestvo)
),
itogipostatusamzakazov AS (
	SELECT o.torgovoepredpriyatieid,
		COUNT(c.zakazid) AS chislopolnostyuobsluzhennyhzakazov,
		COUNT(*) FILTER (WHERE l.zakazid IS NULL) AS chislozakazovbezperedach
	FROM zakaz AS o
	LEFT JOIN zakazysperedachami AS l USING (zakazid)
	LEFT JOIN polnostyuobsluzhennyezakazy AS c USING (zakazid)
	GROUP BY o.torgovoepredpriyatieid
)
SELECT rc.torgovoepredpriyatieid, rc.nazvanie, rc.adres, rc.spetsializatsiya,
	COALESCE(o.chislozakazov, 0) AS chislozakazov,
	COALESCE(o.zakazanoedinits, 0) AS zakazanoedinits,
	COALESCE(r.chislodokumentovperedachi, 0) AS chislodokumentovperedachi,
	COALESCE(r.zatrebovanoedinits, 0) AS zatrebovanoedinits,
	COALESCE(s.chislopolnostyuobsluzhennyhzakazov, 0) AS chislopolnostyuobsluzhennyhzakazov,
	COALESCE(s.chislozakazovbezperedach, 0) AS chislozakazovbezperedach
FROM torgovoepredpriyatie AS rc
LEFT JOIN itogipozakazam AS o USING (torgovoepredpriyatieid)
LEFT JOIN itogipoperedacham AS r USING (torgovoepredpriyatieid)
LEFT JOIN itogipostatusamzakazov AS s USING (torgovoepredpriyatieid)
ORDER BY rc.torgovoepredpriyatieid;

CREATE VIEW zaproschetyredo AS
WITH operatsiistovarom AS (
	SELECT artikul, datadvizheniya, izmenenie
	FROM dvizhenietovara
	WHERE tipdvizheniya IN ('receipt', 'transfer_in', 'transfer_out')
		AND datadvizheniya >= DATE '2024-01-01' AND datadvizheniya < DATE '2025-01-01'
	UNION ALL
	SELECT i.artikul, d.dataoformleniya, -i.kolichestvo
	FROM dokumentperedachi AS d
	JOIN pozitsiyaperedachi AS i USING (dokumentperedachiid)
	WHERE d.dataoformleniya >= DATE '2024-01-01' AND d.dataoformleniya < DATE '2025-01-01'
),
mesyatsy AS (
	SELECT generate_series(1, 12) AS nomermesyatsa
),
itogipomesyatsam AS (
	SELECT artikul, EXTRACT(MONTH FROM datadvizheniya)::integer AS nomermesyatsa, SUM(izmenenie) AS izmeneniezamesyats
	FROM operatsiistovarom
	GROUP BY artikul, EXTRACT(MONTH FROM datadvizheniya)::integer
),
nakopitelnyeitogi AS (
	SELECT p.artikul, m.nomermesyatsa,
		SUM(COALESCE(a.izmeneniezamesyats, 0)) OVER (
			PARTITION BY p.artikul ORDER BY m.nomermesyatsa
			ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
		   ) AS nakoplennoeizmenenie
	FROM tovar AS p
	CROSS JOIN mesyatsy AS m
	LEFT JOIN itogipomesyatsam AS a ON a.artikul = p.artikul AND a.nomermesyatsa = m.nomermesyatsa
),
mesyachnyeizmeneniya AS (
	SELECT artikul, nomermesyatsa,
		nakoplennoeizmenenie - LAG(nakoplennoeizmenenie, 1, 0::numeric) OVER (
			PARTITION BY artikul ORDER BY nomermesyatsa
			) AS izmeneniezamesyats
	FROM nakopitelnyeitogi
)
SELECT p.nazvanie AS nazvanietovara,
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 1) AS "Январь",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 2) AS "Февраль",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 3) AS "Март",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 4) AS "Апрель",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 5) AS "Май",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 6) AS "Июнь",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 7) AS "Июль",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 8) AS "Август",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 9) AS "Сентябрь",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 10) AS "Октябрь",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 11) AS "Ноябрь",
	MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 12) AS "Декабрь",
	SUM(m.izmeneniezamesyats) AS "Итого"
FROM tovar AS p
JOIN mesyachnyeizmeneniya AS m USING (artikul)
GROUP BY p.artikul, p.nazvanie
ORDER BY p.nazvanie, p.artikul;

\set lab7prefikszaprosadva 'CREATE VIEW zaprosdvaposle AS'
\set lab7prefikszaprosachetyre 'CREATE VIEW zaproschetyreposle AS'
\else
\pset pager off
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL search_path TO lab4, pg_catalog;
\set lab7prefikszaprosadva
\set lab7prefikszaprosachetyre
\endif

--2 оптимизация
\if :{?lab7zagruzitpredstavleniya}
\else
\echo 2. Работа торговых предприятий
\endif
:lab7prefikszaprosadva
WITH zakazysperedachami AS (
	SELECT zakazid
	FROM dokumentperedachi
	WHERE zakazid IS NOT NULL
	GROUP BY zakazid
),
zatrebovanopotovaram AS (
	SELECT d.zakazid, i.artikul, SUM(i.kolichestvo) AS zatrebovanoedinits
	FROM dokumentperedachi AS d
	JOIN pozitsiyaperedachi AS i USING (dokumentperedachiid)
	WHERE d.zakazid IS NOT NULL
	GROUP BY d.zakazid, i.artikul
),
svodkapozakazu AS (
	SELECT o.torgovoepredpriyatieid, o.zakazid,
		SUM(i.kolichestvo) AS zakazanoedinits,
		l.zakazid IS NOT NULL AS estperedacha,
		BOOL_AND(COALESCE(r.zatrebovanoedinits, 0) >= i.kolichestvo) AS polnostyupokryt
	FROM zakaz AS o
	LEFT JOIN pozitsiyazakaza AS i USING (zakazid)
	LEFT JOIN zakazysperedachami AS l USING (zakazid)
	LEFT JOIN zatrebovanopotovaram AS r ON r.zakazid = o.zakazid AND r.artikul = i.artikul
	GROUP BY o.zakazid, o.torgovoepredpriyatieid, l.zakazid
),
itogipozakazam AS (
	SELECT torgovoepredpriyatieid, COUNT(*) AS chislozakazov,
		COALESCE(SUM(zakazanoedinits), 0)::bigint AS zakazanoedinits,
		COUNT(*) FILTER (WHERE estperedacha AND polnostyupokryt) AS chislopolnostyuobsluzhennyhzakazov,
		COUNT(*) FILTER (WHERE NOT estperedacha) AS chislozakazovbezperedach
	FROM svodkapozakazu
	GROUP BY torgovoepredpriyatieid
),
edinitsyperedachi AS (
	SELECT dokumentperedachiid, SUM(kolichestvo) AS zatrebovanoedinits
	FROM pozitsiyaperedachi
	GROUP BY dokumentperedachiid
),
itogipoperedacham AS (
	SELECT d.torgovoepredpriyatieid, COUNT(*) AS chislodokumentovperedachi,
		COALESCE(SUM(i.zatrebovanoedinits), 0)::bigint AS zatrebovanoedinits
	FROM dokumentperedachi AS d
	LEFT JOIN edinitsyperedachi AS i USING (dokumentperedachiid)
	GROUP BY d.torgovoepredpriyatieid
)
SELECT rc.torgovoepredpriyatieid, rc.nazvanie, rc.adres, rc.spetsializatsiya,
	COALESCE(o.chislozakazov, 0) AS chislozakazov,
	COALESCE(o.zakazanoedinits, 0) AS zakazanoedinits,
	COALESCE(r.chislodokumentovperedachi, 0) AS chislodokumentovperedachi,
	COALESCE(r.zatrebovanoedinits, 0) AS zatrebovanoedinits,
	COALESCE(o.chislopolnostyuobsluzhennyhzakazov, 0) AS chislopolnostyuobsluzhennyhzakazov,
	COALESCE(o.chislozakazovbezperedach, 0) AS chislozakazovbezperedach
FROM torgovoepredpriyatie AS rc
LEFT JOIN itogipozakazam AS o USING (torgovoepredpriyatieid)
LEFT JOIN itogipoperedacham AS r USING (torgovoepredpriyatieid)
ORDER BY rc.torgovoepredpriyatieid;

--4 оптимизация
\if :{?lab7zagruzitpredstavleniya}
\else
\echo 4. Изменение количества товаров по месяцам 2024 года
\endif
:lab7prefikszaprosachetyre
WITH operatsiistovarom AS (
	SELECT i.artikul, d.dataoperatsii AS datadvizheniya, i.kolichestvo AS izmenenie
	FROM tovarnayanakladnaya AS d
	JOIN pozitsiyanakladnoy AS i USING (tovarnayanakladnayaid)
	WHERE d.tipoperatsii = 'receipt'
		AND d.dataoperatsii >= DATE '2024-01-01' AND d.dataoperatsii < DATE '2025-01-01'
	UNION ALL
	SELECT i.artikul, d.dataoformleniya, -i.kolichestvo
	FROM dokumentperedachi AS d
	JOIN pozitsiyaperedachi AS i USING (dokumentperedachiid)
	WHERE d.dataoformleniya >= DATE '2024-01-01' AND d.dataoformleniya < DATE '2025-01-01'
),
itogipomesyatsam AS (
	SELECT artikul, EXTRACT(MONTH FROM datadvizheniya)::integer AS nomermesyatsa,
		SUM(izmenenie)::numeric AS izmeneniezamesyats
	FROM operatsiistovarom
	GROUP BY artikul, EXTRACT(MONTH FROM datadvizheniya)::integer
)
SELECT p.nazvanie AS nazvanietovara,
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 1), 0) AS "Январь",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 2), 0) AS "Февраль",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 3), 0) AS "Март",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 4), 0) AS "Апрель",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 5), 0) AS "Май",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 6), 0) AS "Июнь",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 7), 0) AS "Июль",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 8), 0) AS "Август",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 9), 0) AS "Сентябрь",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 10), 0) AS "Октябрь",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 11), 0) AS "Ноябрь",
	COALESCE(MAX(m.izmeneniezamesyats) FILTER (WHERE m.nomermesyatsa = 12), 0) AS "Декабрь",
	COALESCE(SUM(m.izmeneniezamesyats), 0) AS "Итого"
FROM tovar AS p
LEFT JOIN itogipomesyatsam AS m USING (artikul)
GROUP BY p.artikul, p.nazvanie
ORDER BY p.nazvanie, p.artikul;

\unset lab7prefikszaprosadva
\unset lab7prefikszaprosachetyre
\if :{?lab7zagruzitpredstavleniya}
\else
COMMIT;
\endif
