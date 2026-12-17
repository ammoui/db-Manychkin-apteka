-- Лаба 5 ★★. Секционирование по дате: архив продаж, разбитый по годам.
-- Запрос за период читает только секцию нужного года.
-- В архиве только дата и способ оплаты: ссылки на покупателя и рецепт остаются в sales.

CREATE TABLE sales_archive (
    id              integer NOT NULL,
    sold_at         timestamptz NOT NULL,
    payment_method  text NOT NULL,
    PRIMARY KEY (id, sold_at)
) PARTITION BY RANGE (sold_at);

CREATE TABLE sales_archive_2025 PARTITION OF sales_archive
    FOR VALUES FROM ('2025-01-01 00:00+03') TO ('2026-01-01 00:00+03');
CREATE TABLE sales_archive_2026 PARTITION OF sales_archive
    FOR VALUES FROM ('2026-01-01 00:00+03') TO ('2027-01-01 00:00+03');

INSERT INTO sales_archive (id, sold_at, payment_method)
SELECT id, sold_at, payment_method
FROM sales
WHERE sold_at >= '2025-01-01 00:00+03' AND sold_at < '2027-01-01 00:00+03';

ANALYZE sales_archive;
