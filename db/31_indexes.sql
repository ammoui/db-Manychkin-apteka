-- Лаба 5. Индексы под медленные запросы и на внешних ключах больших таблиц.

-- Запрос 1: продажи по рецепту. Заодно индекс на внешнем ключе sales.prescription_id
CREATE INDEX sales_prescription_idx ON sales (prescription_id);

-- Запрос 2: продажи за день
CREATE INDEX sales_sold_at_idx ON sales (sold_at);

-- Запрос 3: покупки покупателя за месяц по порядку. Составной: сначала колонка с =, потом диапазон.
-- Начинается с customer_id, поэтому служит и индексом на внешнем ключе sales.customer_id
CREATE INDEX sales_customer_sold_at_idx ON sales (customer_id, sold_at);

-- ★ Покрывающий: выручка по препарату без чтения таблицы (Index Only Scan).
-- Начинается с drug_id, поэтому служит и индексом на внешнем ключе sale_items.drug_id.
-- sale_items.sale_id покрыт первичным ключом (sale_id, drug_id)
CREATE INDEX sale_items_drug_idx ON sale_items (drug_id) INCLUDE (quantity, price);

-- ★ Частичный: только продажи по рецепту, их мало, индекс крошечный
CREATE INDEX sales_rx_sold_at_idx ON sales (sold_at) WHERE prescription_id IS NOT NULL;

VACUUM ANALYZE sales;
VACUUM ANALYZE sale_items;
