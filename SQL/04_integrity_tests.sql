-- 04: Every statement here MUST FAIL.
-- Run one by one (Ctrl+Enter in Workbench) and screenshot each error,
-- or: mysql --force < 04_integrity_tests.sql
USE hospital_management_db;

-- 1. Room 401 (ICU, capacity 1) is already occupied
INSERT INTO admissions (patient_id, room_id, admitting_doctor_id, admission_date)
VALUES (14, 8, 1, CURDATE());

-- 2. Patient 10 is already admitted
INSERT INTO admissions (patient_id, room_id, admitting_doctor_id, admission_date)
VALUES (10, 2, 1, CURDATE());

-- 3. Payment larger than what is left on the invoice (payments + invoices)
INSERT INTO payments (invoice_id, payment_date, amount, payment_method)
VALUES (3, CURDATE(), 999999, 'Cash');

-- 4. Invoice for a patient who is not the appointment's patient
INSERT INTO invoices (patient_id, appointment_id, invoice_date, total_amount)
VALUES (15, 49, CURDATE(), 500);

-- 5. More medication than in stock (Morphine)
INSERT INTO prescription_items VALUES (1, 11, 1000, 'x');

-- 6. Doctor supervising himself
UPDATE doctors SET supervisor_id = 1 WHERE doctor_id = 1;

-- 7. Double booking the same doctor and time
INSERT INTO appointments (patient_id, doctor_id, appointment_date, appointment_time)
VALUES (7, 1, '2026-12-20', '10:00:00');

-- 8. Invoice with neither appointment nor admission
INSERT INTO invoices (patient_id, invoice_date, total_amount) VALUES (1, CURDATE(), 100);
