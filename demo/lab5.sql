-- Лаба 5. Производительность. Формат описан в docs/scenarios.md.
-- Запуск: dbcheck run demo/lab5.sql --sql
-- «До» показываем без пересоздания базы: удаляем индекс внутри транзакции и откатываем.

-- 1. В главной таблице sales не меньше 100 000 строк
-- expect: true
SELECT count(*) >= 100000 FROM sales;

-- 2. Запрос 1 до индекса: продажи по рецепту Р-2026-0003 ищутся перебором всей таблицы
-- expect: plan seq
BEGIN;
DROP INDEX sales_prescription_idx;
DROP INDEX sales_rx_sold_at_idx;
EXPLAIN ANALYZE SELECT * FROM sales WHERE prescription_id = 3;
ROLLBACK;

-- 3. Запрос 1 после индекса sales_prescription_idx
-- expect: plan index
EXPLAIN ANALYZE SELECT * FROM sales WHERE prescription_id = 3;

-- 4. Запрос 2 до индекса: продажи за 1 марта 2026
-- expect: plan seq
BEGIN;
DROP INDEX sales_sold_at_idx;
EXPLAIN ANALYZE SELECT * FROM sales WHERE sold_at >= '2026-03-01 00:00+03' AND sold_at < '2026-03-02 00:00+03';
ROLLBACK;

-- 5. Запрос 2 после индекса sales_sold_at_idx
-- expect: plan index
EXPLAIN ANALYZE SELECT * FROM sales WHERE sold_at >= '2026-03-01 00:00+03' AND sold_at < '2026-03-02 00:00+03';

-- 6. Запрос 3 до индекса: покупки Сидорова (покупатель 3) за март 2026 по порядку
-- expect: plan seq
BEGIN;
DROP INDEX sales_customer_sold_at_idx;
DROP INDEX sales_sold_at_idx;
EXPLAIN ANALYZE SELECT * FROM sales
WHERE customer_id = 3 AND sold_at >= '2026-03-01 00:00+03' AND sold_at < '2026-04-01 00:00+03'
ORDER BY sold_at;
ROLLBACK;

-- 7. Запрос 3 после составного индекса (customer_id, sold_at)
-- expect: plan sales_customer_sold_at_idx
EXPLAIN ANALYZE SELECT * FROM sales
WHERE customer_id = 3 AND sold_at >= '2026-03-01 00:00+03' AND sold_at < '2026-04-01 00:00+03'
ORDER BY sold_at;

-- 8. Индекс по sold_at есть, но не помогает: функция над колонкой. date_trunc нельзя
-- найти по индексу, база перебирает всю таблицу. Правильно писать диапазон, как в запросе 2
-- expect: plan seq
EXPLAIN ANALYZE SELECT count(*) FROM sales WHERE date_trunc('month', sold_at) = '2026-03-01 00:00+03';

-- 9. ★ Частичный индекс: рецептурные продажи с 1 октября 2026
-- expect: plan sales_rx_sold_at_idx
EXPLAIN ANALYZE SELECT * FROM sales WHERE prescription_id IS NOT NULL AND sold_at >= '2026-10-01 00:00+03';

-- 10. ★ Покрывающий индекс: выручка по Кавинтону берётся из индекса, таблица не читается
-- expect: plan only
EXPLAIN ANALYZE SELECT sum(quantity * price) FROM sale_items WHERE drug_id = 8;

-- 11. ★★ Секционирование: продажи за март 2025 читаются только из секции 2025 года
-- expect: plan sales_archive_2025
EXPLAIN ANALYZE SELECT count(*) FROM sales_archive WHERE sold_at >= '2025-03-01 00:00+03' AND sold_at < '2025-04-01 00:00+03';

-- 12. Размеры таблиц и индексов
-- expect: rows >= 2
SELECT relname AS table_name,
       pg_size_pretty(pg_relation_size(relid)) AS table_size,
       pg_size_pretty(pg_indexes_size(relid)) AS indexes_size
FROM pg_stat_user_tables
WHERE relname IN ('sales', 'sale_items')
ORDER BY relname;
