WITH
  boundaries AS (
    SELECT
      date_trunc(
        'day',
        (now() AT time zone 'Europe/Moscow') - interval '8 hours'
      ) + interval '8 hours' AS dt2,
      date_trunc(
        'day',
        (now() AT time zone 'Europe/Moscow') - interval '8 hours'
      ) - interval '16 hours' AS dt1
  )
SELECT
  d.name,
  bed.cnt_total AS bed_all,
  bed_rep.cnt_total AS bed_repear,
  on_yesterday.cnt_on_yesterday AS cnt_on_yesterday,
  hosp.cnt_hosp AS cnt_hosp,
  hosp.cnt_hosp_selo AS cnt_hosp_selo,
  hosp.cnt_hosp_children AS cnt_hosp_children,
  hosp.cnt_hosp_olds AS cnt_hosp_olds,
  enter_of_other_dept.cnt_enter_of_other_dept AS cnt_enter_of_other_dept,
  enter_in_other_dept.cnt_enter_in_other_dept AS cnt_enter_in_other_dept,
  OUT.cnt_out_all AS cnt_out_all,
  OUT.cnt_out_in_other_mo AS cnt_out_in_other_mo,
  dead.cnt AS cnt_dead,
  on_today.cnt_on_today AS cnt_on_today,
  hosp.cnt_hosp_smp AS cnt_hosp_smp,
  hosp.cnt_hosp_samo AS cnt_hosp_samo,
  hosp.cnt_hosp_plan AS cnt_hosp_plan,
  hosp.cnt_hosp_ect AS cnt_hosp_ect
