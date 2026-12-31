# Customer Retention & Revenue Risk Suite

A bank churn project. It finds which customers are likely to leave next, how much money they hold, and shows everything in a 3-page Power BI dashboard.

## In simple words

- A bank wants to keep its customers. Every customer who leaves is lost money.
- I used past data of 10,000 customers. 2,037 of them (20.37%) had already left.
- I trained a machine learning model that gives every customer a score for how likely they are to leave.
- I tagged the customers who are still with the bank as **Low**, **Medium** or **High** risk.
- **287 customers are High Risk and hold about €27.5M.** These are the first ones a retention team should call.

## Contents

1. [Dashboard preview](#dashboard-preview)
2. [The business problem](#the-business-problem)
3. [How it works](#how-it-works)
4. [Data](#data)
5. [Model](#model)
6. [Risk segments](#risk-segments)
7. [Key findings](#key-findings)
8. [What I changed after review](#what-i-changed-after-review)
9. [Limitations](#limitations)
10. [How to run it](#how-to-run-it)
11. [Project structure](#project-structure)

---

## Dashboard preview

| Executive Overview | Churn Deep-Dive | Target Customer List |
|---|---|---|
| ![Executive Overview](Snapshot%20of%20the%20Dashboard%201.png) | ![Churn Deep-Dive](Snapshot%20of%20the%20Dashboard%202.png) | ![Target Customer List](Snapshot%20of%20the%20Dashboard%203.png) |

| Page | What it shows |
|---|---|
| Executive Overview | Total customers, total churned, churn rate, High Risk count and the balance of High Risk customers. Customers by risk segment, by age group and by country. A target card shows a churn goal that is 20% below the churn rate of the selected customers (16.30% with no filters). The Risk Segment filter does not change this goal. |
| Churn Deep-Dive | Churn rate by gender, tenure, balance status, age group, country and number of products. |
| Target Customer List | Customers still with the bank who are High or Medium risk, sorted from the highest to the lowest churn probability. Cards for the High Risk balance, High Risk count, average churn probability of current customers and High Risk customers who are active members. Summaries by age group and by country. |

All pages have filters for age, country, active status, risk segment and gender.

Colours used in the dashboard:

| Colour | Meaning |
|---|---|
| Red | High churn or High Risk |
| Yellow | Medium |
| Green | Low |
| Steel blue | Customers who already left |

---

## The business problem

Most bank reports show who already left. This project asks a different question: who is likely to leave next? If the bank knows that, it can contact those customers first, and start with the ones who hold the most money.

Customers who already left stay in the data for analysis, but they are not counted as targets because the bank can no longer keep them.

---

## How it works

```
Kaggle files  ->  PostgreSQL  ->  Python (clean, train, score)  ->  PostgreSQL  ->  Power BI
 (2 tables)       (join)          pandas + scikit-learn             final_bank_churn   (3 pages)
```

| Step | Tool | What happens |
|---|---|---|
| 1. Store | PostgreSQL | Two tables are loaded from CSV files and joined on `CustomerId`. |
| 2. Clean | Python (pandas) | Fix text columns, remove repeated rows, repair a corrupted column. |
| 3. Train | scikit-learn | Four models are compared. Gradient Boosting scores best. |
| 4. Score | scikit-learn | Every customer gets a churn probability from 0 to 100. |
| 5. Save | PostgreSQL | The result is saved to `bank_churn.final_bank_churn`. |
| 6. Show | Power BI | The dashboard imports that table and shows the results. |

---

## Data

**Source:** a public churn dataset from Kaggle.

The download had three files: a messy workbook with two sheets (customer info and account info), a clean file, and a data dictionary. I built the project from the messy workbook and used the clean file to check and repair it.

| Table | Columns |
|---|---|
| `customer_info` | CustomerId, Surname, CreditScore, Geography, Gender, Age, Tenure, EstimatedSalary |
| `account_info` | CustomerId, Balance, NumOfProducts, HasCrCard, Tenure, IsActiveMember, Exited |

A short description of every column is in `Bank_Churn_Data_Dictionary.csv`.

**Problems I found in the data and what I did**

| Problem | What I did |
|---|---|
| France was written three ways (France, FRA, French) | Standardized it with an `UPDATE` in PostgreSQL |
| Balance and salary were text with a euro sign and commas | Cleaned and converted to numbers in pandas |
| Two CustomerId values were repeated, so the join gave 10,004 rows | Dropped the repeated rows and kept 10,000 customers |
| 3 customers had a salary of -999999 (a placeholder) | Treated it as missing and filled it with the median |
| 3 surnames were empty | Replaced them with "Unknown" |
| Some surnames contain a "?" because of a broken character in the source files | Left as is, it does not affect the analysis |
| `HasCrCard` was an exact copy of `IsActiveMember` in the messy file | Compared with the clean file and repaired it (details below) |
| Power BI showed 9,997 customers instead of 10,000 | A Power Query filter removed the 3 empty names. I removed the filter. |

**How I found the corrupted column.** I matched my data with the clean file on `CustomerId`. `IsActiveMember`, `Exited` and `NumOfProducts` matched 100%. `HasCrCard` matched only 50%. So `HasCrCard` was the wrong column, and the notebook restores the real values from the clean file. The `account_info` table in PostgreSQL still holds the original messy values. The repaired values are in `final_bank_churn`.

---

## Model

I compared four models on the same 80/20 split (8,000 customers to train, 2,000 to test, 407 of the test customers had left).

| Model | Test accuracy |
|---|---|
| Logistic Regression | 80.20% |
| Decision Tree | 78.50% |
| Random Forest | 85.00% |
| **Gradient Boosting** | **85.85%** |

Accuracy alone is not enough here. A model that says "nobody will leave" would be right for 79.65% of the test customers (1,593 of 2,000 stayed) and would catch no one. So I also checked precision, recall and ROC-AUC for Gradient Boosting.

| Metric | Meaning in plain words | Value |
|---|---|---|
| ROC-AUC | How well the model separates leavers from stayers (0.5 is a coin flip, 1.0 is perfect) | 0.8476 |
| Precision | Of the customers the model flags, how many really leave | 0.76 |
| Recall | Of the customers who really leave, how many the model catches | 0.44 |

At the default 0.50 threshold the model misses more than half of the customers who leave. So I tested lower thresholds:

| Threshold | Precision | Recall | F1 |
|---|---|---|---|
| 0.50 | 0.76 | 0.44 | 0.56 |
| 0.40 | 0.70 | 0.51 | 0.59 |
| **0.30** | **0.60** | **0.58** | **0.59** |
| 0.25 | 0.55 | 0.65 | 0.59 |
| 0.20 | 0.50 | 0.71 | 0.59 |

Going from 0.50 to 0.30 raises recall from 44% to 58% and lowers precision from 76% to 60%. I chose 0.30 because missing a customer who leaves costs more than sending one extra retention offer.

Confusion matrix at 0.30 (accuracy 83.55%, 1,671 of 2,000 correct):

|  | Predicted stay | Predicted leave |
|---|---|---|
| **Actually stayed** | 1,434 | 159 |
| **Actually left** | 170 | 237 |

---

## Risk segments

Every customer gets a churn probability. I used 5-fold cross-validation, so each score comes from a model that did not train on that customer. Customers who already left get their own tag.

| Segment | Rule | Customers | Balance |
|---|---|---|---|
| High Risk | 50% or more | 287 | €27.5M |
| Medium Risk | 30% to 50% | 478 | €44.9M |
| Low Risk | under 30% | 7,198 | €506.8M |
| Already Churned | left the bank | 2,037 | about €185.6M (already lost) |

The 30% line matches the 0.30 threshold from the model section. Everyone above it (High and Medium together) is a customer the model would flag.

---

## Key findings

**Who leaves**

| Group | Churn rate |
|---|---|
| Germany | 32.44% (Spain 16.67%, France 16.15%) |
| Age 51 to 65 | 52.96% (age 18 to 30: 7.52%, age 31 to 50: 19.58%) |
| Women | 25.07% (men: 16.46%) |
| Customers with a balance | 24.08% (zero balance: 13.82%) |

**Number of products**

| Products | Customers | Churn rate |
|---|---|---|
| 1 | 5,084 | 27.71% |
| 2 | 4,590 | 7.58% |
| 3 | 266 | 82.71% |
| 4 | 60 | 100% |

Customers with 3 or 4 products almost always leave. These groups are small, and the data does not say why they leave.

**Where the money sits.** The 287 High Risk customers hold €27.5M, which is 4.7% of the €579.3M that current customers hold. Adding the 478 Medium Risk customers gives 765 customers and about €72.4M (12.5%). 75 of the 287 High Risk customers are active members.

**Where the High Risk customers are**

| Country | High Risk customers | Age group | High Risk customers |
|---|---|---|---|
| Germany | 144 | 18 to 30 | 5 |
| France | 95 | 31 to 50 | 197 |
| Spain | 48 | 51 to 65 | 75 |
|  |  | Above 65 | 10 |

Germany has half of the High Risk customers (144 of 287) while it has about a quarter of all customers (2,509 of 10,000). Most High Risk customers are aged 31 to 50 (197 of 287). Many customers aged 51 to 65 have already left (528 of 997), so fewer of them are still left to keep.

**Suggested action:** start retention offers with the High Risk customers in Germany and in the 31 to 50 age group, then move to Medium Risk.

---

## What I changed after review

My first version trained the best model on all 10,000 rows and then scored the same rows. It showed 771 High Risk customers holding €72.3M, but 710 of them had already left the bank. The model had seen them during training, so it gave them very high scores.

I fixed it in three ways:

1. Scores now come from cross-validation.
2. Customers who already left have their own tag (Already Churned).
3. Risk is counted only for the 7,963 customers still with the bank.

The High Risk group became 287 customers holding €27.5M. These numbers are smaller than the first version, but they are real.

---

## Limitations

- I picked the 0.30 threshold by looking at the test set. A separate validation set or cross-validation is the better method.
- The scaler and encoder were fitted on all rows before the split and the folds. This is a small form of leakage.
- I chose the best model by test accuracy on one split.
- The 50% and 30% risk lines are my own choice. They are not based on the real cost of an offer.
- The data is one snapshot with no dates, so it cannot show churn over time. The model finds current customers who look like those who left, but it cannot say when they might leave.
- The repair of `HasCrCard` needs the clean file from the same Kaggle download.

---

## How to run it

**You need:** PostgreSQL, Python 3.8 or newer, Power BI Desktop.

1. **Create the database tables.** Open `postgre file.sql` in pgAdmin and change the CSV paths in the `COPY` lines. Run the table and load parts.
2. **Install the Python packages.**
   ```bash
   pip install pandas numpy sqlalchemy scikit-learn psycopg2-binary
   ```
3. **Run the notebook** `data cleaning.ipynb`. Before you run it:
   - Put your own password in the connection string in the second cell.
   - Download the clean file from the Kaggle dataset page and save it next to the notebook as `Bank_Churn_cleaned.csv` (or change `CLEAN_PATH`).

   The last cell saves the result to `bank_churn.final_bank_churn` and replaces the table if it exists.
4. **Open the dashboard.** Open `Customer_Churn_&_Risk_Analytics_Dashboard.pbix` in Power BI Desktop, point the data source to your PostgreSQL database (table `bank_churn.final_bank_churn`) and click Refresh.

---

## Project structure

```
Bank-Customer-Churn-Risk-Analytics-Dashboard/
│
├── postgre file.sql                                  # tables, data load, checks
├── data cleaning.ipynb                               # cleaning, model, scoring
├── Customer_Churn_&_Risk_Analytics_Dashboard.pbix    # Power BI dashboard
├── customer_info1.csv                                # customer data
├── account_info1.csv                                 # account data
├── Bank_Churn_Data_Dictionary.csv                    # column descriptions
├── Snapshot of the Dashboard 1.png                   # Executive Overview
├── Snapshot of the Dashboard 2.png                   # Churn Deep-Dive
├── Snapshot of the Dashboard 3.png                   # Target Customer List
└── README.md
```

---

## Author

**Harsh Patidar**
B.Tech (ECE), SATI Vidisha, 2026. Looking for entry-level data analyst roles.

[LinkedIn](https://www.linkedin.com/in/harshpatidar1) | [GitHub](https://github.com/patidarharsh29)
