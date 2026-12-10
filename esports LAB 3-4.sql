-- Процедуры
 
CREATE TABLE IF NOT EXISTS prize_stats (
    id INT AUTO_INCREMENT PRIMARY KEY,
    check_date DATE,
    avg_money DECIMAL(15,2),
    sum_money DECIMAL(15,2),
    max_money DECIMAL(15,2),
    min_money DECIMAL(15,2)
);
 
DELIMITER //
 
-- Процедура 1 считает статистику и записывает в новую таблицу с текущей датой
CREATE PROCEDURE calc_prize_stats()
BEGIN
    DECLARE v_avg DECIMAL(15,2);
    DECLARE v_sum DECIMAL(15,2);
    DECLARE v_max DECIMAL(15,2);
    DECLARE v_min DECIMAL(15,2);
 
    SELECT AVG(prize_pool), SUM(prize_pool), MAX(prize_pool), MIN(prize_pool)
    INTO v_avg, v_sum, v_max, v_min
    FROM tournaments;
 
    INSERT INTO prize_stats (check_date, avg_money, sum_money, max_money, min_money)
    VALUES (CURDATE(), v_avg, v_sum, v_max, v_min);
END //
 
-- Процедура 2 простое обновление статуса игрока по его нику
CREATE PROCEDURE set_player_status(IN p_nick VARCHAR(100), IN p_status VARCHAR(50))
BEGIN
    UPDATE persons 
    SET current_status = p_status 
    WHERE nickname = p_nick;
END //
 
DELIMITER ;
 
-- проверка
CALL calc_prize_stats();
SELECT * FROM prize_stats;
 
CALL set_player_status('s1mple', 'In-active');
 
 
--  функции
DELIMITER //
 
-- функция 1 считает количество игроков из нужной страны
CREATE FUNCTION count_players_by_country(p_country VARCHAR(100))
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE total INT DEFAULT 0;
 
    SELECT COUNT(*) INTO total
    FROM persons
    WHERE country = p_country;
 
    RETURN total;
END //
 
-- функция 2 возвращает количество команд в конкретной организации
CREATE FUNCTION count_org_teams(p_org_id INT)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE team_cnt INT DEFAULT 0;
 
    SELECT COUNT(*) INTO team_cnt
    FROM teams
    WHERE org_id = p_org_id;
 
    RETURN team_cnt;
END //
 
DELIMITER ;
 
-- проверка
SELECT count_players_by_country('Ukraine') AS players_from_ukraine;
SELECT count_org_teams(1) AS spirit_teams;
 
-- триггеры
 
ALTER TABLE organizations ADD COLUMN total_teams INT DEFAULT 0;
 
UPDATE organizations SET total_teams = 2 WHERE org_id = 1;
UPDATE organizations SET total_teams = 2 WHERE org_id = 2;
 
DELIMITER //
 
-- Триггер 1 срабатывает после добавления новой команды (увеличивает счетчик на 1)
CREATE TRIGGER add_team_trigger
AFTER INSERT ON teams
FOR EACH ROW
BEGIN
    UPDATE organizations
    SET total_teams = total_teams + 1
    WHERE org_id = NEW.org_id;
END //
 
-- Триггер 2: срабатывает после удаления команды (уменьшает счетчик на 1)
CREATE TRIGGER del_team_trigger
AFTER DELETE ON teams
FOR EACH ROW
BEGIN
    UPDATE organizations
    SET total_teams = total_teams - 1
    WHERE org_id = OLD.org_id;
END //
 
DELIMITER ;
 
-- проверка триггеров
-- добавляем команду -> счетчик у организации 1 станет равен 3
INSERT INTO teams (team_name, org_id, game_id) VALUES ('Team Spirit Junior', 1, 1);
SELECT org_name, total_teams FROM organizations;
 
DELETE FROM teams WHERE team_name = 'Team Spirit Junior';
SELECT org_name, total_teams FROM organizations;
 
-- курсоры
 
CREATE TABLE IF NOT EXISTS maps_backup (
    map_id INT,
    map_name VARCHAR(255)
);
 
DELIMITER //
 
