-- ============================================================================
-- Loyiha: MarketDB ma'lumotlar bazasini tozalash (Data Cleaning)
-- Maqsad: Xom (iflos) ma'lumotlarni standartlashtirish va tahlilga tayyorlash
-- ============================================================================

-- 1-QADAM: Agar MarketDB bazasi mavjud bo'lmasa, uni yangidan yaratish
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'MarketDB')
BEGIN
    CREATE DATABASE MarketDB;
END
GO

-- Yaratilgan yoki mavjud MarketDB bazasiga ulanish
USE MarketDB;
GO

-- ============================================================================
-- 2-QADAM: Customers (Mijozlar) jadvalini tozalash
-- Bajariladigan ishlar:
--   1. Takroriy (dublikat) mijozlarni olib tashlash (320 ta noyob mijoz)
--   2. Ism va familiyadagi ortiqcha bo'shliqlarni tozalash va bosh harfga keltirish
--   3. Telefon raqamlarini +998XXXXXXXXX formatiga o'tkazish va status belgilash
--   4. Email manzillarini kichik harflarga keltirish
--   5. Jins (gender) ustunidagi NULL qiymatlarni 'Noma'lum' bilan to'ldirish
--   6. Shahar nomlarini 12 ta standart viloyat markazi nomiga keltirish
-- ============================================================================

DROP VIEW IF EXISTS dbo.customers_clean;
GO

CREATE VIEW dbo.customers_clean AS
SELECT
	customer_id,
	concat(
        concat(
            upper(substring(trim(full_name), 1, 1)),
            lower(substring(trim(full_name), 2, charindex(' ', trim(full_name)) - 1))
        ),
        ' ',
        concat_ws(
            '',
            upper(substring(trim(right(trim(full_name), len(trim(full_name)) - charindex(' ', trim(full_name)))), 1, 1)),
            lower(substring(trim(right(trim(full_name), len(trim(full_name)) - charindex(' ', trim(full_name)))), 2, len(trim(full_name)) - charindex(' ', trim(full_name))))
        )
    ) AS full_name,
	ISNULL(gender, 'Noma''lum') AS gender,
    CASE
        WHEN LEN(number) = 9 THEN CONCAT('+998', number)
        WHEN LEN(number) = 12 AND number LIKE '998%' THEN CONCAT('+', number)
        ELSE NULL
    END AS phone,
    CASE
        WHEN phone IS NULL OR TRIM(phone) = '' THEN 'MISSING'
        WHEN LEN(number) = 9 OR (LEN(number) = 12 AND number LIKE '998%') THEN 'OK'
        ELSE 'INVALID'
    END AS phone_status,
	LOWER(TRIM(email)) AS email,
	CASE UPPER(TRIM(city))
        WHEN 'TOSHKENT'  THEN 'Toshkent'
        WHEN 'TASHKENT'  THEN 'Toshkent'
        WHEN 'SAMARQAND' THEN 'Samarqand'
        WHEN 'SAMARKAND' THEN 'Samarqand'
        WHEN 'ANDIJON'   THEN 'Andijon'
        WHEN 'NAMANGAN'  THEN 'Namangan'
        WHEN 'FARG''ONA' THEN 'Farg''ona'
        WHEN 'FARGONA'   THEN 'Farg''ona'
        WHEN 'BUXORO'    THEN 'Buxoro'
        WHEN 'QARSHI'    THEN 'Qarshi'
        WHEN 'NUKUS'     THEN 'Nukus'
        WHEN 'URGANCH'   THEN 'Urganch'
        WHEN 'JIZZAX'    THEN 'Jizzax'
        WHEN 'NAVOIY'    THEN 'Navoiy'
        WHEN 'TERMIZ'    THEN 'Termiz'
        ELSE NULL
    END AS city,
	registration_date
FROM (
	SELECT
		*,
		ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY registration_date DESC, customer_id) AS cnt,
        REPLACE(
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(phone, ' ', ''),
                    '(', ''),
                ')', ''),
            '-', ''),
        '+', '') AS number
	FROM dbo.customers
) AS t
WHERE cnt = 1;
GO

-- ============================================================================
-- 3-QADAM: Products (Mahsulotlar) jadvalini tozalash
-- Bajariladigan ishlar:
--   1. Mahsulot nomlaridagi (product_name) ortiqcha bo'shliqlarni tozalash (TRIM)
--   2. Kategoriya nomlarini 8 ta standart ko'rinishga keltirish
--   3. Brend ustunidagi (brand) NULL va bo'sh qiymatlarni 'Brendsiz' ga almashtirish
-- ============================================================================

DROP VIEW IF EXISTS dbo.products_clean;
GO

