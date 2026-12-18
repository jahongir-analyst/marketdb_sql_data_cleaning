-- ============================================================================
-- KPI 1 & KPI 2: Sof tushum (Net Revenue) va O'rtacha chek (AOV)
-- Faqat muvaffaqiyatli yetkazilgan ('Delivered') buyurtmalar hisobga olinadi
-- Natijalar butun so'mgacha yaxlitlanadi
-- ============================================================================
SELECT
    ROUND(SUM(a.quantity * a.unit_price * (1 - ISNULL(a.discount_percent, 0) / 100.0)), 0) AS net_revenue,
    ROUND(SUM(a.quantity * a.unit_price * (1 - ISNULL(a.discount_percent, 0) / 100.0)) / COUNT(DISTINCT b.order_id), 0) AS aov
FROM dbo.order_items_clean AS a
INNER JOIN dbo.orders_clean AS b
    ON a.order_id = b.order_id
WHERE b.status = 'Delivered';


-- ============================================================================
-- KPI 3: Bekor qilish va qaytarish darajasi (%)
-- Yakuniy natijaga ega buyurtmalar ichida Cancelled/Canceled/Returned ulushi
-- 'Processing' holatidagi buyurtmalar hisobga olinmaydi
-- ============================================================================
SELECT
    ROUND(
        SUM(CASE WHEN status IN ('Cancelled', 'Canceled', 'Returned') THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS cancellation_return_rate
FROM dbo.orders_clean
WHERE status IN ('Delivered', 'Cancelled', 'Returned');


-- ============================================================================
-- Tahlil 1: Oylar bo'yicha sof tushum dinamikasi
-- order_date_clean ustunidan oy ajratilib, 'Delivered' buyurtmalar yig'iladi
-- ============================================================================
SELECT
    MONTH(a.order_date_clean) AS month,
    SUM(b.line_total) AS net_revenue
FROM dbo.orders_clean AS a
INNER JOIN dbo.order_items_clean AS b
    ON a.order_id = b.order_id
WHERE a.status = 'Delivered'
GROUP BY MONTH(a.order_date_clean)
ORDER BY month;


-- ============================================================================
-- Tahlil 2: Kategoriyalar bo'yicha sotuv va sof tushum ko'rsatkichlari
-- Yetkazilgan buyurtmalar, sotilgan dona soni va sof tushum (kamayish tartibida)
-- ============================================================================
SELECT
    p.category,
    COUNT(DISTINCT ord.order_id) AS delivered_orders,
    SUM(o.quantity) AS total_units_sold,
    ROUND(SUM(ISNULL(o.line_total, 0)), 0) AS net_revenue
FROM dbo.products_clean AS p
INNER JOIN dbo.order_items_clean AS o
    ON p.product_id = o.product_id
INNER JOIN dbo.orders_clean AS ord
    ON o.order_id = ord.order_id
WHERE ord.status = 'Delivered'
GROUP BY p.category
ORDER BY net_revenue DESC;


-- ============================================================================
-- Tahlil 3: Eng ko'p sof tushum keltirgan Top-5 sotuvchi
-- Sotuvchilar kesimida 'Delivered' buyurtmalar bo'yicha jami sof tushum
-- ============================================================================
SELECT TOP (5)
    s.seller_id,
    s.seller_name,
    ROUND(SUM(o.line_total), 0) AS net_revenue
FROM dbo.sellers_clean AS s
INNER JOIN dbo.products_clean AS p
    ON s.seller_id = p.seller_id
INNER JOIN dbo.order_items_clean AS o
    ON p.product_id = o.product_id
INNER JOIN dbo.orders_clean AS ord
    ON o.order_id = ord.order_id
WHERE ord.status = 'Delivered'
GROUP BY s.seller_id, s.seller_name
ORDER BY net_revenue DESC;


-- ============================================================================
-- Tahlil 4: Hech qachon buyurtma bermagan mijozlar soni
-- LEFT JOIN orqali buyurtmalar bilan bog'lanmagan (o.order_id IS NULL) mijozlar
-- ============================================================================
SELECT
    COUNT(DISTINCT c.customer_id) AS inactive_customers_count
FROM dbo.customers_clean AS c
LEFT JOIN dbo.orders_clean AS o
    ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;