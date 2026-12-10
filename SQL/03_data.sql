-- 03: Sample data. Run after 02_triggers_procedures.sql
USE hospital_management_db;

INSERT INTO departments (department_name, location_floor, phone_ext) VALUES
('Cardiology', 0, '101'),
('Neurology', 1, '102'),
('Orthopedics', 2, '103'),
('Pediatrics', 3, '104'),
('Internal Medicine', 4, '105'),
('Dermatology', 0, NULL),
('Emergency', 1, '107'),
('Oncology', 2, '108'),
('ENT', 3, '109'),
('Radiology', 4, NULL);

INSERT INTO doctors (department_id, supervisor_id, full_name, license_number, specialty, consultation_fee, hire_date) VALUES
(1, NULL, 'Dr. Ahmed Hassan', 'LIC-1001', 'Cardiology', 600, '2013-02-15'),
(2, NULL, 'Dr. Mona Adel', 'LIC-1002', 'Neurology', 550, '2014-03-15'),
(3, NULL, 'Dr. Karim Fathy', 'LIC-1003', 'Orthopedics', 500, '2015-04-15'),
(4, NULL, 'Dr. Sara Mahmoud', 'LIC-1004', 'Pediatrics', 400, '2016-05-15'),
(5, NULL, 'Dr. Omar Nabil', 'LIC-1005', 'Internal Medicine', 450, '2017-06-15'),
(1, 1, 'Dr. Nour Samir', 'LIC-1006', 'Cardiology', 400, '2018-07-15'),
(2, 2, 'Dr. Youssef Tarek', 'LIC-1007', 'Neurology', 350, '2019-08-15'),
(6, 5, 'Dr. Dina Ashraf', 'LIC-1008', 'Dermatology', 300, '2020-09-15'),
(7, 5, 'Dr. Hany Gamal', 'LIC-1009', 'Emergency', 350, '2021-01-15'),
(8, 1, 'Dr. Rania Fouad', 'LIC-1010', 'Oncology', 700, '2022-02-15'),
(9, 3, 'Dr. Mahmoud Ali', 'LIC-1011', 'ENT', 300, '2023-03-15'),
(3, 3, 'Dr. Laila Sherif', 'LIC-1012', 'Orthopedics', 320, '2024-04-15');

INSERT INTO patients (national_id, full_name, date_of_birth, gender, phone, emergency_contact, address) VALUES
('29000000007919', 'Mohamed Salah', '1959-02-6', 'Male', '01001000311', '01112000097', 'Alexandria'),
('29000000015838', 'Fatma Ibrahim', '1963-03-7', 'Female', '01001000622', '01112000194', 'Alexandria'),
('29000000023757', 'Ali Mostafa', '1967-04-8', 'Male', '01001000933', '01112000291', 'Alexandria'),
('29000000031676', 'Heba Khaled', '1971-05-9', 'Female', '01001001244', NULL, 'Alexandria'),
('29000000039595', 'Tamer Said', '1975-06-10', 'Male', '01001001555', '01112000485', NULL),
('29000000047514', 'Aya Hesham', '1979-07-11', 'Female', '01001001866', '01112000582', 'Alexandria'),
('29000000055433', 'Mostafa Emad', '1983-08-12', 'Male', '01001002177', '01112000679', 'Alexandria'),
('29000000063352', 'Nada Wael', '1987-09-13', 'Female', '01001002488', NULL, 'Alexandria'),
('29000000071271', 'Ibrahim Sayed', '1991-10-14', 'Male', '01001002799', '01112000873', 'Alexandria'),
('29000000079190', 'Salma Magdy', '1995-11-15', 'Female', '01001003110', '01112000970', NULL),
('29000000087109', 'Khaled Ramy', '1999-12-16', 'Male', '01001003421', '01112001067', 'Alexandria'),
('29000000095028', 'Mariam Atef', '2003-01-17', 'Female', '01001003732', NULL, 'Alexandria'),
('29000000102947', 'Hossam Reda', '2007-02-18', 'Male', '01001004043', '01112001261', 'Alexandria'),
('29000000110866', 'Yara Sameh', '2011-03-19', 'Female', '01001004354', '01112001358', 'Alexandria'),
('29000000118785', 'Adel Farouk', '2015-04-20', 'Male', '01001004665', '01112001455', NULL);

