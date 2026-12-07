-- Corrige cubre_canasta en SQL Server sin recrear las tablas.
-- Umbral per capita: CBF $784.61 / 4 = $196.15
update hogar_guayaquil
set cubre_canasta = case
    when cast(replace(ingpc,',','.') as float) >= 196.15 then 'Si cubre CBF'
    else 'No cubre CBF'
end
where cubre_canasta <> 'Sin dato'

-- verificacion: No cubre = 3877, Si cubre = 6565
select cubre_canasta, count(*) as total
from hogar_guayaquil
where cubre_canasta <> 'Sin dato'
group by cubre_canasta
