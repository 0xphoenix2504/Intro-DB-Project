-- 06: Manager reports. Screenshot each result.
USE hospital_management_db;

-- Q1. List all appointments with patient, doctor and department names.
SELECT a.appointment_id, p.full_name AS patient, d.full_name AS doctor, dp.department_name, a.appointment_date, a.status
FROM appointments a
JOIN patients p ON p.patient_id = a.patient_id
JOIN doctors d ON d.doctor_id = a.doctor_id
JOIN departments dp ON dp.department_id = d.department_id
ORDER BY a.appointment_date;

-- Q2. Show every department and its doctors, including departments with no doctors.
SELECT dp.department_name, d.full_name
FROM departments dp LEFT JOIN doctors d ON d.department_id = dp.department_id
ORDER BY dp.department_name;

-- Q3. Who supervises each doctor? (self join)
SELECT d.full_name AS doctor, COALESCE(s.full_name, 'No supervisor') AS supervisor
FROM doctors d LEFT JOIN doctors s ON s.doctor_id = d.supervisor_id;

-- Q4. Show all rooms and who is in them now, including empty rooms.
SELECT r.room_number, r.room_type, p.full_name AS patient
FROM admissions a
JOIN patients p ON p.patient_id = a.patient_id
RIGHT JOIN rooms r ON r.room_id = a.room_id AND a.discharge_date IS NULL
ORDER BY r.room_number;

-- Q5. Which medications were prescribed to each patient?
SELECT p.full_name, m.med_name, pi.quantity, pr.prescription_date
FROM prescriptions pr
JOIN patients p ON p.patient_id = pr.patient_id
JOIN prescription_items pi ON pi.prescription_id = pr.prescription_id
JOIN medications m ON m.medication_id = pi.medication_id
ORDER BY p.full_name;

-- Q6. Patients with a chronic condition who were admitted and still owe money.
SELECT DISTINCT p.full_name, mp.chronic_conditions, i.total_amount, i.status
FROM patients p
JOIN patient_medical_profiles mp ON mp.patient_id = p.patient_id
JOIN admissions a ON a.patient_id = p.patient_id
JOIN invoices i ON i.patient_id = p.patient_id
WHERE mp.chronic_conditions IS NOT NULL AND i.status IN ('Unpaid', 'Partially Paid');

-- Q7. Completed appointments with expensive doctors (fee 500+) for female patients.
SELECT p.full_name, d.full_name AS doctor, d.consultation_fee, a.appointment_date
FROM appointments a
JOIN patients p ON p.patient_id = a.patient_id
JOIN doctors d ON d.doctor_id = a.doctor_id
WHERE a.status = 'Completed' AND d.consultation_fee >= 500 AND p.gender = 'Female';

-- Q8. How many appointments were there each month, by status?
SELECT DATE_FORMAT(appointment_date, '%Y-%m') AS month, COUNT(*) AS total,
 SUM(status = 'Completed') AS completed, SUM(status = 'Cancelled') AS cancelled, SUM(status = 'No-Show') AS no_show
FROM appointments GROUP BY month ORDER BY month;

-- Q9. What is the money collected each month?
SELECT DATE_FORMAT(payment_date, '%Y-%m') AS month, SUM(amount) AS collected
FROM payments GROUP BY month ORDER BY month;

-- Q10. What is the consultation revenue billed by each department?
SELECT dp.department_name, SUM(i.total_amount) AS billed
FROM invoices i
JOIN appointments a ON a.appointment_id = i.appointment_id
JOIN doctors d ON d.doctor_id = a.doctor_id
JOIN departments dp ON dp.department_id = d.department_id
WHERE i.status <> 'Cancelled'
GROUP BY dp.department_name ORDER BY billed DESC;

-- Q11. How many units and what value were dispensed per medication category?
SELECT m.category, SUM(pi.quantity) AS units, SUM(pi.quantity * m.unit_price) AS value_at_current_price
FROM prescription_items pi JOIN medications m ON m.medication_id = pi.medication_id
GROUP BY m.category;

-- Q12. Which medications cost more than their category average?
SELECT med_name, category, unit_price FROM medications m
WHERE unit_price > (SELECT AVG(unit_price) FROM medications WHERE category = m.category);

-- Q13. Which doctors charge above the hospital average fee?
SELECT full_name, consultation_fee FROM doctors
WHERE consultation_fee > (SELECT AVG(consultation_fee) FROM doctors);

-- Q14. Which invoices are the largest in the hospital?
SELECT invoice_id, patient_id, total_amount FROM invoices
WHERE total_amount = (SELECT MAX(total_amount) FROM invoices);

-- Q15. What share of the total billing does each patient represent?
SELECT p.full_name, SUM(i.total_amount) AS billed,
 ROUND(100 * SUM(i.total_amount) / (SELECT SUM(total_amount) FROM invoices WHERE status <> 'Cancelled'), 1) AS pct
