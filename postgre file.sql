CREATE SCHEMA IF NOT EXISTS bank_churn;
SET search_path TO bank_churn;

CREATE TABLE customer_info (
    CustomerId INT , 
    Surname VARCHAR(100),
    CreditScore INT,
    Geography VARCHAR(50),
    Gender VARCHAR(10),
    Age NUMERIC,
    Tenure INT,
    EstimatedSalary VARCHAR(100)
);


CREATE TABLE account_info (
    CustomerId INT,
    Balance VARCHAR(100),
    NumOfProducts INT,
    HasCrCard VARCHAR(10),
    Tenure INT,
    IsActiveMember VARCHAR(10),
    Exited INT
);


SELECT * FROM bank_churn.customer_info;



COPY customer_info(CustomerId,Surname, CreditScore, Geography, Gender, Age, Tenure, EstimatedSalary)
FROM 'D:\customer churn\customer_info1.csv'
DELIMITER ','
CSV HEADER;

SELECT * FROM bank_churn.customer_info;
UPDATE bank_churn.customer_info SET geography = 'France' WHERE geography in ('FRA','French');
SELECT DISTINCT geography FROM bank_churn.customer_info;



COPY account_info(CustomerId, Balance, NumOfProducts, HasCrCard, Tenure, IsActiveMember, Exited)
FROM 'D:\customer churn\account_info1.csv'
DELIMITER ','
CSV HEADER;

SELECT *  FROM account_info;



-- the notebook saves its result in bank_churn.final_bank_churn
SELECT customer_name, country, age, balance, churn_probability, risk_segment 
FROM bank_churn.final_bank_churn
WHERE risk_segment IN ('High Risk', 'Medium Risk')
ORDER BY churn_probability DESC
LIMIT 10;

SELECT * FROM bank_churn.final_bank_churn;

SELECT risk_segment, COUNT(*) AS customers, SUM(balance) AS balance_at_risk
FROM bank_churn.final_bank_churn
GROUP BY risk_segment;

SELECT COUNT(*) FROM bank_churn.final_bank_churn;

SELECT COUNT(*), COUNT(DISTINCT customer_name)
FROM bank_churn.final_bank_churn;

SELECT COUNT(*) AS total_rows,
       COUNT(customer_id) AS non_null_ids,
       COUNT(DISTINCT customer_id) AS unique_ids
FROM bank_churn.final_bank_churn;

SELECT customer_id, customer_name, country, balance, churn_probability, risk_segment
FROM bank_churn.final_bank_churn
WHERE customer_name IS NULL OR customer_name = 'Unknown';



-- repeated customer ids in the two tables
SELECT CustomerId, COUNT(*) FROM customer_info GROUP BY CustomerId HAVING COUNT(*) > 1;
SELECT CustomerId, COUNT(*) FROM account_info GROUP BY CustomerId HAVING COUNT(*) > 1;

-- join rows vs unique customers
SELECT COUNT(*) AS joined_rows, COUNT(DISTINCT c.CustomerId) AS unique_customers
FROM customer_info c
INNER JOIN account_info a ON c.CustomerId = a.CustomerId;

-- HasCrCard is a copy of IsActiveMember in this table, the notebook fixes it from the clean file
SELECT HasCrCard, IsActiveMember, COUNT(*)
FROM account_info
GROUP BY 1, 2 ORDER BY 1, 2;

-- churn rate by number of products
SELECT total_products,
       COUNT(*) AS customers,
       SUM(actual_churn) AS churned,
       ROUND(100.0 * SUM(actual_churn) / COUNT(*), 2) AS churn_rate_pct
FROM bank_churn.final_bank_churn
GROUP BY total_products
ORDER BY total_products;
