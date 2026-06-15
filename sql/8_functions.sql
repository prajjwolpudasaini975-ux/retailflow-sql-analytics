-- ================================================
-- FUNCTION 1: fn_profit_margin
-- ------------------------------------------------
-- Purpose  : Calculate profit margin percentage
--            Handles division by zero safely
-- Returns  : DECIMAL(8,2) — margin as percentage
-- Usage    : SELECT fn_profit_margin(profit, sales)
--            SELECT fn_profit_margin(292297, 2326534)
--            → returns 12.56
-- ================================================
DROP function IF EXISTS fn_profit_margin
DELIMITER //
CREATE FUNCTION fn_profit_margin (p_profit decimal(10,2), p_sales decimal(10,2))
returns decimal(10,2)
DETERMINISTIC
BEGIN
     if p_sales = 0  or p_sales is null then
     return 0.00;
     end if;
     return round(p_profit/p_sales *100,2);
end //
DELIMITER ;     

-- ================================================
-- FUNCTION 2: fn_discount_band
-- ------------------------------------------------
-- Purpose  : Convert raw discount decimal to
--            readable band label
--            Eliminates repeated CASE statements
-- Returns  : VARCHAR(30) — band label
-- Usage    : SELECT fn_discount_band(0.35)
--            → returns '5. Very High (>30%)'
--            SELECT fn_discount_band(discount)
--            FROM fact_sales
-- ================================================
drop function if exists fn_discount_band;
delimiter //
create function fn_discount_band (p_discount decimal(4,2))
returns varchar(30)
deterministic
begin
return case
       when p_discount = 0 then '1. No Discount'
	   when p_discount <= 0.10 then '2. Low (1-10)%'
       when p_discount <= 0.20 then '3. Medium (11-20)%'
       when p_discount <= 0.30 then '4. High (21-30)%'
       else                         '5. Very High (>30%)'
end;
end //
delimiter ;

-- ================================================
-- FUNCTION 3: fn_customer_label
-- ------------------------------------------------
-- Purpose  : Classify customer profitability
--            based on loss order % and total profit
--            Three-tier classification discovered
--            during sp_customer_profile testing
-- Returns  : VARCHAR(20) — customer label
-- Usage    : SELECT fn_customer_label(72.45, -1980)
--            → returns 'Losing Horse'
--            SELECT fn_customer_label(40.00, -1980)
--            → returns 'Net Loss Customer'
--            SELECT fn_customer_label(18.09, 5000)
--            → returns 'Profitable'
-- ================================================
drop function if exists fn_customer_label
DELIMITER //
create function fn_customer_label (p_loss_order_pct decimal(8,2),p_total_profit DECIMAL(12,2))
returns varchar(50)
DETERMINISTIC
BEGIN
RETURN
      CASE
		WHEN p_loss_order_pct > 50  THEN 'Losing Horse'
        WHEN p_total_profit   < 0   THEN 'Net Loss Customer'
        ELSE                             'Profitable'
END;
END //
DELIMITER ;        

