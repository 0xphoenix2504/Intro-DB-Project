-- 05: Daily operations with before/after. Run once, top to bottom, on fresh data.
-- Op 7 shows an error on purpose: in Workbench run block by block,
-- or: mysql --force < 05_operations.sql
USE hospital_management_db;

-- Op 1: Book an appointment
SELECT * FROM appointments WHERE patient_id = 14;
CALL sp_book_appointment(14, 12, '2026-12-28', '11:00:00');
SELECT * FROM appointments WHERE patient_id = 14;

-- Op 2: Complete appointment 49 and issue its invoice (transaction)
SELECT appointment_id, status FROM appointments WHERE appointment_id = 49;
SELECT * FROM invoices WHERE appointment_id = 49;
CALL sp_complete_appointment(49);
SELECT appointment_id, status FROM appointments WHERE appointment_id = 49;
SELECT * FROM invoices WHERE appointment_id = 49;

-- Op 3: Pay part of that invoice (status changes automatically)
SET @inv = (SELECT invoice_id FROM invoices WHERE appointment_id = 49);
SELECT * FROM invoices WHERE invoice_id = @inv;
INSERT INTO payments (invoice_id, payment_date, amount, payment_method)
VALUES (@inv, CURDATE(), 100, 'Card');
SELECT * FROM invoices WHERE invoice_id = @inv;

-- Op 4: Cancel an appointment
SELECT appointment_id, status FROM appointments WHERE appointment_id = 50;
CALL sp_cancel_appointment(50);
SELECT appointment_id, status FROM appointments WHERE appointment_id = 50;

-- Op 5: Admit a patient
SELECT * FROM admissions WHERE patient_id = 13;
CALL sp_admit_patient(13, 2, 5, 'Dehydration');
SELECT * FROM admissions WHERE patient_id = 13;

-- Op 6: Discharge patient (admission 11) and bill the stay
SELECT * FROM admissions WHERE admission_id = 11;
CALL sp_discharge_patient(11);
SELECT * FROM admissions WHERE admission_id = 11;
SELECT * FROM invoices WHERE admission_id = 11;

-- Op 7: Problem midway (Morphine has no stock) -> whole transaction undone
SELECT COUNT(*) AS prescriptions_before FROM prescriptions;
SELECT medication_id, stock_qty FROM medications WHERE medication_id IN (1, 11);
CALL sp_prescribe(3, 1, 1, 10, 11, 50);          -- error expected
SELECT COUNT(*) AS prescriptions_after FROM prescriptions;
SELECT medication_id, stock_qty FROM medications WHERE medication_id IN (1, 11);

-- Op 8: Undo only part of the work (SAVEPOINT)
SELECT medication_id, stock_qty FROM medications WHERE medication_id IN (1, 11);
CALL sp_prescribe_partial(3, 1, 1, 10, 11, 50);
SELECT medication_id, stock_qty FROM medications WHERE medication_id IN (1, 11);
SELECT * FROM prescription_items
WHERE prescription_id = (SELECT MAX(prescription_id) FROM prescriptions);

-- Op 9: Raise by 10% the price of medications dispensed more than 100 units
SELECT medication_id, med_name, unit_price FROM medications;
UPDATE medications SET unit_price = ROUND(unit_price * 1.10, 2)
WHERE medication_id IN (SELECT medication_id FROM prescription_items
                        GROUP BY medication_id HAVING SUM(quantity) > 100);
SELECT medication_id, med_name, unit_price FROM medications;

-- ============ Delete / update effects on child rows ============
-- A) ON UPDATE CASCADE: department id change reaches doctors
SELECT doctor_id, department_id FROM doctors WHERE department_id IN (9, 90);
UPDATE departments SET department_id = 90 WHERE department_id = 9;
SELECT doctor_id, department_id FROM doctors WHERE department_id IN (9, 90);

-- B) ON DELETE CASCADE: deleting a patient removes the medical profile
INSERT INTO patients (national_id, full_name, date_of_birth, gender, phone)
VALUES ('30000000000001', 'Test Patient', '2000-01-01', 'Male', '01000000000');
SET @p = LAST_INSERT_ID();
INSERT INTO patient_medical_profiles (patient_id, blood_type) VALUES (@p, 'O+');
SELECT * FROM patient_medical_profiles WHERE patient_id = @p;
DELETE FROM patients WHERE patient_id = @p;
SELECT * FROM patient_medical_profiles WHERE patient_id = @p;

-- C) ON DELETE SET NULL: deleting a supervisor keeps the supervised doctors
SELECT doctor_id, full_name, supervisor_id FROM doctors WHERE doctor_id = 12;
INSERT INTO doctors (department_id, full_name, license_number, specialty, consultation_fee, hire_date)
VALUES (3, 'Dr. Temp', 'LIC-TEMP', 'Orthopedics', 100, '2020-01-01');
SET @s = LAST_INSERT_ID();
UPDATE doctors SET supervisor_id = @s WHERE doctor_id = 12;
DELETE FROM doctors WHERE doctor_id = @s;
SELECT doctor_id, full_name, supervisor_id FROM doctors WHERE doctor_id = 12;

-- D) ON DELETE CASCADE: deleting a prescription removes its items
SELECT * FROM prescription_items WHERE prescription_id = 2;
DELETE FROM prescriptions WHERE prescription_id = 2;
SELECT * FROM prescription_items WHERE prescription_id = 2;

-- E) ON DELETE SET NULL: deleting an appointment keeps its prescription
INSERT INTO appointments (patient_id, doctor_id, appointment_date, appointment_time)
VALUES (3, 1, '2026-12-30', '09:00:00');
SET @a = LAST_INSERT_ID();
INSERT INTO prescriptions (patient_id, doctor_id, appointment_id, prescription_date)
VALUES (3, 1, @a, CURDATE());
SET @r = LAST_INSERT_ID();
SELECT prescription_id, appointment_id FROM prescriptions WHERE prescription_id = @r;
DELETE FROM appointments WHERE appointment_id = @a;
SELECT prescription_id, appointment_id FROM prescriptions WHERE prescription_id = @r;
-- ON DELETE RESTRICT: try separately ->  DELETE FROM departments WHERE department_id = 1;
