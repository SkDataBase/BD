\set ON_ERROR_STOP on
\pset pager off

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL search_path TO lab4, pg_catalog;

\echo Задание 1
WITH granitsyperioda AS (
	SELECT LOCALTIMESTAMP AS momentrascheta
),
itogiposkladam AS (
	SELECT m.skladid,
		SUM(m.izmenenie) AS tekushchiyostatok,
		SUM(m.izmenenie) FILTER (
			WHERE m.tipdvizheniya = 'receipt' AND m.datadvizheniya >= date_trunc('year', b.momentrascheta)
		) AS postupilosnachalagoda,
		SUM(-m.izmenenie) FILTER (
			WHERE m.tipdvizheniya = 'issue' AND m.datadvizheniya >= date_trunc('year', b.momentrascheta)
		) AS otpushchenosnachalagoda
	FROM dvizhenietovara AS m
	CROSS JOIN granitsyperioda AS b
	WHERE m.datadvizheniya <= b.momentrascheta
	GROUP BY m.skladid
),
poslednetrebovanie AS (
	SELECT d.skladid, MAX(d.dataoformleniya) AS poslednyayadataoformleniya
	FROM dokumentperedachi AS d
	CROSS JOIN granitsyperioda AS b
	WHERE d.dataoformleniya <= b.momentrascheta
	GROUP BY d.skladid
)
SELECT w.skladid, w.adres, e.fio AS zaveduyushchiy,
	w.vmestimost, w.zanyatyemesta,
	COALESCE(t.tekushchiyostatok, 0) AS tekushchiyostatok,
	COALESCE(t.postupilosnachalagoda, 0) AS postupilosnachalagoda,
	COALESCE(t.otpushchenosnachalagoda, 0) AS otpushchenosnachalagoda,
	l.poslednyayadataoformleniya AS dataposlednegotrebovaniya
FROM sklad AS w
JOIN sotrudnik AS e ON e.sotrudnikid = w.zaveduyushchiyid
LEFT JOIN itogiposkladam AS t USING (skladid)
LEFT JOIN poslednetrebovanie AS l USING (skladid)
ORDER BY w.skladid;

\echo Задание 2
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

\echo Задание 3
WITH granitsyperioda AS (
	SELECT LOCALTIMESTAMP AS momentrascheta
),
reytingpoostatku AS (
	SELECT m.artikul, SUM(m.izmenenie) AS tekushchiyostatok,
		DENSE_RANK() OVER (ORDER BY SUM(m.izmenenie) DESC) AS mestopoostatku
	FROM dvizhenietovara AS m
	CROSS JOIN granitsyperioda AS b
	WHERE m.datadvizheniya <= b.momentrascheta
	GROUP BY m.artikul
	HAVING SUM(m.izmenenie) > 0
),
kategoriitovara AS (
	SELECT pc.artikul, STRING_AGG(DISTINCT c.nazvanie, ', ' ORDER BY c.nazvanie) AS nazvaniyakategoriy
	FROM tovarvkategorii AS pc
	JOIN kategoriyatovara AS c USING (kategoriyatovaraid)
	GROUP BY pc.artikul
),
zakazy AS (
	SELECT i.artikul, COUNT(DISTINCT o.torgovoepredpriyatieid) AS chislozakazavshihpredpriyatiy,
		SUM(i.kolichestvo) AS zakazanoedinits
	FROM pozitsiyazakaza AS i
	JOIN zakaz AS o USING (zakazid)
	CROSS JOIN granitsyperioda AS b
	WHERE o.dataoformleniya <= b.momentrascheta
	GROUP BY i.artikul
),
peremeshcheniya AS (
	SELECT i.artikul, SUM(i.kolichestvo) AS peremeshchenoedinits
	FROM pozitsiyaperemeshcheniya AS i
	JOIN dokumentperemeshcheniya AS t USING (dokumentperemeshcheniyaid)
	CROSS JOIN granitsyperioda AS b
	WHERE t.dataoformleniya <= b.momentrascheta
	GROUP BY i.artikul
),
peredachi AS (
	SELECT i.artikul, SUM(i.kolichestvo) AS peredanoedinits
	FROM pozitsiyaperedachi AS i
	JOIN dokumentperedachi AS d USING (dokumentperedachiid)
	CROSS JOIN granitsyperioda AS b
	WHERE d.dataoformleniya <= b.momentrascheta
	GROUP BY i.artikul
)
SELECT p.nazvanie AS nazvanietovara, c.nazvaniyakategoriy, s.tekushchiyostatok,
	COALESCE(o.chislozakazavshihpredpriyatiy, 0) AS chislozakazavshihpredpriyatiy,
	COALESCE(o.zakazanoedinits, 0) AS zakazanoedinits,
	COALESCE(t.peremeshchenoedinits, 0) AS peremeshchenoedinits,
	COALESCE(d.peredanoedinits, 0) AS peredanoedinits
FROM reytingpoostatku AS s
JOIN tovar AS p USING (artikul)
LEFT JOIN kategoriitovara AS c USING (artikul)
LEFT JOIN zakazy AS o USING (artikul)
LEFT JOIN peremeshcheniya AS t USING (artikul)
LEFT JOIN peredachi AS d USING (artikul)
WHERE s.mestopoostatku = 1
ORDER BY p.nazvanie, p.artikul;

\echo Задание 4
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

\echo Задание 5
WITH potokimezhduskladami AS (
	SELECT t.skladotpravitelid,
			t.skladpoluchatelid,
			SUM(i.kolichestvo) AS edinits
	FROM dokumentperemeshcheniya AS t
	JOIN pozitsiyaperemeshcheniya AS i USING (dokumentperemeshcheniyaid)
	WHERE t.dataoformleniya >= DATE '2024-01-01'
		AND t.dataoformleniya < DATE '2025-01-01'
	GROUP BY t.skladotpravitelid, t.skladpoluchatelid
)
SELECT concat('[', s.skladid, '] ', s.adres) AS "Склад-источник",
		concat('[', d.skladid, '] ', d.adres) AS skladpoluchatel,
		COALESCE(f.edinits, 0) AS edinits,
		d.skladid AS nomerskladapoluchatelya
FROM sklad AS s
CROSS JOIN sklad AS d
LEFT JOIN potokimezhduskladami AS f
	ON f.skladotpravitelid = s.skladid
	AND f.skladpoluchatelid = d.skladid
ORDER BY s.skladid, d.skladid
\crosstabview 1 2 3 4

COMMIT;
