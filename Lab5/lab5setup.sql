-- Однократная установка после создания схемы ЛР4.
BEGIN;
BEGIN;
SET LOCAL search_path TO lab4, pg_catalog;
-- Одно требование может относиться к одному заказу этого предприятия.
-- Для старых документов без установленной связи оставляем NULL.
ALTER TABLE zakaz
    ADD CONSTRAINT zakazpredpriyatieunik UNIQUE (zakazid, torgovoepredpriyatieid);

ALTER TABLE dokumentperedachi
    ADD COLUMN zakazid integer,
    ADD CONSTRAINT peredachazakazpredpriyatiefk
        FOREIGN KEY (zakazid, torgovoepredpriyatieid)
        REFERENCES zakaz (zakazid, torgovoepredpriyatieid);

COMMENT ON COLUMN dokumentperedachi.zakazid IS
    'Заказ, к которому относится требование на отпуск. NULL означает, что связь не задана.';

-- Единый журнал для расчёта остатков. Расходная накладная и передача
-- в данных ЛР4 описывают один отпуск, поэтому здесь используем накладную.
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

COMMIT;