INSERT INTO patient_medical_profiles (patient_id, blood_type, allergies, chronic_conditions) VALUES
(1, 'A+', 'Penicillin', NULL),
(2, 'O+', NULL, NULL),
(3, 'B+', NULL, 'Diabetes'),
(4, 'AB+', NULL, NULL),
(5, 'O-', 'Penicillin', 'Hypertension'),
(6, 'A-', NULL, 'Diabetes'),
(7, 'B-', NULL, NULL),
(8, 'AB-', NULL, NULL),
(9, 'O+', 'Penicillin', 'Diabetes'),
(10, 'A+', NULL, 'Hypertension'),
(11, 'O+', NULL, NULL),
(12, 'B+', NULL, 'Diabetes');

INSERT INTO rooms (room_number, room_type, capacity, daily_rate) VALUES
('101', 'General', 4, 300),
('102', 'General', 4, 300),
('103', 'General', 3, 320),
('201', 'Semi-Private', 2, 600),
('202', 'Semi-Private', 2, 600),
('301', 'Private', 1, 1200),
('302', 'Private', 1, 1200),
('401', 'ICU', 1, 3000),
('402', 'ICU', 2, 2800),
('501', 'Private', 1, 1500);

INSERT INTO medications (med_code, med_name, category, unit_price, stock_qty) VALUES
('MED01', 'Paracetamol', 'Analgesic', 15, 500),
('MED02', 'Ibuprofen', 'Analgesic', 25, 400),
('MED03', 'Amoxicillin', 'Antibiotic', 60, 300),
('MED04', 'Azithromycin', 'Antibiotic', 90, 200),
('MED05', 'Atorvastatin', 'Cardiac', 120, 250),
('MED06', 'Aspirin', 'Cardiac', 20, 600),
('MED07', 'Metformin', 'Diabetes', 45, 350),
('MED08', 'Insulin', 'Diabetes', 220, 40),
('MED09', 'Omeprazole', 'Gastric', 55, 300),
('MED10', 'Cetirizine', 'Antihistamine', 30, 200),
('MED11', 'Morphine', 'Analgesic', 150, 5),
('MED12', 'Warfarin', 'Cardiac', 80, 100);

