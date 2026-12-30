WITH date_range AS (
    SELECT
        ({{dt1}}::date + INTERVAL '9 hours') AS start_dt,
        ({{dt2}}::date + INTERVAL '9 hours') AS end_dt
),
ib_format AS (
    SELECT value AS ib_num_format
    FROM mm.adj
    WHERE section = 'IB' AND key = 'DISPLAY_NUM_FORMAT'
    LIMIT 1
)
SELECT
    to_char(hr.input_dt, 'DD.MM.YYYY HH24:MI') AS input_dt,
    md.surname || ' ' || md.name || COALESCE(' ' || md.patron, '') AS fio,
    to_char(p.birth, 'DD.MM.YYYY') AS birth,
    CASE
        WHEN age(hr.input_dt, p.birth) < interval '1 year' THEN
            extract(month from age(hr.input_dt, p.birth))::text || ' мес ' ||
            extract(day from age(hr.input_dt, p.birth))::text || ' дн'
        ELSE
            extract(year from age(hr.input_dt, p.birth))::text || ' лет'
    END AS age,
    COALESCE(ad_f.full_str, ad_r.full_str, '') AS addr,
    mm.mdoc_get_num_format(
        md.num, md.year, md.num_org, md.num_filial, md.num_type, mdtp.id, mdtp.class,
        (SELECT ib_num_format FROM ib_format)
    ) AS mednum,
    icd.name || ' (' || icd.kod || ')' AS adm_ds,
    t.sent_diag AS ref_ds,
    t.duty_num,
    t.sent_clinic,
    t.dzm56,
    d.name AS dept,
    (
        SELECT string_agg(dm.name || to_char(m.in_dt, ' DD.MM.YYYY HH24:MI'), ',' || chr(13))
        FROM mm.hosp_move_hist m
        JOIN mm.dept dm ON dm.id = m.dept_id
        WHERE m.mdoc_id = md.id
    ) AS hist
FROM mm.people p
JOIN mm.mdoc md ON md.people_id = p.id
JOIN mm.mdoc_type mdtp ON mdtp.id = md.mdoc_type_id
JOIN mm.ambticket a ON a.mdoc_id = md.id
JOIN mm.hosp_refuse hr ON hr.ambticket_id = a.id
JOIN mm.ehr_case_title t ON t.caseid = a.ehr_case_id
LEFT JOIN mm.addr ad_r ON p.reg_addr_id = ad_r.id
LEFT JOIN mm.addr ad_f ON p.fact_addr_id = ad_f.id
LEFT JOIN mm.icd10 icd ON icd.id = hr.admission_icd10_id
LEFT JOIN mm.dept d ON d.id = hr.dept_id
WHERE
    hr.input_dt BETWEEN (SELECT start_dt FROM date_range) AND (SELECT end_dt FROM date_range)

UNION ALL

SELECT
    to_char(h.input_dt, 'DD.MM.YYYY HH24:MI') AS input_dt,
    md.surname || ' ' || md.name || COALESCE(' ' || md.patron, '') AS fio,
    to_char(p.birth, 'DD.MM.YYYY') AS birth,
    CASE
        WHEN age(h.input_dt, p.birth) < interval '1 year' THEN
            extract(month from age(h.input_dt, p.birth))::text || ' мес ' ||
            extract(day from age(h.input_dt, p.birth))::text || ' дн'
        ELSE
            extract(year from age(h.input_dt, p.birth))::text || ' лет'
    END AS age,
    COALESCE(ad_f.full_str, ad_r.full_str, '') AS addr,
    mm.mdoc_get_num_format(
        md.num, md.year, md.num_org, md.num_filial, md.num_type, mdtp.id, mdtp.class,
        (SELECT ib_num_format FROM ib_format)
    ) AS mednum,
    icd.name || ' (' || icd.kod || ')' AS adm_ds,
    t.sent_diag AS ref_ds,
    t.duty_num,
    t.sent_clinic,
    t.dzm56,
    d.name AS dept,
    (
        SELECT string_agg(dm.name || to_char(m.in_dt, ' DD.MM.YYYY HH24:MI'), ',' || chr(13))
        FROM mm.hosp_move_hist m
        JOIN mm.dept dm ON dm.id = m.dept_id
        WHERE m.mdoc_id = md.id
    ) AS hist
FROM mm.people p
JOIN mm.mdoc md ON md.people_id = p.id
JOIN mm.mdoc_type mdtp ON mdtp.id = md.mdoc_type_id
JOIN mm.hospdoc h ON h.mdoc_id = md.id
JOIN mm.ehr_case_title t ON t.caseid = h.ehr_case_id
LEFT JOIN mm.addr ad_r ON p.reg_addr_id = ad_r.id
LEFT JOIN mm.addr ad_f ON p.fact_addr_id = ad_f.id
LEFT JOIN mm.icd10 icd ON icd.id = h.admission_icd10_id
LEFT JOIN mm.dept d ON d.id = h.dept_id
WHERE
    h.input_dt BETWEEN (SELECT start_dt FROM date_range) AND (SELECT end_dt FROM date_range)

ORDER BY dzm56, input_dt;