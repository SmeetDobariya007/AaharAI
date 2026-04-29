-- Migration 004: Add Open Food Facts support
-- Adds columns for barcodes, product images, and brand information

-- Step 1: Add new columns for packaged food products
DO $$
BEGIN
    -- Barcode column for product scanning
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'barcode'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN barcode VARCHAR(20);
        
        RAISE NOTICE '✅ Added barcode column';
    END IF;
    
    -- Product image URL from Open Food Facts
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'product_image_url'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN product_image_url TEXT;
        
        RAISE NOTICE '✅ Added product_image_url column';
    END IF;
    
    -- Brand name for packaged products
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'brand'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN brand VARCHAR(200);
        
        RAISE NOTICE '✅ Added brand column';
    END IF;
    
    -- Countries where product is sold
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'countries'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN countries TEXT;
        
        RAISE NOTICE '✅ Added countries column';
    END IF;
    
    -- Food categories from OFF
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'categories'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN categories TEXT;
        
        RAISE NOTICE '✅ Added categories column';
    END IF;
END $$;

-- Step 2: Create index for barcode lookup (very fast for scanning)
CREATE INDEX IF NOT EXISTS idx_fooditems_barcode ON FoodItems(barcode)
WHERE barcode IS NOT NULL;

-- Step 3: Create index for brand search
CREATE INDEX IF NOT EXISTS idx_fooditems_brand ON FoodItems(brand)
WHERE brand IS NOT NULL;

-- Step 4: Create function for barcode lookup
CREATE OR REPLACE FUNCTION lookup_barcode(
    barcode_value VARCHAR(20)
)
RETURNS TABLE (
    food_id INT,
    food_name VARCHAR,
    display_name VARCHAR,
    brand VARCHAR,
    product_image_url TEXT,
    data_source VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        f.id::INT,
        f.name::VARCHAR,
        f.display_name::VARCHAR,
        f.brand::VARCHAR,
        f.product_image_url::TEXT,
        f.data_source::VARCHAR
    FROM FoodItems f
    WHERE f.barcode = barcode_value
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

DO $$
BEGIN
    RAISE NOTICE '✅ Created lookup_barcode() function';
END $$;

-- Summary
DO $$
DECLARE
    total_foods INT;
    foods_with_barcodes INT;
BEGIN
    SELECT COUNT(*) INTO total_foods FROM FoodItems;
    SELECT COUNT(*) INTO foods_with_barcodes FROM FoodItems WHERE barcode IS NOT NULL;
    
    RAISE NOTICE '';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Open Food Facts Migration Complete';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Total foods: %', total_foods;
    RAISE NOTICE 'Foods with barcodes: %', foods_with_barcodes;
    RAISE NOTICE '';
    RAISE NOTICE 'Ready to import:';
    RAISE NOTICE '  • USDA whole foods';
    RAISE NOTICE '  • Open Food Facts packaged products';
    RAISE NOTICE '========================================';
END $$;
