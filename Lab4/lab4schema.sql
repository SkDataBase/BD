CREATE SCHEMA lab4;
SET search_path TO lab4, pg_catalog;

CREATE TABLE dolzhnost (
	dolzhnostid integer GENERATED ALWAYS AS IDENTITY,
	nazvanie text NOT NULL,
	PRIMARY KEY (dolzhnostid)
);

CREATE TABLE sotrudnik (
	sotrudnikid integer GENERATED ALWAYS AS IDENTITY,
	dolzhnostid integer NOT NULL REFERENCES dolzhnost ON UPDATE CASCADE ON DELETE RESTRICT,
	fio text NOT NULL,
	PRIMARY KEY (sotrudnikid)
);

CREATE TABLE torgovoepredpriyatie (
	torgovoepredpriyatieid integer GENERATED ALWAYS AS IDENTITY,
	nazvanie text NOT NULL,
	adres text NOT NULL,
	spetsializatsiya text NOT NULL,
	PRIMARY KEY (torgovoepredpriyatieid)
);

CREATE TABLE brend (
	brendid integer GENERATED ALWAYS AS IDENTITY,
	nazvanie text NOT NULL,
	PRIMARY KEY (brendid)
);

CREATE TABLE kategoriyatovara (
	kategoriyatovaraid integer GENERATED ALWAYS AS IDENTITY,
	roditelskayakategoriyaid integer REFERENCES kategoriyatovara ON UPDATE CASCADE ON DELETE SET NULL,
	nazvanie text NOT NULL,
	PRIMARY KEY (kategoriyatovaraid),
	CHECK (roditelskayakategoriyaid <> kategoriyatovaraid)
);

CREATE TABLE liniyatovara (
	liniyatovaraid integer GENERATED ALWAYS AS IDENTITY,
	brendid integer NOT NULL REFERENCES brend ON UPDATE CASCADE ON DELETE RESTRICT,
	nazvanie text NOT NULL,
	PRIMARY KEY (liniyatovaraid)
);

CREATE TABLE sklad (
	skladid integer GENERATED ALWAYS AS IDENTITY,
	zaveduyushchiyid integer NOT NULL REFERENCES sotrudnik ON UPDATE CASCADE ON DELETE RESTRICT,
	adres text NOT NULL,
	vmestimost integer NOT NULL,
	zanyatyemesta integer NOT NULL,
	PRIMARY KEY (skladid),
	CHECK (vmestimost > 0),
	CHECK (zanyatyemesta BETWEEN 0 AND vmestimost)
);

CREATE TABLE tovar (
	artikul text,
	brendid integer NOT NULL REFERENCES brend ON UPDATE CASCADE ON DELETE RESTRICT,
	skladid integer NOT NULL REFERENCES sklad ON UPDATE CASCADE ON DELETE RESTRICT,
	nazvanie text NOT NULL,
	PRIMARY KEY (artikul)
);

CREATE TABLE firmapostavshchik (
	firmapostavshchikid integer GENERATED ALWAYS AS IDENTITY,
	nazvanie text NOT NULL,
	rekvizity text NOT NULL,
	PRIMARY KEY (firmapostavshchikid)
);

CREATE TABLE zakaz (
	zakazid integer GENERATED ALWAYS AS IDENTITY,
	torgovoepredpriyatieid integer NOT NULL REFERENCES torgovoepredpriyatie ON UPDATE CASCADE ON DELETE RESTRICT,
	firmapostavshchikid integer NOT NULL REFERENCES firmapostavshchik ON UPDATE CASCADE ON DELETE RESTRICT,
	sotrudnikid integer NOT NULL REFERENCES sotrudnik ON UPDATE CASCADE ON DELETE RESTRICT,
	dataoformleniya timestamp NOT NULL,
	PRIMARY KEY (zakazid)
);

CREATE TABLE tovarnayanakladnaya (
	tovarnayanakladnayaid integer GENERATED ALWAYS AS IDENTITY,
	skladid integer NOT NULL REFERENCES sklad ON UPDATE CASCADE ON DELETE RESTRICT,
	firmapostavshchikid integer REFERENCES firmapostavshchik ON UPDATE CASCADE ON DELETE RESTRICT,
	sotrudnikid integer NOT NULL REFERENCES sotrudnik ON UPDATE CASCADE ON DELETE RESTRICT,
	nomerdokumentapostavshchika text,
	tipoperatsii text NOT NULL,
	dataoperatsii timestamp NOT NULL,
	PRIMARY KEY (tovarnayanakladnayaid),
	CHECK (tipoperatsii IN ('receipt', 'issue')),
	CHECK ((tipoperatsii = 'receipt' AND firmapostavshchikid IS NOT NULL AND nomerdokumentapostavshchika IS NOT NULL) OR
		(tipoperatsii = 'issue' AND firmapostavshchikid IS NULL AND nomerdokumentapostavshchika IS NULL))
);

CREATE TABLE dokumentperedachi (
	dokumentperedachiid integer GENERATED ALWAYS AS IDENTITY,
	skladid integer NOT NULL REFERENCES sklad ON UPDATE CASCADE ON DELETE RESTRICT,
	torgovoepredpriyatieid integer NOT NULL REFERENCES torgovoepredpriyatie ON UPDATE CASCADE ON DELETE RESTRICT,
	sotrudnikid integer NOT NULL REFERENCES sotrudnik ON UPDATE CASCADE ON DELETE RESTRICT,
	dataoformleniya timestamp NOT NULL,
	PRIMARY KEY (dokumentperedachiid)
);

