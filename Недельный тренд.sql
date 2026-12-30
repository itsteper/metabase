SELECT
    d::date AS date,
    (SELECT COUNT(*)::int FROM mm.hospdoc hd WHERE hd.hosp_dt::date = d) AS admitted,
    (SELECT COUNT(*)::int FROM mm.hospdoc hd WHERE hd.leave_dt::date = d) AS discharged
FROM generate_series(CURRENT_DATE - 6, CURRENT_DATE, '1 day'::interval) d
ORDER BY d