INSERT INTO appointments (patient_id, doctor_id, appointment_date, appointment_time, status, notes) VALUES
(1, 1, '2026-06-01', '09:00:00', 'Completed', 'Follow-up'),
(2, 6, '2026-06-05', '10:00:00', 'Completed', NULL),
(3, 10, '2026-06-09', '11:00:00', 'Completed', NULL),
(4, 4, '2026-06-13', '12:00:00', 'Completed', NULL),
(5, 8, '2026-06-17', '13:00:00', 'Completed', NULL),
(6, 2, '2026-06-21', '14:00:00', 'Cancelled', NULL),
(1, 1, '2026-06-25', '15:00:00', 'Completed', NULL),
(8, 11, '2026-06-29', '09:00:00', 'Completed', 'Follow-up'),
(9, 5, '2026-07-02', '10:00:00', 'No-Show', NULL),
(10, 9, '2026-07-06', '11:00:00', 'Completed', NULL),
(11, 3, '2026-07-10', '12:00:00', 'Completed', NULL),
(12, 7, '2026-07-14', '13:00:00', 'Completed', NULL),
(1, 1, '2026-07-18', '14:00:00', 'Completed', NULL),
(1, 6, '2026-07-22', '15:00:00', 'Completed', NULL),
(2, 10, '2026-07-26', '09:00:00', 'Completed', 'Follow-up'),
(3, 4, '2026-07-29', '10:00:00', 'Completed', NULL),
(4, 8, '2026-08-02', '11:00:00', 'Cancelled', NULL),
(5, 2, '2026-08-06', '12:00:00', 'Completed', NULL),
(1, 1, '2026-08-10', '13:00:00', 'Completed', NULL),
(7, 11, '2026-08-14', '14:00:00', 'Completed', NULL),
(8, 5, '2026-08-18', '15:00:00', 'Completed', NULL),
(9, 9, '2026-08-22', '09:00:00', 'No-Show', 'Follow-up'),
(10, 3, '2026-08-26', '10:00:00', 'Completed', NULL),
(11, 7, '2026-08-29', '11:00:00', 'Completed', NULL),
(1, 1, '2026-09-02', '12:00:00', 'Completed', NULL),
(13, 6, '2026-09-06', '13:00:00', 'Completed', NULL),
(1, 10, '2026-09-10', '14:00:00', 'Completed', NULL),
(2, 4, '2026-09-14', '15:00:00', 'Cancelled', NULL),
(3, 8, '2026-09-18', '09:00:00', 'Completed', 'Follow-up'),
(4, 2, '2026-09-22', '10:00:00', 'Completed', NULL),
(1, 1, '2026-09-25', '11:00:00', 'Completed', NULL),
(6, 11, '2026-09-29', '12:00:00', 'Completed', NULL),
(7, 5, '2026-10-03', '13:00:00', 'Completed', NULL),
(8, 9, '2026-10-07', '14:00:00', 'Completed', NULL),
(9, 3, '2026-10-11', '15:00:00', 'No-Show', NULL),
(10, 7, '2026-10-15', '09:00:00', 'Completed', 'Follow-up'),
(1, 1, '2026-10-19', '10:00:00', 'Completed', NULL),
(12, 6, '2026-10-23', '11:00:00', 'Completed', NULL),
(13, 10, '2026-10-26', '12:00:00', 'Cancelled', NULL),
(1, 4, '2026-10-30', '13:00:00', 'Completed', NULL),
(2, 8, '2026-11-03', '14:00:00', 'Completed', NULL),
(3, 2, '2026-11-07', '15:00:00', 'Completed', NULL),
(1, 1, '2026-11-11', '09:00:00', 'Completed', 'Follow-up'),
(5, 11, '2026-11-15', '10:00:00', 'Completed', NULL),
(6, 5, '2026-11-19', '11:00:00', 'Completed', NULL),
(7, 9, '2026-11-22', '12:00:00', 'Completed', NULL),
(8, 3, '2026-11-26', '13:00:00', 'Completed', NULL),
(9, 7, '2026-11-30', '14:00:00', 'No-Show', NULL),
(2, 1, '2026-12-20', '10:00:00', 'Scheduled', NULL),
(3, 2, '2026-12-21', '10:00:00', 'Scheduled', NULL),
(4, 3, '2026-12-22', '10:00:00', 'Scheduled', NULL),
(5, 4, '2026-12-23', '10:00:00', 'Scheduled', NULL),
(6, 5, '2026-12-24', '10:00:00', 'Scheduled', NULL);

INSERT INTO admissions (patient_id, room_id, admitting_doctor_id, admission_date, discharge_date, diagnosis) VALUES
(1, 6, 1, '2026-06-05', '2026-06-09', 'Chest pain'),
(2, 1, 5, '2026-06-20', '2026-06-23', 'Fever'),
(3, 4, 3, '2026-07-02', '2026-07-08', 'Fracture'),
(4, 8, 2, '2026-07-15', '2026-07-18', 'Stroke'),
(5, 2, 5, '2026-08-01', '2026-08-04', 'Pneumonia'),
(6, 7, 10, '2026-08-19', '2026-08-30', 'Chemotherapy'),
(1, 9, 1, '2026-09-03', '2026-09-07', 'Arrhythmia'),
(7, 1, 9, '2026-09-25', '2026-09-26', 'Observation'),
(8, 5, 3, '2026-10-10', '2026-10-15', 'Knee surgery'),
(9, 3, 5, '2026-11-02', '2026-11-06', 'Infection'),
(10, 8, 1, '2026-12-05', NULL, 'Heart attack'),
(11, 4, 2, '2026-12-07', NULL, 'Migraine'),
(12, 1, 5, '2026-12-08', NULL, NULL);