FROM patients p JOIN invoices i ON i.patient_id = p.patient_id
WHERE i.status <> 'Cancelled'
GROUP BY p.patient_id, p.full_name ORDER BY billed DESC;

-- Q16. Most and least expensive medication in each category.
SELECT m.category, m.med_name, m.unit_price
FROM medications m
WHERE m.unit_price = (SELECT MAX(unit_price) FROM medications WHERE category = m.category)
   OR m.unit_price = (SELECT MIN(unit_price) FROM medications WHERE category = m.category)
ORDER BY m.category, m.unit_price DESC;

-- Q17. Top 2 busiest doctors in each department.
SELECT * FROM (
 SELECT dp.department_name, d.full_name, COUNT(a.appointment_id) AS visits,
  DENSE_RANK() OVER (PARTITION BY dp.department_id ORDER BY COUNT(a.appointment_id) DESC) AS rnk
 FROM departments dp
 JOIN doctors d ON d.department_id = dp.department_id
 LEFT JOIN appointments a ON a.doctor_id = d.doctor_id
 GROUP BY dp.department_id, dp.department_name, d.doctor_id, d.full_name
) t WHERE rnk <= 2;

-- Q18. Which patients never booked an appointment?
SELECT p.patient_id, p.full_name FROM patients p
LEFT JOIN appointments a ON a.patient_id = p.patient_id
WHERE a.appointment_id IS NULL;

-- Q19. Which medications were never prescribed?
SELECT med_name FROM medications m
WHERE NOT EXISTS (SELECT 1 FROM prescription_items pi WHERE pi.medication_id = m.medication_id);

-- Q20. Which rooms were never used?
SELECT room_number, room_type FROM rooms
WHERE room_id NOT IN (SELECT room_id FROM admissions);

-- Q21. Classify patients as Gold, Silver or Bronze by total paid.
SELECT p.full_name, COALESCE(SUM(pay.amount), 0) AS paid,
 CASE WHEN COALESCE(SUM(pay.amount), 0) >= 5000 THEN 'Gold'
      WHEN COALESCE(SUM(pay.amount), 0) >= 2000 THEN 'Silver'
      ELSE 'Bronze' END AS tier
FROM patients p
LEFT JOIN invoices i ON i.patient_id = p.patient_id
LEFT JOIN payments pay ON pay.invoice_id = i.invoice_id
GROUP BY p.patient_id, p.full_name ORDER BY paid DESC;

-- Q22. Which medications need restocking?
SELECT med_name, stock_qty,
 CASE WHEN stock_qty < 10 THEN 'Critical' WHEN stock_qty < 100 THEN 'Low' ELSE 'OK' END AS stock_level
FROM medications ORDER BY stock_qty;

-- Q23. What was each patient's latest appointment? (correlated)
SELECT p.full_name, a.appointment_date, a.status
FROM appointments a JOIN patients p ON p.patient_id = a.patient_id
WHERE a.appointment_date = (SELECT MAX(appointment_date) FROM appointments WHERE patient_id = a.patient_id);

-- Q24. Which patients were treated by a doctor from Cardiology? (non-correlated, 3 levels)
SELECT full_name FROM patients WHERE patient_id IN (
 SELECT patient_id FROM appointments WHERE status = 'Completed' AND doctor_id IN (
  SELECT doctor_id FROM doctors WHERE department_id = (
   SELECT department_id FROM departments WHERE department_name = 'Cardiology')));

-- Q25. Which departments bill more than the average department?
SELECT department_name, billed FROM (
 SELECT dp.department_name, SUM(i.total_amount) AS billed
 FROM invoices i JOIN appointments a ON a.appointment_id = i.appointment_id
 JOIN doctors d ON d.doctor_id = a.doctor_id
 JOIN departments dp ON dp.department_id = d.department_id
 GROUP BY dp.department_name) x
WHERE billed > (SELECT AVG(total) FROM (
 SELECT SUM(i.total_amount) AS total
 FROM invoices i JOIN appointments a ON a.appointment_id = i.appointment_id
 JOIN doctors d ON d.doctor_id = a.doctor_id
 GROUP BY d.department_id) y);

-- Q26. What is the outstanding balance of every unpaid invoice and how old is it?
SELECT i.invoice_id, p.full_name, i.total_amount - COALESCE(SUM(pay.amount), 0) AS balance,
 DATEDIFF(CURDATE(), i.invoice_date) AS days_old
FROM invoices i JOIN patients p ON p.patient_id = i.patient_id
LEFT JOIN payments pay ON pay.invoice_id = i.invoice_id
WHERE i.status IN ('Unpaid', 'Partially Paid')
GROUP BY i.invoice_id, p.full_name, i.total_amount, i.invoice_date
ORDER BY days_old DESC;

