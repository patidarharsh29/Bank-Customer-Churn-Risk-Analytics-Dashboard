# 🏦 Customer Retention & Revenue Risk Suite

An end-to-end bank churn project. It predicts which customers are likely to leave, groups them into Low, Medium and High risk, and shows the result in a 3-page Power BI dashboard connected to PostgreSQL.

**At a glance:** 10,000 customers, 20.37% churn rate, 771 High Risk customers holding €72.3M, Gradient Boosting model with 85.95% test accuracy and 0.85 ROC-AUC.

---

## Dashboard Preview

| Executive Overview | Churn Deep-Dive | Target Customer List |
|---|---|---|
| ![Executive Overview](https://github.com/patidarharsh29/Bank-Customer-Churn-Risk-Analytics-Dashboard/blob/main/Snapshot%20of%20the%20Dashboard%201.png) | ![Churn Deep-Dive](https://github.com/patidarharsh29/Bank-Customer-Churn-Risk-Analytics-Dashboard/blob/main/Snapshot%20of%20the%20Dashboard%202.png) | ![Target Customer List](https://github.com/patidarharsh29/Bank-Customer-Churn-Risk-Analytics-Dashboard/blob/main/Snapshot%20of%20the%20Dashboard%203.png) |

---

## Business Problem

Most bank reports show who already left. This project looks at who is likely to leave next, so a retention team can contact them first and focus on the customers who hold the most money.

---

## Tech Stack

| Layer | Tool |
|---|---|
| Database | PostgreSQL (custom `bank_churn` schema) |
| Data processing | Python (pandas, numpy, sqlalchemy) |
| Machine learning | scikit-learn (Logistic Regression, Decision Tree, Random Forest, Gradient Boosting) |
| Visualization | Power BI Desktop (DAX, Power Query) |
| Files | `.sql` for database setup, `.ipynb` for the ML pipeline, `.pbix` for the dashboard |

---

## Data Source

Two relational tables were created and loaded in PostgreSQL:

- **`customer_info`**: CustomerId, Surname, CreditScore, Geography, Gender, Age, Tenure, EstimatedSalary
- **`account_info`**: CustomerId, Balance, NumOfProducts, HasCrCard, Tenure, IsActiveMember, Exited

Both tables are joined on `CustomerId` to build the feature set. The dataset has 10,000 customers.

---

## Project Pipeline

### 1. Database setup (`postgre_file.sql`)

Creates the `bank_churn` schema with the two tables, loads the CSVs with `COPY`, standardizes Geography values, and holds the checks and summary queries used later (row counts, segment totals, null checks).

### 2. Cleaning and ML pipeline (`data_cleaning.ipynb`)

The notebook connects to PostgreSQL with SQLAlchemy, pulls the joined data and runs the full flow:

- Removed currency symbols and commas from `Balance` and `EstimatedSalary`, then cast them to float
- Converted `HasCrCard` and `IsActiveMember` from Yes/No to 1/0
- Dropped duplicate `CustomerId` rows
- Created a `zero_balance` flag
- Filled missing numeric values with column medians
- Applied `StandardScaler` to numeric columns and `OneHotEncoder` to `country` and `gender`
- Split the data 80/20 with stratification (`random_state=42`)
- Trained four models and picked the best one by test accuracy

After the comparison, the best model was retrained on all 10,000 rows to produce a `churn_probability` (0 to 100) for every customer.

**Risk segments (fixed business cutoffs):**
```python
if prob >= 70:   return 'High Risk'
elif prob >= 40: return 'Medium Risk'
else:            return 'Low Risk'
```

The predictions were written back to PostgreSQL and the table was later renamed to `bank_churn.final_bank_churn`, which is the table Power BI reads.

### 3. Power BI dashboard (`Customer_Churn___Risk_Analytics_Dashboard.pbix`)

Power BI reads the predictions table from PostgreSQL. DAX measures drive the KPI cards and dynamic filters (age, country, active status, risk segment, gender).

- **Executive Overview:** total customers, total churned, balance at risk, churn rate, High Risk count, customers by risk segment, customers by age group and risk segment, churned and High Risk count by country
- **Churn Deep-Dive:** churn rate by gender, tenure, balance status, age group and country, and churned customers by number of products and credit card
- **Target Customer List:** customer-level table with churn probability and a colour-coded risk segment, plus summaries by age group and by country and activity

---

## Model Results

All numbers below are on the 20% test set (2,000 customers, 407 of them churned).

| Model | Test accuracy |
|---|---|
| Logistic Regression | 80.20% |
| Decision Tree | 77.85% |
| Random Forest | 85.70% |
| **Gradient Boosting** | **85.95%** |

A model that predicts "no churn" for everyone would score about 79.65% here (1,593 of 2,000 customers stayed), so accuracy alone is not enough to judge the models. Churned-class results for Gradient Boosting (trained on the 80% train split only):

| Metric | Value |
|---|---|
| ROC-AUC | 0.8465 |
| Precision (churned) | 0.76 |
| Recall (churned) | 0.45 |
| F1 (churned) | 0.56 |

Confusion matrix at the default 0.5 threshold:

|  | Predicted stay | Predicted churn |
|---|---|---|
| **Actually stayed** | 1,537 | 56 |
| **Actually churned** | 225 | 182 |

At 0.5 the model misses more than half of the customers who leave, so I tested lower decision thresholds:

| Threshold | Precision | Recall | F1 |
|---|---|---|---|
| 0.50 | 0.76 | 0.45 | 0.56 |
| 0.40 | 0.68 | 0.50 | 0.58 |
| **0.30** | **0.60** | **0.58** | **0.59** |
| 0.25 | 0.55 | 0.64 | 0.59 |
| 0.20 | 0.50 | 0.70 | 0.58 |

A threshold of 0.30 gives the most balanced trade-off: recall rises from 45% to 58% while precision stays at 60%. A bank with cheap retention offers could go lower, and one with costly offers could stay higher.

---

## Key Insights

- **Germany has the highest churn.** Germany is at 32.44%, against 16.67% for Spain and 16.15% for France.
- **Churn peaks at 51 to 65.** This age group loses 52.96% of its customers, compared with 7.52% for ages 18 to 30 and 19.58% for ages 31 to 50.
- **Women churn more than men.** 25.07% against 16.46%, a gap of about 8.6 points.
- **Customers with a balance churn more.** 24.08% for customers with a balance against 13.82% for zero-balance customers, so the money at risk is not small.
- **The dashboard shows where the money sits.** The 771 High Risk customers hold €72.3M (9.5% of the €764.9M total balance). Adding the 811 Medium Risk customers brings the exposed balance to about €146M (19%).

| Segment | Customers | Balance |
|---|---|---|
| Low Risk | 8,418 | €618.8M |
| Medium Risk | 811 | €73.7M |
| High Risk | 771 | €72.3M |

**Suggested action:** start retention offers with High Risk customers in Germany and in the 51 to 65 age group, then move to Medium Risk.

---

## Data Validation Note

The PostgreSQL table had 10,000 rows but Power BI showed 9,997 customers. A Power Query step (`customer_name <> null`) was removing 3 customers whose surname was empty. I removed the filter and replaced the empty names with "Unknown", so the dashboard now matches the database at 10,000 customers and a 20.37% churn rate.

---

## Limitations

- The 0.30 threshold was chosen by looking at the test set. A separate validation set (or cross-validation) is the better method.
- The best model was picked by test accuracy, and the final probabilities come from a model retrained on all rows, so the scores shown in the dashboard are slightly optimistic for customers the model has already seen.
- The 40 and 70 risk cutoffs in the dashboard are fixed business rules and are separate from the 0.30 evaluation threshold above.
- The data is a single snapshot with no dates, so the dashboard cannot show churn trends over time.

---

## How to Run This Project

### Prerequisites
- PostgreSQL installed and running
- Python 3.8+
- Power BI Desktop

### Steps

1. **Set up the database**
   ```bash
   psql -U postgres -d projects -f postgre_file.sql
   ```
   The `COPY` paths in the SQL file point to local folders. Change them to where your CSV files are.

2. **Install Python dependencies**
   ```bash
   pip install pandas numpy sqlalchemy scikit-learn psycopg2-binary
   ```

3. **Run the notebook**

   Open `data_cleaning.ipynb` in Jupyter and update the connection string:
   ```python
   from sqlalchemy import create_engine
   engine = create_engine("postgresql://postgres:<your_password>@localhost:5432/projects")
   ```
   The last cell saves the predictions with `if_exists='replace'`, which overwrites the existing predictions table. Run it only when you want to refresh the predictions.

4. **Open the dashboard**

   Open `Customer_Churn___Risk_Analytics_Dashboard.pbix` in Power BI Desktop and point the data source at your PostgreSQL instance (table `bank_churn.final_bank_churn`), then refresh.

---

## Project Structure

```
customer-churn-analytics/
│
├── postgre_file.sql                                 # DB schema, data load, checks
├── data_cleaning.ipynb                              # Cleaning, ML pipeline, model evaluation
├── Customer_Churn___Risk_Analytics_Dashboard.pbix   # Power BI dashboard
├── screenshots/                                     # Dashboard images used in this README
└── README.md
```

---

## Author

**Harsh Patidar**
B.Tech (ECE), SATI Vidisha, 2026. Looking for entry-level data analyst roles.

[LinkedIn](https://www.linkedin.com/in/harshpatidar1) | [GitHub](https://github.com/patidarharsh29)
