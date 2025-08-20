--Websites Promo Analysis
-- Gal Schwartz
--------------------------------------------------------------------------
USE psdb
GO
--------------------------------------------------------------------------
--View all records from main tables
--------------------------------------------------------------------------
SELECT * FROM websites
SELECT * FROM campaigns
SELECT * FROM w_stats
--------------------------------------------------------------------------
--Join websites, campaigns, and stats with impressions, clicks, purchases
--------------------------------------------------------------------------
--1.
SELECT	web.website_name,
		wstat.w_day,
		c.c_id,
		wstat.impressions,
		wstat.clicks,
		wstat.purchases
FROM websites web JOIN w_stats wstat
				  ON web.website_id = wstat.w_id
				  JOIN campaigns c 
				  ON c.c_id = wstat.c_id
--------------------------------------------------------------------------
--Total clicks per campaign channel for GameSpot (date filter applied)
--------------------------------------------------------------------------
--1.
SELECT	web.website_name,
		c.c_name AS 'campaign_channel',
		SUM(wstat.clicks) AS 'Sum_Clicks'
FROM websites web JOIN w_stats wstat
				  ON web.website_id = wstat.w_id
				  JOIN campaigns c 
				  ON c.c_id = wstat.c_id
WHERE web.website_name = 'GameSpot' AND (wstat.w_day BETWEEN '2020-08-01' AND '2020-08-14')
GROUP BY web.website_name, c.c_name
ORDER BY web.website_name, c.c_name
--------------------------------------------------------------------------
--Compare clicks per day with next day clicks (LEAD)
--------------------------------------------------------------------------
--2.
SELECT	web.website_name,
		wstat.w_day,
		c.c_name AS 'campaign_channel',
		wstat.clicks AS 'Current_Day_Clicks',
		LEAD(wstat.clicks) OVER(PARTITION BY c.c_name ORDER BY wstat.w_day) AS 'Next_Day_Clicks',
		LEAD(wstat.clicks) OVER(PARTITION BY c.c_name ORDER BY wstat.w_day) - (wstat.clicks) AS 'Diff'
FROM websites web JOIN w_stats wstat
				  ON web.website_id = wstat.w_id
				  JOIN campaigns c 
				  ON c.c_id = wstat.c_id
WHERE web.website_name = 'GameSpot' AND (wstat.w_day BETWEEN '2020-08-01' AND '2020-08-14')
------------------------------------------------------------------------------------
--Finding minimum and maximum daily differences in clicks per campaign (using CTE)
------------------------------------------------------------------------------------

--3.
;WITH Diff_CTE AS
		(
		SELECT	web.website_name,
				wstat.w_day,
				c.c_name AS 'campaign_channel',
				wstat.clicks AS 'Current_Day_Clicks',
				LEAD(wstat.clicks) OVER(PARTITION BY c.c_name ORDER BY wstat.w_day) AS 'Next_Day_Clicks',
				LEAD(wstat.clicks) OVER(PARTITION BY c.c_name ORDER BY wstat.w_day) - (wstat.clicks) AS 'Diff'
		FROM websites web JOIN w_stats wstat
						  ON web.website_id = wstat.w_id
						  JOIN campaigns c 
						  ON c.c_id = wstat.c_id
		WHERE web.website_name = 'GameSpot' AND (wstat.w_day BETWEEN '2020-08-01' AND '2020-08-14')
		)
SELECT	campaign_channel, 
		MIN(Diff) AS 'min_diff',
		MAX(Diff) AS 'max_diff'
FROM Diff_CTE
GROUP BY campaign_channel
----------------------------------------------------------------------
--Compare clicks with next week clicks (LEAD with offset 7)
----------------------------------------------------------------------

--4.
SELECT	web.website_name,
		wstat.w_day,
		c.c_name AS 'campaign_channel',
		wstat.clicks AS 'Current_Day_Clicks',
		LEAD(wstat.clicks, 7) OVER(PARTITION BY c.c_name ORDER BY wstat.w_day) AS 'Next_Week_Clicks',
		LEAD(wstat.clicks, 7) OVER(PARTITION BY c.c_name ORDER BY wstat.w_day) - wstat.clicks AS 'Diff'
