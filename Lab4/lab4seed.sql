SET search_path TO lab4, pg_catalog;

INSERT INTO dolzhnost (nazvanie) VALUES
    ('Заведующий складом'),
    ('Менеджер по закупкам'),
    ('Координатор склада'),
    ('Диспетчер');

INSERT INTO sotrudnik (dolzhnostid, fio) VALUES
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Заведующий складом'), 'Анна Волкова'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Заведующий складом'), 'Илья Смирнов'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Заведующий складом'), 'Мария Орлова'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Заведующий складом'), 'Павел Котов'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Менеджер по закупкам'), 'Елена Белова'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Менеджер по закупкам'), 'Артём Соколов'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Координатор склада'), 'Ольга Морозова'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Координатор склада'), 'Максим Лебедев'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Диспетчер'), 'Софья Фомина'),
    ((SELECT dolzhnostid FROM dolzhnost WHERE nazvanie = 'Диспетчер'), 'Денис Серов');

INSERT INTO torgovoepredpriyatie (nazvanie, adres, spetsializatsiya) VALUES
    ('Ангара Центр', 'ул. Полевая, 11', 'Смешанный ассортимент'),
    ('Ангара Север', 'ул. Северная, 8', 'Инструменты и освещение'),
    ('Ангара Юг', 'ул. Южная, 23', 'Товары для дома'),
    ('Ангара Запад', 'ул. Лесная, 15', 'Смешанный ассортимент');

INSERT INTO brend (nazvanie) VALUES
    ('СеверТех'),
    ('ДомЛайн'),
    ('МастерПлюс'),
    ('ЭкоСвет');
INSERT INTO kategoriyatovara (roditelskayakategoriyaid, nazvanie) VALUES
    (NULL, 'Товары для дома');
INSERT INTO kategoriyatovara (roditelskayakategoriyaid, nazvanie) VALUES
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Товары для дома'), 'Кухонные принадлежности'),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Товары для дома'), 'Хранение'),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Товары для дома'), 'Инструменты'),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Товары для дома'), 'Освещение'),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Товары для дома'), 'Техника');
INSERT INTO liniyatovara (brendid, nazvanie) VALUES
    ((SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), 'Бытовая техника'),
    ((SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), 'Дом'),
    ((SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), 'Ремонт'),
    ((SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), 'Свет');

INSERT INTO sklad (zaveduyushchiyid, adres, vmestimost, zanyatyemesta) VALUES
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Анна Волкова'), 'ул. Складская, 10', 900, 180),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Илья Смирнов'), 'ул. Транспортная, 5', 650, 190),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Мария Орлова'), 'ул. Промышленная, 22', 780, 250),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Павел Котов'), 'ул. Кольцевая, 4', 610, 210);

INSERT INTO tovar (artikul, brendid, skladid, nazvanie) VALUES
    ('ST-01', (SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), (SELECT skladid FROM sklad WHERE adres = 'ул. Складская, 10'), 'Чайник'),
    ('ST-02', (SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), (SELECT skladid FROM sklad WHERE adres = 'ул. Складская, 10'), 'Тостер'),
    ('ST-03', (SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), (SELECT skladid FROM sklad WHERE adres = 'ул. Транспортная, 5'), 'Блендер'),
    ('ST-04', (SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), (SELECT skladid FROM sklad WHERE adres = 'ул. Транспортная, 5'), 'Весы кухонные'),
    ('ST-05', (SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), (SELECT skladid FROM sklad WHERE adres = 'ул. Промышленная, 22'), 'Миксер'),
    ('ST-06', (SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), (SELECT skladid FROM sklad WHERE adres = 'ул. Кольцевая, 4'), 'Термопот'),
    ('DL-01', (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), (SELECT skladid FROM sklad WHERE adres = 'ул. Складская, 10'), 'Контейнер 1 л'),
    ('DL-02', (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), (SELECT skladid FROM sklad WHERE adres = 'ул. Транспортная, 5'), 'Органайзер'),
    ('DL-03', (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), (SELECT skladid FROM sklad WHERE adres = 'ул. Промышленная, 22'), 'Набор контейнеров'),
    ('DL-04', (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), (SELECT skladid FROM sklad WHERE adres = 'ул. Промышленная, 22'), 'Сушилка для посуды'),
    ('DL-05', (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), (SELECT skladid FROM sklad WHERE adres = 'ул. Кольцевая, 4'), 'Разделочная доска'),
    ('DL-06', (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), (SELECT skladid FROM sklad WHERE adres = 'ул. Кольцевая, 4'), 'Корзина для хранения'),
    ('MP-01', (SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), (SELECT skladid FROM sklad WHERE adres = 'ул. Складская, 10'), 'Рулетка'),
    ('MP-02', (SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), (SELECT skladid FROM sklad WHERE adres = 'ул. Транспортная, 5'), 'Отвёртка'),
    ('MP-03', (SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), (SELECT skladid FROM sklad WHERE adres = 'ул. Транспортная, 5'), 'Набор ключей'),
    ('MP-04', (SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), (SELECT skladid FROM sklad WHERE adres = 'ул. Промышленная, 22'), 'Молоток'),
    ('MP-05', (SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), (SELECT skladid FROM sklad WHERE adres = 'ул. Кольцевая, 4'), 'Уровень'),
    ('MP-06', (SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), (SELECT skladid FROM sklad WHERE adres = 'ул. Кольцевая, 4'), 'Плоскогубцы'),
    ('ES-01', (SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), (SELECT skladid FROM sklad WHERE adres = 'ул. Складская, 10'), 'Лампа настольная'),
    ('ES-02', (SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), (SELECT skladid FROM sklad WHERE adres = 'ул. Складская, 10'), 'Светодиодная лента'),
    ('ES-03', (SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), (SELECT skladid FROM sklad WHERE adres = 'ул. Транспортная, 5'), 'Лампа для чтения'),
    ('ES-04', (SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), (SELECT skladid FROM sklad WHERE adres = 'ул. Промышленная, 22'), 'Ночник'),
    ('ES-05', (SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), (SELECT skladid FROM sklad WHERE adres = 'ул. Промышленная, 22'), 'Светильник'),
    ('ES-06', (SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), (SELECT skladid FROM sklad WHERE adres = 'ул. Кольцевая, 4'), 'Лампа светодиодная');

