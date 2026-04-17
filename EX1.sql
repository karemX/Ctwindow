-- =====================================================
-- TP3 - WINDOW FUNCTIONS
-- EXERCICE 01
-- =====================================================

-- حذف الجدول إذا كان موجودا
DROP TABLE IF EXISTS employees;

-- إنشاء الجدول
CREATE TABLE employees (
    id INT PRIMARY KEY,
    name VARCHAR(20),
    salary INT,
    department VARCHAR(20)
);

-- إدخال البيانات
INSERT INTO employees (id, name, salary, department) VALUES
(1,'E1',5000,'Sales'),
(2,'E2',4500,'Sales'),
(3,'E3',4000,'HR'),
(4,'E4',4000,'HR'),
(5,'E5',3500,'HR'),
(6,'E6',6000,'IT'),
(7,'E7',5500,'IT'),
(8,'E8',4800,'IT'),
(9,'E9',4200,'IT'),
(10,'E10',3800,'IT');

-- =====================================================
-- 1) إعطاء رقم تسلسلي حسب الراتب من الأعلى إلى الأقل
-- =====================================================

SELECT
id,
name,
salary,
department,
ROW_NUMBER() OVER (ORDER BY salary DESC) AS row_num
FROM employees;

-- =====================================================
-- 2) ترتيب الموظفين حسب الراتب باستخدام RANK()
-- =====================================================

SELECT
id,
name,
salary,
department,
RANK() OVER (ORDER BY salary DESC) AS salary_rank
FROM employees;

-- =====================================================
-- 3) ترتيب الموظفين باستخدام DENSE_RANK()
-- =====================================================

SELECT
id,
name,
salary,
department,
DENSE_RANK() OVER (ORDER BY salary DESC) AS dense_rank_salary
FROM employees;

-- =====================================================
-- 4) تقسيم الموظفين إلى 3 مجموعات حسب الراتب
-- =====================================================

SELECT
id,
name,
salary,
department,
NTILE(3) OVER (ORDER BY salary DESC) AS salary_group
FROM employees;

-- =====================================================
-- 5) LAG() و LEAD()
-- عرض راتب الموظف السابق واللاحق
-- =====================================================

SELECT
id,
name,
salary,
department,
LAG(salary) OVER (ORDER BY salary DESC) AS previous_salary,
LEAD(salary) OVER (ORDER BY salary DESC) AS next_salary
FROM employees
ORDER BY salary DESC;

-- =====================================================
-- 6) حساب PERCENT_RANK
-- =====================================================

SELECT
id,
name,
salary,
department,
PERCENT_RANK() OVER (ORDER BY salary DESC) AS percent_rank
FROM employees;

-- =====================================================
-- 7) حساب CUME_DIST
-- =====================================================

SELECT
id,
name,
salary,
department,
CUME_DIST() OVER (ORDER BY salary DESC) AS cumulative_distribution
FROM employees;

-- =====================================================
-- 8) ROW_NUMBER لكل قسم باستخدام PARTITION BY
-- =====================================================

SELECT
id,
name,
salary,
department,
ROW_NUMBER() OVER (PARTITION BY department ORDER BY salary DESC) AS dept_rank
FROM employees;

-- =====================================================
-- 9) حساب متوسط الراتب لكل قسم
-- =====================================================

SELECT
id,
name,
salary,
department,
AVG(salary) OVER (PARTITION BY department) AS avg_salary_department
FROM employees;
-- =====================================================
-- TP3 - WINDOW FUNCTIONS
-- EXERCICE 01
-- =====================================================

-- حذف الجدول إذا كان موجودا
DROP TABLE IF EXISTS employees;

-- إنشاء الجدول
CREATE TABLE employees (
    id INT PRIMARY KEY,
    name VARCHAR(20),
    salary INT,
    department VARCHAR(20)
);

-- إدخال البيانات
INSERT INTO employees (id, name, salary, department) VALUES
(1,'E1',5000,'Sales'),
(2,'E2',4500,'Sales'),
(3,'E3',4000,'HR'),
(4,'E4',4000,'HR'),
(5,'E5',3500,'HR'),
(6,'E6',6000,'IT'),
(7,'E7',5500,'IT'),
(8,'E8',4800,'IT'),
(9,'E9',4200,'IT'),
(10,'E10',3800,'IT');

-- =====================================================
-- 1) إعطاء رقم تسلسلي حسب الراتب من الأعلى إلى الأقل
-- =====================================================

SELECT
id,
name,
salary,
department,
ROW_NUMBER() OVER (ORDER BY salary DESC) AS row_num
FROM employees;

-- =====================================================
-- 2) ترتيب الموظفين حسب الراتب باستخدام RANK()
-- =====================================================

SELECT
id,
name,
salary,
department,
RANK() OVER (ORDER BY salary DESC) AS salary_rank
FROM employees;

-- =====================================================
-- 3) ترتيب الموظفين باستخدام DENSE_RANK()
-- =====================================================

SELECT
id,
name,
salary,
department,
DENSE_RANK() OVER (ORDER BY salary DESC) AS dense_rank_salary
FROM employees;

-- =====================================================
-- 4) تقسيم الموظفين إلى 3 مجموعات حسب الراتب
-- =====================================================

SELECT
id,
name,
salary,
department,
NTILE(3) OVER (ORDER BY salary DESC) AS salary_group
FROM employees;

-- =====================================================
-- 5) LAG() و LEAD()
-- عرض راتب الموظف السابق واللاحق
-- =====================================================

SELECT
id,
name,
salary,
department,
LAG(salary) OVER (ORDER BY salary DESC) AS previous_salary,
LEAD(salary) OVER (ORDER BY salary DESC) AS next_salary
FROM employees
ORDER BY salary DESC;

-- =====================================================
-- 6) حساب PERCENT_RANK
-- =====================================================

SELECT
id,
name,
salary,
department,
PERCENT_RANK() OVER (ORDER BY salary DESC) AS percent_rank
FROM employees;

-- =====================================================
-- 7) حساب CUME_DIST
-- =====================================================

SELECT
id,
name,
salary,
department,
CUME_DIST() OVER (ORDER BY salary DESC) AS cumulative_distribution
FROM employees;

-- =====================================================
-- 8) ROW_NUMBER لكل قسم باستخدام PARTITION BY
-- =====================================================

SELECT
id,
name,
salary,
department,
ROW_NUMBER() OVER (PARTITION BY department ORDER BY salary DESC) AS dept_rank
FROM employees;

-- =====================================================
-- 9) حساب متوسط الراتب لكل قسم
-- =====================================================

SELECT
id,
name,
salary,
department,
AVG(salary) OVER (PARTITION BY department) AS avg_salary_department
FROM employees;
