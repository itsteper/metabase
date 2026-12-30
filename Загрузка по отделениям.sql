SELECT
    h.dept_id::text AS dept_id,
    d.name AS dept_name,
    COUNT(*)::int AS current_count,
    COALESCE(d.bed_cnt, 0) AS capacity,
    CASE WHEN COALESCE(d.bed_cnt, 0) > 0
         THEN ROUND(COUNT(*) * 100.0 / d.bed_cnt, 1)
         ELSE 0 END AS occupancy_pct
FROM mm.hosp_move_hist h
JOIN mm.dept d ON d.id = h.dept_id
WHERE h.out_dt IS NULL
  AND h.dept_id NOT IN (
  --исключаем приемные по ID из mm.dept
      '129d596f-40b9-4271-a953-772dca8887e7',
      '0e850853-bb4a-4fd6-872f-4e12ab1f5df8',
      'd2639aca-2acc-4c63-a406-7b7d94453cc1',
      'adf4ecc7-a0ec-485d-b457-0110cee7b5b8'
  )
GROUP BY h.dept_id, d.name, d.bed_cnt, d.order_
ORDER BY d.order_