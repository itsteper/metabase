SELECT
    d.name AS dept_name,
    COUNT(*) FILTER (WHERE hd.hosp_dt::date = CURRENT_DATE)::int AS admitted,
    COUNT(*) FILTER (WHERE hd.leave_dt::date = CURRENT_DATE)::int AS discharged
FROM mm.hospdoc hd
JOIN mm.dept d ON d.id = hd.dept_id
WHERE (hd.hosp_dt::date = CURRENT_DATE
        OR hd.leave_dt::date = CURRENT_DATE)
  AND hd.dept_id NOT IN (
  --исключаем приемные по ID из mm.dept
      '129d596f-40b9-4271-a953-772dca8887e7',
      '0e850853-bb4a-4fd6-872f-4e12ab1f5df8',
      'd2639aca-2acc-4c63-a406-7b7d94453cc1',
      'adf4ecc7-a0ec-485d-b457-0110cee7b5b8'
  )
GROUP BY d.name, d.order_
ORDER BY d.order_