CREATE TABLE dokumentperemeshcheniya (
	dokumentperemeshcheniyaid integer GENERATED ALWAYS AS IDENTITY,
	skladotpravitelid integer NOT NULL REFERENCES sklad ON UPDATE CASCADE ON DELETE RESTRICT,
	skladpoluchatelid integer NOT NULL REFERENCES sklad ON UPDATE CASCADE ON DELETE RESTRICT,
	sotrudnikid integer NOT NULL REFERENCES sotrudnik ON UPDATE CASCADE ON DELETE RESTRICT,
	dataoformleniya timestamp NOT NULL,
	PRIMARY KEY (dokumentperemeshcheniyaid),
	CHECK (skladotpravitelid <> skladpoluchatelid)
);

CREATE TABLE pozitsiyazakaza (
	zakazid integer REFERENCES zakaz ON UPDATE CASCADE ON DELETE CASCADE,
	artikul text REFERENCES tovar ON UPDATE CASCADE ON DELETE RESTRICT,
	kolichestvo integer NOT NULL CHECK (kolichestvo > 0),
	srokpostavki date NOT NULL,
	PRIMARY KEY (zakazid, artikul)
);

CREATE TABLE pozitsiyaperemeshcheniya (
	dokumentperemeshcheniyaid integer REFERENCES dokumentperemeshcheniya ON UPDATE CASCADE ON DELETE CASCADE,
	artikul text REFERENCES tovar ON UPDATE CASCADE ON DELETE RESTRICT,
	kolichestvo integer NOT NULL CHECK (kolichestvo > 0),
	PRIMARY KEY (dokumentperemeshcheniyaid, artikul)
);

CREATE TABLE pozitsiyaperedachi (
	dokumentperedachiid integer REFERENCES dokumentperedachi ON UPDATE CASCADE ON DELETE CASCADE,
	artikul text REFERENCES tovar ON UPDATE CASCADE ON DELETE RESTRICT,
	kolichestvo integer NOT NULL CHECK (kolichestvo > 0),
	tsenazaedinitsu numeric(12,2) NOT NULL,
	PRIMARY KEY (dokumentperedachiid, artikul),
	CHECK (tsenazaedinitsu >= 0)
);

CREATE TABLE pozitsiyanakladnoy (
	tovarnayanakladnayaid integer REFERENCES tovarnayanakladnaya ON UPDATE CASCADE ON DELETE CASCADE,
	artikul text REFERENCES tovar ON UPDATE CASCADE ON DELETE RESTRICT,
	kolichestvo integer NOT NULL CHECK (kolichestvo > 0),
	PRIMARY KEY (tovarnayanakladnayaid, artikul)
);

CREATE TABLE kuratorpredpriyatiya (
	sotrudnikid integer REFERENCES sotrudnik ON UPDATE CASCADE ON DELETE CASCADE,
	torgovoepredpriyatieid integer REFERENCES torgovoepredpriyatie ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (sotrudnikid, torgovoepredpriyatieid)
);

CREATE TABLE tovarvlinii (
	liniyatovaraid integer REFERENCES liniyatovara ON UPDATE CASCADE ON DELETE CASCADE,
	artikul text REFERENCES tovar ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (liniyatovaraid, artikul)
);

CREATE TABLE tovarvkategorii (
	kategoriyatovaraid integer REFERENCES kategoriyatovara ON UPDATE CASCADE ON DELETE CASCADE,
	artikul text REFERENCES tovar ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (kategoriyatovaraid, artikul)
);

CREATE TABLE sotrudnikpozakupkam (
	sotrudnikid integer REFERENCES sotrudnik ON UPDATE CASCADE ON DELETE CASCADE,
	firmapostavshchikid integer REFERENCES firmapostavshchik ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (sotrudnikid, firmapostavshchikid)
);

CREATE TABLE kategoriyapostavshchika (
	kategoriyatovaraid integer REFERENCES kategoriyatovara ON UPDATE CASCADE ON DELETE CASCADE,
	firmapostavshchikid integer REFERENCES firmapostavshchik ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (kategoriyatovaraid, firmapostavshchikid)
);

CREATE TABLE brendpostavshchika (
	brendid integer REFERENCES brend ON UPDATE CASCADE ON DELETE CASCADE,
	firmapostavshchikid integer REFERENCES firmapostavshchik ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (brendid, firmapostavshchikid)
);

CREATE TABLE kategoriyabrenda (
	kategoriyatovaraid integer REFERENCES kategoriyatovara ON UPDATE CASCADE ON DELETE CASCADE,
	brendid integer REFERENCES brend ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (kategoriyatovaraid, brendid)
);

CREATE TABLE kategoriyalinii (
	liniyatovaraid integer REFERENCES liniyatovara ON UPDATE CASCADE ON DELETE CASCADE,
	kategoriyatovaraid integer REFERENCES kategoriyatovara ON UPDATE CASCADE ON DELETE CASCADE,
	PRIMARY KEY (liniyatovaraid, kategoriyatovaraid)
);