FROM websites web JOIN w_stats wstat
				  ON web.website_id = wstat.w_id
				  JOIN campaigns c 
				  ON c.c_id = wstat.c_id
WHERE web.website_name = 'GameSpot' AND (wstat.w_day BETWEEN '2020-08-01' AND '2020-08-14')

-----------------------------------------------------------------------------------------


SELECT * FROM websites
SELECT * FROM campaigns
SELECT * FROM w_stats
-----------------------------------------------------------------------------------------
--Difference between current purchases and first day purchases
-----------------------------------------------------------------------------------------
--1.
SELECT	web.website_name,
		wstat.w_day,
		c_name AS 'Campaign_Channel',
		wstat.purchases,
		FIRST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day) AS 'purchases_day_1',
		wstat.purchases - FIRST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day) AS 'diff_from_day_1'
FROM websites web JOIN w_stats wstat
				  ON web.website_id = wstat.w_id
				  JOIN campaigns c 
				  ON c.c_id = wstat.c_id
WHERE web.website_name = 'PlayCenter' AND (wstat.w_day BETWEEN '2020-08-14' AND '2020-08-28') AND c_name = 'Google'
ORDER BY wstat.w_day
-----------------------------------------------------------------------------------------
--Show days where purchases dropped compared to first day
-----------------------------------------------------------------------------------------

--2.
;WITH Diff_CTE AS
		(
		SELECT	web.website_name,
				wstat.w_day,
				c_name AS 'Campaign_Channel',
				wstat.purchases,
				FIRST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day) AS 'purchases_day_1',
				wstat.purchases - FIRST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day) AS 'diff_from_day_1'
		FROM websites web JOIN w_stats wstat
						  ON web.website_id = wstat.w_id
						  JOIN campaigns c 
						  ON c.c_id = wstat.c_id
		WHERE web.website_name = 'PlayCenter' AND (wstat.w_day BETWEEN '2020-08-14' AND '2020-08-28') AND c_name = 'Google'
		)
SELECT * 
FROM Diff_CTE
WHERE diff_from_day_1 < 0
-----------------------------------------------------------------------------------------
--Difference between purchases and last day purchases
-----------------------------------------------------------------------------------------

--3.
SELECT	web.website_name,
		wstat.w_day,
		c_name AS 'Campaign_Channel',
		wstat.purchases,
		LAST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day
												ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS 'purchases_last_day',
		wstat.purchases - LAST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day
												ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS 'diff_from_last_day'
FROM websites web JOIN w_stats wstat
				  ON web.website_id = wstat.w_id
				  JOIN campaigns c 
				  ON c.c_id = wstat.c_id
WHERE web.website_name = 'PlayCenter' 
	  AND (wstat.w_day BETWEEN '2020-08-14' AND '2020-08-28') 
	  AND c_name = 'Google'
-----------------------------------------------------------------------------------------
--Show days where purchases exceeded last day purchases (using CTE)
-----------------------------------------------------------------------------------------
--4.
;WITH Purchases_Diff_CTE AS
		(
		SELECT	web.website_name,
				wstat.w_day,
				c_name AS 'Campaign_Channel',
				wstat.purchases,
				LAST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day
														ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS 'purchases_last_day',
				wstat.purchases - LAST_VALUE(wstat.purchases) OVER(ORDER BY wstat.w_day
														ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS 'diff_from_last_day'
		FROM websites web JOIN w_stats wstat
						  ON web.website_id = wstat.w_id
						  JOIN campaigns c 
						  ON c.c_id = wstat.c_id
		WHERE web.website_name = 'PlayCenter' 
			  AND (wstat.w_day BETWEEN '2020-08-14' AND '2020-08-28') 
			  AND c_name = 'Google'
		)
SELECT *
FROM Purchases_Diff_CTE
WHERE diff_from_last_day > 0