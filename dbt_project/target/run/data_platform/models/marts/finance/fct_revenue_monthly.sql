-- back compat for old kwarg name
  
  begin;
    
        
            
                
                
            
                
                
            
                
                
            
        
    

    

    merge into DEV_DB.DBT_DEV_marts_finance.fct_revenue_monthly as DBT_INTERNAL_DEST
        using DEV_DB.DBT_DEV_marts_finance.fct_revenue_monthly__dbt_tmp as DBT_INTERNAL_SOURCE
        on (
                    DBT_INTERNAL_SOURCE.customer_id = DBT_INTERNAL_DEST.customer_id
                ) and (
                    DBT_INTERNAL_SOURCE.product_category = DBT_INTERNAL_DEST.product_category
                ) and (
                    DBT_INTERNAL_SOURCE.order_month = DBT_INTERNAL_DEST.order_month
                )

    
    when matched then update set
        "CUSTOMER_ID" = DBT_INTERNAL_SOURCE."CUSTOMER_ID","PRODUCT_CATEGORY" = DBT_INTERNAL_SOURCE."PRODUCT_CATEGORY","ORDER_MONTH" = DBT_INTERNAL_SOURCE."ORDER_MONTH","ORDER_QUARTER" = DBT_INTERNAL_SOURCE."ORDER_QUARTER","ORDER_YEAR" = DBT_INTERNAL_SOURCE."ORDER_YEAR","ORDER_COUNT" = DBT_INTERNAL_SOURCE."ORDER_COUNT","LINE_ITEM_COUNT" = DBT_INTERNAL_SOURCE."LINE_ITEM_COUNT","UNITS_SOLD" = DBT_INTERNAL_SOURCE."UNITS_SOLD","GROSS_REVENUE" = DBT_INTERNAL_SOURCE."GROSS_REVENUE","TOTAL_COGS" = DBT_INTERNAL_SOURCE."TOTAL_COGS","GROSS_PROFIT" = DBT_INTERNAL_SOURCE."GROSS_PROFIT","GROSS_MARGIN_PCT" = DBT_INTERNAL_SOURCE."GROSS_MARGIN_PCT","AVG_UNIT_PRICE" = DBT_INTERNAL_SOURCE."AVG_UNIT_PRICE","AVG_DISCOUNT_PCT" = DBT_INTERNAL_SOURCE."AVG_DISCOUNT_PCT","_DBT_UPDATED_AT" = DBT_INTERNAL_SOURCE."_DBT_UPDATED_AT"
    

    when not matched then insert
        ("CUSTOMER_ID", "PRODUCT_CATEGORY", "ORDER_MONTH", "ORDER_QUARTER", "ORDER_YEAR", "ORDER_COUNT", "LINE_ITEM_COUNT", "UNITS_SOLD", "GROSS_REVENUE", "TOTAL_COGS", "GROSS_PROFIT", "GROSS_MARGIN_PCT", "AVG_UNIT_PRICE", "AVG_DISCOUNT_PCT", "_DBT_UPDATED_AT")
    values
        ("CUSTOMER_ID", "PRODUCT_CATEGORY", "ORDER_MONTH", "ORDER_QUARTER", "ORDER_YEAR", "ORDER_COUNT", "LINE_ITEM_COUNT", "UNITS_SOLD", "GROSS_REVENUE", "TOTAL_COGS", "GROSS_PROFIT", "GROSS_MARGIN_PCT", "AVG_UNIT_PRICE", "AVG_DISCOUNT_PCT", "_DBT_UPDATED_AT")

;
    commit;