-- Курсор 1  построчно копирует все карты в резервную таблицу
CREATE PROCEDURE backup_maps_cursor()
BEGIN
    DECLARE is_end INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_name VARCHAR(255);
 
    DECLARE my_cursor CURSOR FOR SELECT map_id, map_name FROM maps;
 
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET is_end = 1;
 
    DELETE FROM maps_backup;
 
    OPEN my_cursor;
 
    my_loop: LOOP
        FETCH my_cursor INTO v_id, v_name;
        
        IF is_end = 1 THEN
            LEAVE my_loop;
        END IF;
 
        INSERT INTO maps_backup (map_id, map_name) VALUES (v_id, v_name);
    END LOOP;
 
    CLOSE my_cursor;
END //
 
-- Курсор 2 просто считает количество карт в базе перебором строк
CREATE PROCEDURE count_maps_cursor(OUT total_maps INT)
BEGIN
    DECLARE is_end INT DEFAULT 0;
    DECLARE v_id INT;
 
    DECLARE cur_count CURSOR FOR SELECT map_id FROM maps;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET is_end = 1;
 
    SET total_maps = 0;
    OPEN cur_count;
 
    count_loop: LOOP
        FETCH cur_count INTO v_id;
        IF is_end = 1 THEN
            LEAVE count_loop;
        END IF;
 
        SET total_maps = total_maps + 1;
    END LOOP;
 
    CLOSE cur_count;
END //
 
DELIMITER ;
 
-- проверка
CALL backup_maps_cursor();
SELECT * FROM maps_backup;
 
CALL count_maps_cursor(@res);
SELECT @res AS maps_amount;








-- Лабораторная часть 4




--  загружаем датасет в новую созданную таблицу

DROP TABLE IF EXISTS tournaments_raw;

CREATE TABLE tournaments_raw (
    tournament_id INT,
    tournament_name VARCHAR(255),
    start_date VARCHAR(50),
    end_date VARCHAR(50),
    prize_pool VARCHAR(50),
    format VARCHAR(50),
    location VARCHAR(100)
);

-- загрузка файла 
LOAD DATA INFILE "C:/Users/user/Downloads/esports DATASET.txt"
INTO TABLE tournaments_raw
FIELDS TERMINATED BY ';'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(tournament_id, tournament_name, start_date, end_date, @prize, @fmt, @loc)
SET 
    prize_pool = NULLIF(@prize, ''),
    format = NULLIF(@fmt, ''),
    location = NULLIF(@loc, '');

SELECT * FROM tournaments_raw;



-- проверка пропусков в каждом столбце
SELECT 
    COUNT(*) AS total_rows,
    SUM(ISNULL(tournament_id)) AS null_id,
    SUM(ISNULL(tournament_name)) AS null_name,
    SUM(ISNULL(start_date)) AS null_start_date,
    SUM(ISNULL(end_date)) AS null_end_date,
    SUM(ISNULL(prize_pool)) AS null_prize,
    SUM(ISNULL(format)) AS null_format,
    SUM(ISNULL(location)) AS null_location
FROM tournaments_raw;

SELECT *
FROM tournaments_raw
WHERE tournament_id IS NULL
   OR tournament_name IS NULL
   OR start_date IS NULL
   OR end_date IS NULL
   OR prize_pool IS NULL
   OR format IS NULL
   OR location IS NULL;

SELECT 
    tournament_name,
    COALESCE(format, 'Online') AS format_clean,
    COALESCE(location, 'Unknown') AS location_clean
FROM tournaments_raw;

-- Заменяем пустые значения уже в нашей бд 
UPDATE tournaments_raw SET format = COALESCE(format, 'Online');
UPDATE tournaments_raw SET location = COALESCE(location, 'Unknown');

-- Удаляем строку с пустым призовым фондом
DELETE FROM tournaments_raw WHERE prize_pool IS NULL;


-- дубликаты, ищем в ключевых столбцах 
SELECT 'tournament_name' AS column_name, tournament_name AS duplicate_value, COUNT(*) AS cnt
FROM tournaments_raw
GROUP BY tournament_name
HAVING COUNT(*) > 1

UNION ALL

SELECT 'start_date' AS column_name, start_date AS duplicate_value, COUNT(*) AS cnt
FROM tournaments_raw
GROUP BY start_date
HAVING COUNT(*) > 1

UNION ALL

