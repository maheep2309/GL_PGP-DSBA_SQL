use new_wheels_dumpfile;
-- Question 1:
-- Find the total number of customers who have placed orders. What is the distribution of the customers across states? [4 marks]
-- Hint: For each state, count the number of customers
SELECT COUNT(*) AS customers_registered from customer_t c;

SELECT 
	COUNT(DISTINCT o.customer_id) AS total_customers
FROM order_t o
INNER JOIN customer_t c ON o.customer_id = c.customer_id;

SELECT 
    c.state, 
    COUNT(DISTINCT o.customer_id) AS total_customers
FROM customer_t c
JOIN order_t o ON c.customer_id = o.customer_id
GROUP BY c.state
ORDER BY total_customers DESC;

-- Question 2:
-- Which are the top 5 vehicle makers preferred by the customers? [4 marks]
-- Hint: For each vehicle make what is the count of the customers.

SELECT 
    p.vehicle_maker, 
    COUNT(DISTINCT o.customer_id) AS customer_count
FROM order_t o
JOIN product_t p ON o.product_id = p.product_id
GROUP BY p.vehicle_maker
ORDER BY customer_count DESC
LIMIT 5;


-- Question 3:
-- Which is the most preferred vehicle maker in each state? [4 marks]
-- Hint: Use the window function RANK() to rank based on the count of customers for each state and vehicle maker. 
-- After ranking, take the vehicle maker whose rank is 1.

SELECT state, vehicle_maker, customer_count
FROM (
    SELECT 
        c.state, 
        p.vehicle_maker, 
        COUNT(DISTINCT o.customer_id) AS customer_count,
        RANK() OVER (PARTITION BY c.state ORDER BY COUNT(DISTINCT o.customer_id) DESC) AS rank_order
    FROM order_t o
    JOIN customer_t c ON o.customer_id = c.customer_id
    JOIN product_t p ON o.product_id = p.product_id
    GROUP BY c.state, p.vehicle_maker
) AS RankedVehicles
WHERE rank_order = 1;

-- Question 4:
-- Find the overall average rating given by the customers. What is the average rating in each quarter? [5 marks]
-- Consider the following mapping for ratings:
-- “Very Bad”: 1, “Bad”: 2, “Okay”: 3, “Good”: 4, “Very Good”: 5
-- Hint: Use subquery and assign numerical values to feedback categories using a CASE statement. 
-- Then, calculate the average feedback count per quarter. Use a subquery to convert feedback 
-- into numerical values and group by quarter_number to compute the average.

SELECT 
    CASE 
        WHEN quarter_number = '5' THEN 'Overall' 
        ELSE quarter_number 
    END AS quarter_number,
    avg_rating
FROM (
    -- Compute the average rating per quarter
    SELECT 
        fm.quarter_number, 
        AVG(fm.rating) AS avg_rating
    FROM (
        -- Mapping customer feedback to numerical values
        SELECT 
            o.quarter_number,
            CASE o.customer_feedback
                WHEN 'Very Bad' THEN 1
                WHEN 'Bad' THEN 2
                WHEN 'Okay' THEN 3
                WHEN 'Good' THEN 4
                WHEN 'Very Good' THEN 5
            END AS rating
        FROM order_t o
    ) AS fm
    GROUP BY fm.quarter_number

    UNION ALL

    -- Compute the overall average rating
    SELECT 
        '5' AS quarter_number, -- Temporary placeholder for sorting
        AVG(fm.rating) AS avg_rating
    FROM (
        SELECT 
            o.quarter_number,
            CASE o.customer_feedback
                WHEN 'Very Bad' THEN 1
                WHEN 'Bad' THEN 2
                WHEN 'Okay' THEN 3
                WHEN 'Good' THEN 4
                WHEN 'Very Good' THEN 5
            END AS rating
        FROM order_t o
    ) AS fm
) AS FinalResults

ORDER BY 
    CASE 
        WHEN quarter_number = 'Overall' THEN 5 -- Ensures "Overall" appears at the bottom
        ELSE quarter_number
    END;

-- Question 5:
-- Find the percentage distribution of feedback from the customers. Are customers getting more dissatisfied over time? [5 marks]
-- Hint: Calculate the percentage of each feedback type by using conditional aggregation. 
-- For each feedback category, use a CASE statement to count the occurrences and then divide by the total count of feedback for the quarter, multiplied by 100 to get the percentage. 
-- Finally, group by quarter_number and order the results to reflect the correct sequence.

SELECT 
    quarter_number,
    COUNT(CASE WHEN customer_feedback = 'Very Bad' THEN 1 END) * 100.0 / COUNT(*) AS percent_very_bad,
    COUNT(CASE WHEN customer_feedback = 'Bad' THEN 1 END) * 100.0 / COUNT(*) AS percent_bad,
    COUNT(CASE WHEN customer_feedback = 'Okay' THEN 1 END) * 100.0 / COUNT(*) AS percent_okay,
    COUNT(CASE WHEN customer_feedback = 'Good' THEN 1 END) * 100.0 / COUNT(*) AS percent_good,
    COUNT(CASE WHEN customer_feedback = 'Very Good' THEN 1 END) * 100.0 / COUNT(*) AS percent_very_good
