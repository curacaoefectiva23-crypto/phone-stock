-- Initial import: 14 variants from DETALLES.xlsx. Run once after schema.sql.
insert into public.products(brand,model,variant,storage,battery_percent,color,pro_price,sale_price,details,stock)
values
('IPHONE','13','NORMAL','128 GB',100,'NEGRO',1100,1600,'',null),
('IPHONE','14','PLUS','256 GB',100,'AZUL',2000,2500,'',null),
('IPHONE','14','NORMAL','128 GB',90,'BLANCO',1500,2000,'',null),
('IPHONE','15','NORMAL','128 GB',90,'NEGRO',1800,2300,'ESIM',null),
('IPHONE','16','PRO MAX','512 GB',90,'GRIS',3600,4100,'',null),
('IPHONE','16','PRO MAX','256 GB',96,'GRIS',3100,3600,'',null),
('IPHONE','16','PRO MAX','256 GB',90,'NEGRO',3100,3600,'',null),
('IPHONE','16','PRO MAX','1 TB',93,'NEGRO',3900,4400,'',null),
('IPHONE','16','PLUS','128 GB',100,'BLANCO',2500,3000,'',null),
('IPHONE','16','PRO MAX','256 GB',93,'BLANCO',3200,3700,'',null),
('IPHONE','17','PRO MAX','256 GB',90,'AZUL',4100,4600,'',null),
('IPHONE','17','PRO MAX','256 GB',92,'NARANJA',3800,4300,'',null),
('IPHONE','17','NORMAL','256 GB',100,'BLANCO',2800,3300,'45 CICLOS',null),
('IPHONE','17','PRO','256 GB',93,'NEGRO',3300,3800,'',null);