INSERT INTO prescriptions (patient_id, doctor_id, appointment_id, prescription_date, instructions) VALUES
(1, 1, 1, '2026-06-01', NULL),
(3, 10, 3, '2026-06-09', 'After meals'),
(5, 8, 5, '2026-06-17', 'After meals'),
(8, 11, 8, '2026-06-29', NULL),
(11, 3, 11, '2026-07-10', 'After meals'),
(1, 1, 13, '2026-07-18', 'After meals'),
(2, 10, 15, '2026-07-26', NULL),
(5, 2, 18, '2026-08-06', 'After meals'),
(7, 11, 20, '2026-08-14', 'After meals'),
(10, 3, 23, '2026-08-26', NULL),
(1, 1, 25, '2026-09-02', 'After meals'),
(1, 10, 27, '2026-09-10', 'After meals'),
(4, 2, 30, '2026-09-22', NULL),
(6, 11, 32, '2026-09-29', 'After meals'),
(8, 9, 34, '2026-10-07', 'After meals'),
(1, 1, 37, '2026-10-19', NULL),
(1, 4, 40, '2026-10-30', 'After meals'),
(3, 2, 42, '2026-11-07', 'After meals'),
(5, 11, 44, '2026-11-15', NULL),
(7, 9, 46, '2026-11-22', 'After meals'),
(2, 5, NULL, '2026-11-20', 'Phone refill');

INSERT INTO prescription_items (prescription_id, medication_id, quantity, dosage) VALUES
(1, 7, 3, '1 daily'),
(2, 8, 1, '1 twice daily'),
(2, 2, 14, '1 twice daily'),
(3, 1, 21, '1 daily'),
(3, 10, 6, '1 daily'),
(4, 2, 1, '1 twice daily'),
(4, 5, 2, '1 twice daily'),
(5, 8, 2, '1 daily'),
(6, 1, 21, '1 twice daily'),
(6, 3, 9, '1 twice daily'),
(6, 5, 7, '1 twice daily'),
(7, 2, 14, '1 daily'),
(8, 3, 11, '1 twice daily'),
(8, 5, 11, '1 twice daily'),
(9, 1, 29, '1 daily'),
(9, 2, 10, '1 daily'),
(10, 8, 1, '1 twice daily'),
(10, 2, 1, '1 twice daily'),
(11, 10, 14, '1 daily'),
(12, 1, 26, '1 twice daily'),
(12, 4, 3, '1 twice daily'),
(12, 6, 9, '1 twice daily'),
(13, 3, 10, '1 daily'),
(14, 6, 2, '1 twice daily'),
(14, 4, 10, '1 twice daily'),
(15, 1, 25, '1 daily'),
(15, 5, 2, '1 daily'),
(16, 10, 10, '1 twice daily'),
(16, 3, 1, '1 twice daily'),
(17, 5, 8, '1 daily'),
(18, 1, 25, '1 twice daily'),
(18, 10, 8, '1 twice daily'),
(18, 8, 3, '1 twice daily'),
(19, 9, 6, '1 daily'),
(20, 6, 13, '1 twice daily'),
(20, 5, 3, '1 twice daily'),
(21, 1, 21, '1 daily'),
(21, 5, 10, '1 daily');

-- Invoices are calculated from real visits
INSERT INTO invoices (patient_id, appointment_id, invoice_date, total_amount)
SELECT a.patient_id, a.appointment_id, a.appointment_date, d.consultation_fee
FROM appointments a JOIN doctors d ON d.doctor_id = a.doctor_id
WHERE a.status = 'Completed' ORDER BY a.appointment_id;

INSERT INTO invoices (patient_id, admission_id, invoice_date, total_amount)
SELECT a.patient_id, a.admission_id, a.discharge_date,
       GREATEST(DATEDIFF(a.discharge_date, a.admission_date),1) * r.daily_rate
FROM admissions a JOIN rooms r ON r.room_id = a.room_id
WHERE a.discharge_date IS NOT NULL ORDER BY a.admission_id;

-- Full payments (most invoices), then partial payments; the rest stay unpaid
-- (a temporary copy is needed because the payment trigger updates invoices)
CREATE TEMPORARY TABLE tmp_inv AS SELECT invoice_id, invoice_date, total_amount FROM invoices;
INSERT INTO payments (invoice_id, payment_date, amount, payment_method)
SELECT invoice_id, invoice_date, total_amount,
       ELT(1 + invoice_id % 4, 'Cash', 'Card', 'Insurance', 'Bank Transfer')
FROM tmp_inv WHERE invoice_id % 5 NOT IN (0, 3);

INSERT INTO payments (invoice_id, payment_date, amount, payment_method)
SELECT invoice_id, invoice_date, ROUND(total_amount / 2, 2), 'Cash'
FROM tmp_inv WHERE invoice_id % 5 = 3;
DROP TEMPORARY TABLE tmp_inv;
