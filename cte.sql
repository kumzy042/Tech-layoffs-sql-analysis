Select * from layoffs;

Select * Into layoffs_staging from Layoffs;

Select * from layoffs_staging;

--Identify duplcates using ROW NUMBER
WITH CTE_Duplicates AS (
        SELECT*,ROW_NUMBER() OVER( PARTITION BY company, [location], industry, total_laid_off, percentage_laid_off, [date], stage, country, funds_raised_millions
		     ORDER BY (SELECT NULL) 
			 ) AS row_num
			FROM layoffs_staging
 	)
	DELETE FROM CTE_Duplicates WHERE row_num >1;
Select * from layoffs_staging;

Select [date],
       TRY_CONVERT(Date, [date],101) As data_converted From layoffs_staging Where [date] is not null order by data_converted;

Select [date] From layoffs_staging Where TRY_CONVERT(DATE, [date],101) is null and [date] is not null;

Alter Table layoffs_staging Add layoff_date  Date, total_laid_off_clean int, percentage_laid_off_clean Float, funds_raised_clean Float;

Update layoffs_staging
Set layoff_date  = TRY_CONVERT (DATE, [date], 101),
    total_laid_off_clean = TRY_CONVERT (INT, total_laid_off),
	percentage_laid_off_clean = TRY_CONVERT (FLOAT, percentage_laid_off),
	funds_raised_clean   = TRY_CONVERT (FLOAT, funds_raised_millions);


Select [date], layoff_date, percentage_laid_off, percentage_laid_off_clean, funds_raised_clean, funds_raised_millions, total_laid_off, total_laid_off_clean from layoffs_staging;
Alter Table layoffs_staging Drop Column [date], total_laid_off, percentage_laid_off, funds_raised_millions; 
Select Top 20 * From layoffs_staging;

Select company, industry, country From layoffs_staging where industry is Null;
Select company, industry From layoffs_staging Where company IN ('Airbnb', 'Juul', 'Carvana') Order By company;

Update t1 Set t1.industry = t2.industry From layoffs_staging t1 JOIN layoffs_staging t2
      On t1.company = t2.company Where t1.industry is Null And t2.industry is not null;

Select company, industry From layoffs_staging Where industry is null

Select Distinct industry From layoffs_staging Order By industry;
Select Distinct country From layoffs_staging Order By country;
Select Distinct stage From layoffs_staging Order By stage;

Update layoffs_staging Set industry = 'Crypto' where industry IN ('Crypto Currency', 'CryptoCurrency')
Update layoffs_staging Set country = REPLACE(country, '.', '') where country like 'United States%';

Alter Table layoffs_staging Alter Column stage NVARCHAR(255) NULL;
Update layoffs_staging Set stage = Null where stage = 'Unknown';
Select Top 20 * From layoffs_staging Order By layoff_date Desc;
Select COUNT(*) As total_rows From layoffs_staging;
Select SUM(case when company is null then 1 else 0 end) as null_company,
       SUM(case when industry is null then 1 else 0 end) as null_industry,
       SUM(case when country is null then 1 else 0 end) as null_country,
       SUM(case when stage is null then 1 else 0 end) as null_stage,
       SUM(case when layoff_date is null then 1 else 0 end) as null_date,
       SUM(case when total_laid_off_clean is null then 1 else 0 end) as null_total,
       SUM(case when funds_raised_clean is null then 1 else 0 end) as null_funds 
From layoffs_staging;
Delete From layoffs_staging Where total_laid_off_clean is null and percentage_laid_off_clean is null;
Select count(*) as total_rows from layoffs_staging;
Select * from layoffs_staging order by layoff_date desc;
Select column_name, Data_type from INFORMATION_SCHEMA.COLUMNS where TABLE_NAME = 'layoffs_staging' Order by ORDINAL_POSITION;

--High level summary of the entire dataset
SELECT
    COUNT(*) As total_companies,
	SUM(total_laid_off_clean) As total_people_laid_off,
	MAX(total_laid_off_clean) As hightest_single_layoff,
	MIN(total_laid_off_clean) As lowest_single_layoff,
	ROUND(AVG(CAST(total_laid_off_clean As FLOAT)),0) AS avg_layoff_per_company,
	MIN(layoff_date) AS earliest_layoff,
	MAX(layoff_date) As lastest_layoff
	FROM layoffs_staging;

--Which companies cut the most job overall
     Select Top 10 company, sum(total_laid_off_clean) As total_laid_off, Max(percentage_laid_off_clean) As max_percentage_cut From layoffs_staging
	  where total_laid_off_clean is not null Group By company Order By total_laid_off desc

	--Companies that completely shut down (1.0 = 100%)
	Select company, industry, country, total_laid_off_clean, percentage_laid_off_clean, funds_raised_clean, layoff_date
	From layoffs_staging where percentage_laid_off_clean =1 Order by funds_raised_clean desc;

--Which industries were hit hardest
Select industry, SUM(total_laid_off_clean) As total_laid_off, Count(*) As number_of_companies, Round(Avg(Cast(total_laid_off_clean As Float)), 0)
As avg_laid_off From layoffs_staging where industry is not null and total_laid_off_clean is not null group by industry order by total_laid_off desc;

--Which countries were most affected
Select country, SUM(total_laid_off_clean) As total_laid_off, Count(*) As number_of_companies 
From layoffs_staging where total_laid_off_clean is not null Group By country order by total_laid_off desc;


-- How layoffs trended year over year
Select year(layoff_date) AS layoff_year, SUM(total_laid_off_clean) As total_laid_off, COUNT(*) As number_of_events, MAX(total_laid_off_clean) AS biggest_single_layoff
From layoffs_staging where layoff_date is not null and total_laid_off_clean is not null group by YEAR(layoff_date) Order by layoff_year;

--Month by month breakdown to see the wave of layoffs
Select FORMAT(layoff_date, 'yyyy-MM') As layoff_month, Sum(total_laid_off_clean) as total_laid_off from layoffs_staging where layoff_date is not null 
Group by FORMAT(layoff_date, 'yyyy-MM') Order by layoff_month;

--Cumulative layoffs month by month (very impressive for portfolio)
With monthly_totals As (
  Select FORMAT(layoff_date, 'yyyy-MM') As layoff_month, SUM(total_laid_off_clean) As monthly_total From layoffs_staging where layoff_date is not null
  and total_laid_off_clean is not null Group by FORMAT(layoff_date, 'yyyy-MM'))
Select layoff_month, monthly_total, SUM(monthly_total) over (order by layoff_month rows between UNBOUNDED PRECEDING and CURRENT ROW) as rolling_total From monthly_totals order by layoff_month;

--Best layoff ranking per year (very advanced query)
With yearly_rankings As (
     Select company, YEAR(layoff_date) as layoff_year, Sum(total_laid_off_clean) As total_laid_off from layoffs_staging
	 where layoff_date is not null and total_laid_off_clean is not null group by company, YEAR(layoff_date)),
ranked as (
    Select *, Dense_rank() over (partition by layoff_year Order by total_laid_off desc) as ranking from yearly_rankings)
	select * from ranked where ranking <= 5 order by layoff_year, ranking;

--did startup stage affect layoff severity?
Select stage, COUNT(*) As number_of_companies, SUM(total_laid_off_clean) as total_laid_off, ROUND(avg(cast(total_laid_off_clean as float)), 0) as avg_laid_off
from layoffs_staging where stage is not null and total_laid_off_clean is not null group by stage order by total_laid_off desc;