SELECT 'end_date' AS column_name, end_date AS duplicate_value, COUNT(*) AS cnt
FROM tournaments_raw
GROUP BY end_date
HAVING COUNT(*) > 1;

-- оставляем дубликат с минимальным od
DELETE FROM tournaments_raw
WHERE tournament_id NOT IN (
    SELECT min_id FROM (
        SELECT MIN(tournament_id) AS min_id
        FROM tournaments_raw
        GROUP BY tournament_name, start_date, end_date
    ) AS temp_table
);


-- Унификация 'Hybrid' к 'LAN', а написание 'Blast' к 'BLAST'.

UPDATE tournaments_raw
SET format = CASE 
    WHEN format = 'Hybrid' THEN 'LAN'
    WHEN format = 'hybrid' THEN 'LAN'
    ELSE format
END;

UPDATE tournaments_raw
SET tournament_name = CASE 
    WHEN tournament_name = 'Blast Premier World Final' THEN 'BLAST Premier World Final'
    ELSE tournament_name
END;


-- преобразование типов данных
ALTER TABLE tournaments_raw 
    ADD COLUMN prize_num FLOAT,
    ADD COLUMN start_dt DATE,
    ADD COLUMN end_dt DATE;

UPDATE tournaments_raw
SET 
    prize_num = CONVERT(REPLACE(prize_pool, ',', '.'), FLOAT),
    start_dt = STR_TO_DATE(start_date, '%Y-%m-%d'),
    end_dt = STR_TO_DATE(end_date, '%Y-%m-%d');


-- проверка на выбросы и удаление 
SELECT tournament_id, tournament_name, prize_num
FROM tournaments_raw
WHERE prize_num > 20000000 OR prize_num < 0;

DELETE FROM tournaments_raw
WHERE prize_num > 20000000 OR prize_num < 0;


-- Описантельные статистики 
-- среднее значение, стандартное отклонение, минимум и максимум
SELECT 
    ROUND(AVG(prize_num), 2) AS mean_prize,
    ROUND(STDDEV(prize_num), 2) AS std_dev_prize,
    MIN(prize_num) AS min_prize,
    MAX(prize_num) AS max_prize
FROM tournaments_raw;

-- мода 
SELECT prize_num AS mode_prize, COUNT(*) AS frequency
FROM tournaments_raw
GROUP BY prize_num
ORDER BY frequency DESC
LIMIT 1;

-- медиана и разбиение на группы 
WITH quartiles AS (
    SELECT 
        prize_num,
        NTILE(4) OVER (ORDER BY prize_num) AS q_group
    FROM tournaments_raw
)
SELECT 
    MAX(CASE WHEN q_group = 1 THEN prize_num END) AS Q1_25_percent,
    MAX(CASE WHEN q_group = 2 THEN prize_num END) AS Median_50_percent,
    MAX(CASE WHEN q_group = 3 THEN prize_num END) AS Q3_75_percent
FROM quartiles;


-- ОКОнные функции 
-- ранжирование турниров по размеру призового фонда 
SELECT 
    DENSE_RANK() OVER w AS prize_rank,
    tournament_name,
    format,
    prize_num
FROM tournaments_raw
WINDOW w AS (ORDER BY prize_num DESC)
ORDER BY prize_rank, tournament_id;

-- Разбивка данных на 3 группы по призовым 
SELECT 
    NTILE(3) OVER w AS prize_tier,
    tournament_name,
    prize_num
FROM tournaments_raw
WINDOW w AS (ORDER BY prize_num DESC)
ORDER BY prize_tier, prize_num DESC;

-- Смещениею разница призовых с предыдущим по дате турниром
SELECT 
    tournament_name,
    start_dt,
    prize_num,
    LAG(prize_num, 1) OVER w AS prev_prize,
    prize_num - LAG(prize_num, 1) OVER w AS diff_prize
FROM tournaments_raw
WINDOW w AS (ORDER BY start_dt)
ORDER BY start_dt;

-- фреймы (rows) и расчет скользящего среднего по 3 соседним турнирам
SELECT 
    tournament_name,
    start_dt,
    prize_num,
    ROUND(AVG(prize_num) OVER w, 2) AS moving_avg_prize
FROM tournaments_raw
WINDOW w AS (
    ORDER BY start_dt
    ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING
)
ORDER BY start_dt;




