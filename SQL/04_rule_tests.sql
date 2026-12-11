-- 04: One violation per rule. EVERY statement must FAIL.
-- Run one by one and screenshot, or: mysql --force < 04_rule_tests.sql
USE hospital_db;
-- R1: duplicate national ID
INSERT INTO patients (national_id, full_name, birth_date) VALUES ('29001010101010','Duplicate Patient','1990-01-01');
-- R2: doctor 3 is already booked at this time
INSERT INTO appointments (patient_id, doctor_id, appointment_datetime) VALUES (5, 3, '2026-10-12 10:00:00');
-- R3: invalid status
UPDATE appointments SET status = 'Postponed' WHERE appointment_id = 1;
-- R4: negative stock
UPDATE medications SET stock_qty = -5 WHERE medication_id = 1;
-- R5: discharge before admission
UPDATE admissions SET discharge_date = '2026-01-01' WHERE admission_id = 2;
-- R6: zero quantity
INSERT INTO prescription_items (prescription_id, medication_id, quantity) VALUES (1, 2, 0);
-- R7: doctor without employee
INSERT INTO doctors (employee_id, specialty, license_no) VALUES (9999, 'Cardiology', 'LIC-777');
-- R8: department has employees
DELETE FROM departments WHERE department_id = 1;
-- R9: own manager
UPDATE employees SET manager_id = 4 WHERE employee_id = 4;
-- R10: room 2 has capacity 1 and is occupied
CALL admit_patient(7, 2, 3);
-- R11: not enough stock
CALL dispense_medication(1, 100000);
-- R12: invoice 1 is 1000 and 800 is already paid
INSERT INTO payments (invoice_id, amount, paid_at, method) VALUES (1, 300, NOW(), 'Cash');
-- R13: 21st appointment on the same day
INSERT INTO appointments (patient_id, doctor_id, appointment_datetime) VALUES (8, 3, '2026-11-02 17:30:00');
-- R14: patient 7 is currently admitted
INSERT INTO appointments (patient_id, doctor_id, appointment_datetime) VALUES (7, 2, '2026-12-01 09:00:00');
-- R15: doctor 5 has no appointment or admission with patient 12
INSERT INTO prescriptions (patient_id, doctor_id, issued_at) VALUES (12, 5, NOW());