CREATE VIEW dbo.products_clean AS
SELECT
    product_id,
    TRIM(product_name) AS product_name,
    CASE
        WHEN LOWER(TRIM(category)) LIKE '%elektronika%'      THEN 'Elektronika'
        WHEN LOWER(TRIM(category)) LIKE '%maishiy%texnika%'  THEN 'Maishiy texnika'
        WHEN LOWER(TRIM(category)) LIKE '%kiyim%'            THEN 'Kiyim'
        WHEN LOWER(TRIM(category)) LIKE '%poyabzal%'         THEN 'Poyabzal'
        WHEN LOWER(TRIM(category)) LIKE '%sport%'            THEN 'Sport'
        WHEN LOWER(TRIM(category)) LIKE '%go%zallik%'        THEN 'Go''zallik'
        WHEN LOWER(TRIM(category)) LIKE '%bolalar%'          THEN 'Bolalar uchun'
        WHEN LOWER(TRIM(category)) LIKE '%uy%ro%zg%or%'      THEN 'Uy-ro''zg''or'
        ELSE NULL
    END AS category,
    COALESCE(NULLIF(TRIM(brand), ''), 'Brendsiz') AS brand,
    price,
    stock_qty,
    seller_id
FROM dbo.products;
GO

-- ============================================================================
-- 4-QADAM: Orders (Buyurtmalar) jadvalini tozalash
-- Bajariladigan ishlar:
--   1. Sana formatlarini (YYYY-MM-DD HH:MI:SS va DD.MM.YYYY) DATETIME2 ga o'tkazish
--   2. Status ustunini 4 ta standart ko'rinishga keltirish
--   3. To'lov usullarini (payment_method) standartlashtirish va NULL ni 'Noma''lum' qilish
-- ============================================================================
DROP VIEW IF EXISTS dbo.orders_clean;
GO

CREATE VIEW dbo.orders_clean AS
SELECT
    order_id,
    customer_id,
    COALESCE(
        TRY_CONVERT(DATETIME2, TRIM(order_date), 120),
        TRY_CONVERT(DATETIME2, TRIM(order_date), 104)
    ) AS order_date_clean,
    CASE UPPER(TRIM(status))
        WHEN 'DELIVERED'  THEN 'Delivered'
        WHEN 'CANCELLED'  THEN 'Cancelled'
        WHEN 'CANCELED'   THEN 'Cancelled'
        WHEN 'RETURNED'   THEN 'Returned'
        WHEN 'PROCESSING' THEN 'Processing'
        ELSE NULL
    END AS status,
    CASE UPPER(TRIM(payment_method))
        WHEN 'CLICK'           THEN 'Click'
        WHEN 'PAYME'           THEN 'Payme'
        WHEN 'NAQD (KURYERGA)' THEN 'Naqd (kuryerga)'
        WHEN 'UZUM NASIYA'     THEN 'Uzum Nasiya'
        WHEN 'BANK KARTASI'    THEN 'Bank kartasi'
        ELSE 'Noma''lum'
    END AS payment_method,
    delivery_type
FROM dbo.orders;
GO

-- ============================================================================
-- 5-QADAM: Order Items (Buyurtma tarkibi) jadvalini tozalash
-- Bajariladigan ishlar:
--   1. Bo'sh (NULL) unit_price qiymatlarni dbo.products.price orqali to'ldirish
--   2. Bo'sh (NULL) discount_percent qiymatlarni 0 ga keltirish
--   3. Har bir qator summasini (line_total) hisoblash
--   4. Natijani dbo.order_items_clean VIEW ko'rinishida saqlash
-- ============================================================================
DROP VIEW IF EXISTS dbo.order_items_clean;
GO

CREATE VIEW dbo.order_items_clean AS
SELECT
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_percent,
    quantity * unit_price * (1 - discount_percent / 100.0) AS line_total
FROM (
    SELECT
        o.order_item_id,
        o.order_id,
        o.product_id,
        o.quantity,
        COALESCE(o.unit_price, p.price) AS unit_price,
        COALESCE(o.discount_percent, 0) AS discount_percent
    FROM dbo.order_items o
    LEFT JOIN dbo.products p
        ON o.product_id = p.product_id
) t;
GO

-- ============================================================================
-- 6-QADAM: Sellers (Sotuvchilar) jadvalini tozalash
-- Bajariladigan ishlar:
--   1. seller_name va city ustunlaridagi ortiqcha bo'shliqlarni tozalash (TRIM)
--   2. rating ustunini DECIMAL(3, 1) formatiga keltirish (NULL qiymatlar saqlanadi)
--   3. Natijani dbo.sellers_clean VIEW ko'rinishida saqlash
-- ============================================================================
DROP VIEW IF EXISTS dbo.sellers_clean;
GO

CREATE VIEW dbo.sellers_clean AS
SELECT
    seller_id,
    TRIM(seller_name) AS seller_name,
    TRIM(city) AS city,
    CAST(ROUND(rating, 1) AS DECIMAL(3, 1)) AS rating,
    joined_date
FROM dbo.sellers;
GO