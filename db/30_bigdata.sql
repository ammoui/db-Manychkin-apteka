-- Лаба 5. Большой объём данных: 100 000 продаж и по позиции в каждой.
-- setseed делает «случайные» данные одинаковыми при каждом пересоздании базы.
-- Триггеры лабы 3 на время загрузки отключены (session_replication_role = replica):
-- генерируются только безрецептурные продажи, правило им не нужно, а журнал на 100 000 строк не нужен.

SELECT setseed(0.5);

SET session_replication_role = replica;

-- Продажи за 2025 - лето 2026, у 30% чеков известен покупатель, 60% оплат картой
INSERT INTO sales (sold_at, customer_id, prescription_id, payment_method)
SELECT timestamptz '2025-01-01 08:00+03' + random() * interval '600 days',
       CASE WHEN random() < 0.3 THEN 1 + floor(random() * 10)::int END,
       NULL,
       CASE WHEN random() < 0.6 THEN 'card' ELSE 'cash' END
FROM generate_series(1, 100000);

-- По одной позиции в каждом новом чеке: случайный безрецептурный препарат, 1-3 упаковки
WITH new_items AS MATERIALIZED (
    SELECT s.id AS sale_id,
           (ARRAY[1, 2, 3, 5, 9, 11, 12])[1 + floor(random() * 7)::int] AS drug_id,
           1 + floor(random() * 3)::int AS quantity
    FROM sales s
    WHERE NOT EXISTS (SELECT 1 FROM sale_items si WHERE si.sale_id = s.id)
)
INSERT INTO sale_items (sale_id, drug_id, quantity, price)
SELECT n.sale_id, n.drug_id, n.quantity, d.price
FROM new_items n
JOIN drugs d ON d.id = n.drug_id;

RESET session_replication_role;

-- отчёт из лабы 3 пересчитываем, статистику для планировщика обновляем
REFRESH MATERIALIZED VIEW mv_monthly_revenue;
VACUUM ANALYZE sales;
VACUUM ANALYZE sale_items;
