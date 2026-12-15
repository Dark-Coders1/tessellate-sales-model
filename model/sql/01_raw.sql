-- Raw layer: every CSV as-is, every column as text.
create schema raw;

create table raw.ridgeback_customer           as select * from read_csv('data/ridgeback/customer.csv',            all_varchar = true, header = true);
create table raw.ridgeback_item               as select * from read_csv('data/ridgeback/item.csv',                all_varchar = true, header = true);
create table raw.ridgeback_ar_invoice_header  as select * from read_csv('data/ridgeback/ar_invoice_header.csv',   all_varchar = true, header = true);
create table raw.ridgeback_ar_invoice_detail  as select * from read_csv('data/ridgeback/ar_invoice_detail.csv',   all_varchar = true, header = true);
create table raw.wexcombe_customer_account    as select * from read_csv('data/wexcombe/customer_account.csv',     all_varchar = true, header = true);
create table raw.wexcombe_stock_item          as select * from read_csv('data/wexcombe/stock_item.csv',           all_varchar = true, header = true);
create table raw.wexcombe_sop_document        as select * from read_csv('data/wexcombe/sop_document.csv',         all_varchar = true, header = true);
create table raw.wexcombe_sop_document_line   as select * from read_csv('data/wexcombe/sop_document_line.csv',    all_varchar = true, header = true);
create table raw.finance_control_totals       as select * from read_csv('data/reference/finance_control_totals.csv', all_varchar = true, header = true);
create table raw.fx_rates_monthly             as select * from read_csv('data/reference/fx_rates_monthly.csv',    all_varchar = true, header = true);
create table raw.product_family_map           as select * from read_csv('data/reference/product_family_map.csv',  all_varchar = true, header = true);