INSERT INTO firmapostavshchik (nazvanie, rekvizity) VALUES
    ('СеверТех Снабжение', 'Учебный контрагент 1'),
    ('ДомЛайн Опт', 'Учебный контрагент 2'),
    ('МастерПлюс Поставка', 'Учебный контрагент 3'),
    ('ЭкоСвет Трейд', 'Учебный контрагент 4');

INSERT INTO kuratorpredpriyatiya (sotrudnikid, torgovoepredpriyatieid) VALUES
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Елена Белова'), (SELECT torgovoepredpriyatieid FROM torgovoepredpriyatie WHERE nazvanie = 'Ангара Центр')),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Елена Белова'), (SELECT torgovoepredpriyatieid FROM torgovoepredpriyatie WHERE nazvanie = 'Ангара Север')),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Артём Соколов'), (SELECT torgovoepredpriyatieid FROM torgovoepredpriyatie WHERE nazvanie = 'Ангара Юг')),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Артём Соколов'), (SELECT torgovoepredpriyatieid FROM torgovoepredpriyatie WHERE nazvanie = 'Ангара Запад'));
INSERT INTO sotrudnikpozakupkam (sotrudnikid, firmapostavshchikid) VALUES
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Елена Белова'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'СеверТех Снабжение')),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Елена Белова'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'ДомЛайн Опт')),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Артём Соколов'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'МастерПлюс Поставка')),
    ((SELECT sotrudnikid FROM sotrudnik WHERE fio = 'Артём Соколов'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'ЭкоСвет Трейд'));
INSERT INTO brendpostavshchika (brendid, firmapostavshchikid) VALUES
    ((SELECT brendid FROM brend WHERE nazvanie = 'СеверТех'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'СеверТех Снабжение')),
    ((SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'ДомЛайн Опт')),
    ((SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'МастерПлюс Поставка')),
    ((SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'ЭкоСвет Трейд'));
INSERT INTO kategoriyapostavshchika (kategoriyatovaraid, firmapostavshchikid) VALUES
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Техника'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'СеверТех Снабжение')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Кухонные принадлежности'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'ДомЛайн Опт')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Хранение'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'ДомЛайн Опт')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Инструменты'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'МастерПлюс Поставка')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Освещение'), (SELECT firmapostavshchikid FROM firmapostavshchik WHERE nazvanie = 'ЭкоСвет Трейд'));
INSERT INTO kategoriyabrenda (kategoriyatovaraid, brendid) VALUES
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Техника'), (SELECT brendid FROM brend WHERE nazvanie = 'СеверТех')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Кухонные принадлежности'), (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Хранение'), (SELECT brendid FROM brend WHERE nazvanie = 'ДомЛайн')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Инструменты'), (SELECT brendid FROM brend WHERE nazvanie = 'МастерПлюс')),
    ((SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Освещение'), (SELECT brendid FROM brend WHERE nazvanie = 'ЭкоСвет'));
INSERT INTO kategoriyalinii (liniyatovaraid, kategoriyatovaraid) VALUES
    ((SELECT liniyatovaraid FROM liniyatovara WHERE nazvanie = 'Бытовая техника'), (SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Техника')),
    ((SELECT liniyatovaraid FROM liniyatovara WHERE nazvanie = 'Дом'), (SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Кухонные принадлежности')),
    ((SELECT liniyatovaraid FROM liniyatovara WHERE nazvanie = 'Дом'), (SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Хранение')),
    ((SELECT liniyatovaraid FROM liniyatovara WHERE nazvanie = 'Ремонт'), (SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Инструменты')),
    ((SELECT liniyatovaraid FROM liniyatovara WHERE nazvanie = 'Свет'), (SELECT kategoriyatovaraid FROM kategoriyatovara WHERE nazvanie = 'Освещение'));

INSERT INTO tovarvlinii (liniyatovaraid, artikul)
SELECT l.liniyatovaraid, p.artikul
FROM tovar AS p
JOIN liniyatovara AS l ON l.brendid = p.brendid;

INSERT INTO tovarvkategorii (kategoriyatovaraid, artikul)
SELECT c.kategoriyatovaraid, p.artikul
FROM tovar AS p
JOIN brend AS b ON b.brendid = p.brendid
JOIN kategoriyatovara AS c ON c.nazvanie = CASE
    WHEN b.nazvanie = 'СеверТех' THEN 'Техника'
    WHEN p.artikul IN ('DL-04', 'DL-05') THEN 'Кухонные принадлежности'
    WHEN b.nazvanie = 'ДомЛайн' THEN 'Хранение'
    WHEN b.nazvanie = 'МастерПлюс' THEN 'Инструменты'
    ELSE 'Освещение'
END;