FROM
  mm.dept d
  LEFT JOIN (
    SELECT
      dp.id,
      sum(hb.cnt) AS cnt_total
    FROM
      mm.hosp_bedprofile hb
      JOIN mm.ward w ON hb.ward_id = w.id
      JOIN mm.dept dp ON dp.id = w.dept_id
      JOIN mm.dept_med_type dmt ON dmt.id = dp.dept_med_type_id
    WHERE
      w.del = 0
      AND dp.is_admission = 0
      AND dmt.parent_id = 1000
    GROUP BY
      dp.id
  ) bed ON bed.id = d.id
  LEFT JOIN (
    SELECT
      dp.id,
      sum(hb.cnt) AS cnt_total
    FROM
      mm.hosp_bedprofile hb
      JOIN mm.ward w ON hb.ward_id = w.id
      JOIN mm.ward_on_repear wr ON w.id = wr.ward_id
      JOIN mm.dept dp ON dp.id = w.dept_id
      JOIN mm.dept_med_type dmt ON dmt.id = dp.dept_med_type_id
      CROSS JOIN boundaries b
    WHERE
      (wr.beg_dt <= b.dt2)
      AND (b.dt2 <= wr.end_dt)
      AND w.del = 0
      AND dp.is_admission = 0
      AND dmt.parent_id = 1000
    GROUP BY
      dp.id
  ) bed_rep ON bed_rep.id = d.id
  LEFT JOIN (
    SELECT
      hmh.dept_id,
      count(1) AS cnt_hosp,
      count(1) FILTER (
        WHERE
          hd.liveplace_id = 2
      ) AS cnt_hosp_selo,
      count(1) FILTER (
        WHERE
          EXTRACT(
            YEAR
            FROM
              age (b.dt2, p.birth)
          ) < 18
      ) AS cnt_hosp_children,
      count(1) FILTER (
        WHERE
          EXTRACT(
            YEAR
            FROM
              age (b.dt2, p.birth)
          ) >= 60
      ) AS cnt_hosp_olds,
      count(1) FILTER (
        WHERE
          ect.dzm56 IN ('103', 'скорая помощь')
      ) AS cnt_hosp_smp,
      count(1) FILTER (
        WHERE
          ect.dzm56 = 'самотек'
      ) AS cnt_hosp_samo,
      count(1) FILTER (
        WHERE
          ect.dzm56 = 'план'
      ) AS cnt_hosp_plan,
      count(1) FILTER (
        WHERE
          ect.dzm56 IN ('103 Поликлиника', 'поликлиника', 'неотложка')
      ) AS cnt_hosp_ect
    FROM
      mm.hospdoc hd
      LEFT JOIN mm.mdoc md ON hd.mdoc_id = md.id
      LEFT JOIN mm.people p ON md.people_id = p.id
      LEFT JOIN mm.hosp_move_hist hmh ON hd.mdoc_id = hmh.mdoc_id
      AND hd.hosp_dt = hmh.in_dt
      LEFT JOIN mm.ehr_case_title ect ON hd.ehr_case_id = ect.caseid
      CROSS JOIN boundaries b
    WHERE
      hd.hosp_dt BETWEEN b.dt1 AND b.dt2
    GROUP BY
      hmh.dept_id
  ) hosp ON hosp.dept_id = d.id
  LEFT JOIN (
    SELECT
      mh.dept_id,
      count(1) AS cnt_on_yesterday
    FROM
      mm.hosp_move_hist mh
      JOIN mm.mdoc md ON md.id = mh.mdoc_id
      CROSS JOIN boundaries b
    WHERE
      mh.in_dt < b.dt1
      AND (
        mh.out_dt IS NULL
        OR mh.out_dt >= b.dt1
      )
    GROUP BY
      mh.dept_id
  ) on_yesterday ON on_yesterday.dept_id = d.id
  LEFT JOIN (
    SELECT
      mh.dept_id,
      count(1) AS cnt_on_today
    FROM
      mm.hosp_move_hist mh
      JOIN mm.mdoc md ON md.id = mh.mdoc_id
      CROSS JOIN boundaries b
    WHERE
      mh.in_dt < b.dt2
      AND (
        mh.out_dt IS NULL
        OR mh.out_dt >= b.dt2
      )
    GROUP BY
      mh.dept_id
  ) on_today ON on_today.dept_id = d.id
  LEFT JOIN (
    SELECT
      hh.dept_id,
      count(1) AS cnt_enter_of_other_dept
    FROM
      mm.hospdoc hd
      JOIN mm.mdoc md ON hd.mdoc_id = md.id
      JOIN mm.people p ON md.people_id = p.id
      JOIN mm.hosp_move_hist hh ON (hh.mdoc_id = hd.mdoc_id)
      CROSS JOIN boundaries b
    WHERE
      hh.in_dt >= b.dt1
      AND hh.in_dt < b.dt2
      AND (
        coalesce(hd.hosp_dt, date '1900-01-01') <> hh.in_dt
      )
      AND type_id = 1
    GROUP BY
      hh.dept_id
  ) enter_of_other_dept ON enter_of_other_dept.dept_id = d.id
  LEFT JOIN (
    SELECT
      hh.dept_id,
      count(1) AS cnt_enter_in_other_dept
    FROM
      mm.hospdoc hd
      JOIN mm.mdoc md ON hd.mdoc_id = md.id
      JOIN mm.people p ON md.people_id = p.id
      JOIN mm.hosp_move_hist hh ON (hh.mdoc_id = hd.mdoc_id)
      CROSS JOIN boundaries b
    WHERE
      hh.out_dt > b.dt1
      AND hh.out_dt <= b.dt2
      AND type_id = 1
      AND (
        coalesce(hd.leave_dt, date '1900-01-01') <> hh.out_dt
      )
    GROUP BY
      hh.dept_id
  ) enter_in_other_dept ON enter_in_other_dept.dept_id = d.id
  LEFT JOIN (
    SELECT
      hd.dept_id,
      count(1) AS cnt_out_all,
      count(1) FILTER (
        WHERE
          ho.v009_id IN (102, 202)
      ) AS cnt_out_in_other_mo
    FROM
      mm.hospdoc hd
      JOIN mm.mdoc md ON hd.mdoc_id = md.id
      JOIN mm.people p ON md.people_id = p.id
      JOIN mm.hosp_outcome ho ON hd.hosp_outcome_id = ho.id
      CROSS JOIN boundaries b
    WHERE
      hd.leave_dt >= b.dt1
      AND hd.leave_dt < b.dt2
    GROUP BY
      hd.dept_id
  ) OUT ON OUT.dept_id = d.id
  LEFT JOIN (
    SELECT
      hd.dept_id,
      count(*) AS cnt
    FROM
      mm.hospdoc hd
      INNER JOIN mm.mdoc md ON hd.mdoc_id = md.id
      INNER JOIN mm.people p ON md.people_id = p.id
      INNER JOIN mm.hosp_outcome ho ON hd.hosp_outcome_id = ho.id
      CROSS JOIN boundaries b
    WHERE
      hd.leave_dt >= b.dt1
      AND hd.leave_dt < b.dt2
      AND ho.v009_id IN (105, 205)
    GROUP BY
      hd.dept_id
  ) dead ON dead.dept_id = d.id
WHERE
  COALESCE(
    dead.cnt,
    OUT.cnt_out_all,
    enter_in_other_dept.cnt_enter_in_other_dept,
    enter_of_other_dept.cnt_enter_of_other_dept,
    on_today.cnt_on_today,
    on_yesterday.cnt_on_yesterday,
    hosp.cnt_hosp,
    bed_rep.cnt_total,
    bed.cnt_total
  ) IS NOT NULL
  AND d.name NOT IN (
    'Виртуальное ПО инфекционного корпуса',
    'Виртуальное ПО'
  )
ORDER BY
  d.order_