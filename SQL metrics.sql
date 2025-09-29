WITH table_1 AS (SELECT user_id
, DATE_TRUNC('month', payment_date)::date AS payment_month
, sum(revenue_amount_usd) AS revenue
FROM project.games_payments AS gp
GROUP BY 1,2),

table_2 AS (
SELECT user_id
, payment_month
, revenue
, lag(payment_month) OVER (PARTITION BY user_id ORDER BY payment_month) AS previous_paid_month
, lead(payment_month) OVER (PARTITION BY user_id ORDER BY payment_month) AS next_paid_month
, lag(revenue) OVER (PARTITION BY user_id ORDER BY payment_month) AS previous_revenue
, (payment_month - INTERVAL '1 month') ::date  AS prev_calendar_month
, (payment_month + INTERVAL '1 month') ::date  AS next_calendar_month
FROM table_1)

SELECT t2.user_id 
,  payment_month
, revenue
, gpu.game_name 
, gpu.age
, gpu.language 
       -- New paid users / New MRR
, CASE WHEN previous_paid_month IS NULL THEN 1 ELSE 0 END AS new_paid_users
, CASE WHEN previous_paid_month IS NULL THEN revenue ELSE 0 END AS new_MRR
--     -- Churned Users / Churned Revenue через revenue і prev_revenue
, CASE WHEN next_paid_month IS NULL OR next_paid_month != next_calendar_month
       THEN revenue ELSE 0 END AS churned_revenue
, CASE WHEN next_paid_month  IS NULL OR next_paid_month != next_calendar_month
      THEN 1 ELSE 0 END AS churned_users                                 
, CASE WHEN next_paid_month IS NULL OR next_paid_month != next_calendar_month 
       THEN next_calendar_month END AS churn_month
              -- Expansion / Contraction MRR
, CASE WHEN previous_paid_month = prev_calendar_month 
       AND revenue > previous_revenue
       THEN revenue - previous_revenue ELSE 0 END AS expansion_mrr
, CASE WHEN previous_paid_month = prev_calendar_month 
       AND revenue < previous_revenue
       THEN previous_revenue - revenue ELSE 0 END AS contraction_mrr       
FROM table_2 t2
LEFT JOIN project.games_paid_users AS gpu
ON t2.user_id = gpu.user_id