FROM order_t
GROUP BY quarter_number
ORDER BY quarter_number;


-- Question 6:
-- What is the trend of the number of orders by quarter? [3 marks]
-- Hint: Count the number of orders for each quarter.

SELECT 
    quarter_number, 
    COUNT(order_id) AS total_orders
FROM order_t
GROUP BY quarter_number
ORDER BY quarter_number;


-- Question 7:
-- Calculate the net revenue generated by the company. What is the quarter-over-quarter % change in net revenue? [5 marks]
-- Hint: Net Revenue is the amount obtained by multiplying the number of units sold by the price after deducting the discounts applied.
-- Quarter over Quarter percentage change in revenue means what is the change in revenue from the subsequent quarter to the previous quarter in percentage.
-- Calculate the revenue for each quarter by summing the quantity of product and the discounted vehicle price. Use the LAG function to get the revenue from the previous quarter, and then compute the quarter-over-quarter percentage change based on the current and previous revenue values.
-- Ensure the results are ordered by quarter_number to maintain the correct sequence.

SELECT 
    qr.quarter_number,
    qr.net_revenue AS net_quarter_revenue,
    LAG(qr.net_revenue) OVER (ORDER BY qr.quarter_number) AS previous_quarter_revenue,
    (qr.net_revenue - LAG(qr.net_revenue) OVER (ORDER BY qr.quarter_number)) 
    * 100.0 / LAG(qr.net_revenue) OVER (ORDER BY qr.quarter_number) AS revenue_change_percent,
    tr.total_annual_revenue
FROM (
    -- Calculating net revenue per quarter
    SELECT 
        quarter_number,
        SUM(quantity * vehicle_price * (1 - discount)) AS net_revenue
    FROM order_t
    GROUP BY quarter_number
) AS qr

-- Cross join to add total revenue to every row
CROSS JOIN (
    -- Calculating total net revenue generated by the company
    SELECT 
        SUM(quantity * vehicle_price * (1 - discount)) AS total_annual_revenue
    FROM order_t
) AS tr;

-- Question 8:
-- What is the trend of net revenue and orders by quarters? [4 marks]
-- Hint: Find out the sum of net revenue and count the number of orders for each quarter.

SELECT 
    quarter_number, 
    SUM(quantity * vehicle_price * (1 - discount)) AS total_net_revenue,
    COUNT(order_id) AS total_orders
FROM order_t
GROUP BY quarter_number
ORDER BY quarter_number;

-- Question 9:
-- What is the average discount offered for different types of credit cards? [3 marks]
-- Hint: Find out the average of discount for each credit card type.

SELECT 
    c.credit_card_type, 
    AVG(o.discount) AS avg_discount
FROM order_t o
JOIN customer_t c ON o.customer_id = c.customer_id
GROUP BY c.credit_card_type
ORDER BY avg_discount DESC;

-- Question 10:
-- What is the average time taken to ship the placed orders for each quarter? [3 marks]
-- Hint: Please use the julianday function instead of the DATEDIFF function to find the difference between the ship date and the order date.
-- The SQL Playground Editor is built on the SQLite platform, which doesn’t support the DATEDIFF function available in MySQL

SELECT 
    quarter_number, 
    AVG(DATEDIFF(ship_date, order_date)) AS avg_shipping_time
FROM order_t
GROUP BY quarter_number
ORDER BY quarter_number;

-- Overview of Business Metrics

SELECT SUM(quantity * vehicle_price * (1 - discount)) AS total_revenue 
FROM order_t;

SELECT COUNT(order_id) AS total_orders 
FROM order_t;

SELECT COUNT(DISTINCT customer_id) AS total_customers 
FROM order_t;

SELECT AVG(
    CASE customer_feedback
        WHEN 'Very Bad' THEN 1
        WHEN 'Bad' THEN 2
        WHEN 'Okay' THEN 3
        WHEN 'Good' THEN 4
        WHEN 'Very Good' THEN 5
    END
) AS average_rating
FROM order_t;

SELECT SUM(quantity * vehicle_price * (1 - discount)) AS last_quarter_revenue
FROM order_t
WHERE quarter_number = (SELECT MAX(quarter_number) FROM order_t);

SELECT COUNT(order_id) AS last_quarter_orders
FROM order_t
WHERE quarter_number = (SELECT MAX(quarter_number) FROM order_t);

SELECT AVG(DATEDIFF(ship_date, order_date)) AS avg_days_to_ship
FROM order_t;

SELECT 
    (COUNT(CASE WHEN customer_feedback IN ('Good', 'Very Good') THEN 1 END) * 100.0) / COUNT(customer_feedback) AS percent_good_feedback
FROM order_t;