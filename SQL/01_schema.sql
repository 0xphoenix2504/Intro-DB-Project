-- ==========================================================
-- Hospital Management System - Database Schema
-- File: 01_schema.sql
-- Creates the whole database from scratch (12 tables, InnoDB).
-- Complex rules (self-supervision, hire_date not in future,
-- room capacity, payment totals, ...) go in 02_triggers_procedures.sql
-- ==========================================================

CREATE DATABASE hospital_management_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE hospital_management_db;

-- ----------------------------------------------------------
-- 1. departments
-- ----------------------------------------------------------

CREATE TABLE departments
 (
    department_id    INT          NOT NULL AUTO_INCREMENT,
    department_name  VARCHAR(100) NOT NULL,
    location_floor   INT          NOT NULL,
    phone_ext        VARCHAR(10)  NULL,
    CONSTRAINT pk_departments PRIMARY KEY (department_id),
    CONSTRAINT uq_departments_name UNIQUE (department_name),
    CONSTRAINT chk_departments_floor CHECK (location_floor >= 0)
) ENGINE=InnoDB;


-- ----------------------------------------------------------
-- 2. doctors (self-reference: supervisor_id -> doctor_id)
-- ----------------------------------------------------------
CREATE TABLE doctors (
    doctor_id         INT           NOT NULL AUTO_INCREMENT,
    department_id     INT           NOT NULL,
    supervisor_id     INT           NULL,
    full_name         VARCHAR(100)  NOT NULL,
    license_number    VARCHAR(30)   NOT NULL,
    specialty         VARCHAR(80)   NOT NULL,
    consultation_fee  DECIMAL(10,2) NOT NULL,
    hire_date         DATE          NOT NULL,
    CONSTRAINT pk_doctors PRIMARY KEY (doctor_id),
    CONSTRAINT uq_doctors_license UNIQUE (license_number),
    CONSTRAINT chk_doctors_fee CHECK (consultation_fee > 0),
    CONSTRAINT fk_doctors_department FOREIGN KEY (department_id)
        REFERENCES departments (department_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_doctors_supervisor FOREIGN KEY (supervisor_id)
        REFERENCES doctors (doctor_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------
-- 3. patients
-- ----------------------------------------------------------


CREATE TABLE patients (
    patient_id         INT          NOT NULL AUTO_INCREMENT,
    national_id        VARCHAR(20)  NOT NULL,
    full_name          VARCHAR(100) NOT NULL,
    date_of_birth      DATE         NOT NULL,
    gender             VARCHAR(10)  NOT NULL,
    phone              VARCHAR(20)  NOT NULL,
    emergency_contact  VARCHAR(20)  NULL,
    address            VARCHAR(200) NULL,
    CONSTRAINT pk_patients PRIMARY KEY (patient_id),
    CONSTRAINT uq_patients_national_id UNIQUE (national_id),
    CONSTRAINT chk_patients_gender CHECK (gender IN ('Male', 'Female'))
) ENGINE=InnoDB;



-- ----------------------------------------------------------
-- 4. patient_medical_profiles (1:1 with patients)
-- ----------------------------------------------------------

CREATE TABLE patient_medical_profiles (
    profile_id          INT         NOT NULL AUTO_INCREMENT,
    patient_id          INT         NOT NULL,
    blood_type          VARCHAR(5)  NOT NULL,
    allergies           TEXT        NULL,
    chronic_conditions  TEXT        NULL,
    last_updated        DATE        NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_patient_medical_profiles PRIMARY KEY (profile_id),
    CONSTRAINT uq_profiles_patient UNIQUE (patient_id),
    CONSTRAINT chk_profiles_blood_type CHECK
        (blood_type IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),
    CONSTRAINT fk_profiles_patient FOREIGN KEY (patient_id)
        REFERENCES patients (patient_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------
-- 5. rooms
-- ----------------------------------------------------------

CREATE TABLE rooms (
    room_id      INT           NOT NULL AUTO_INCREMENT,
    room_number  VARCHAR(10)   NOT NULL,
    room_type    VARCHAR(20)   NOT NULL,
    capacity     INT           NOT NULL,
    daily_rate   DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_rooms PRIMARY KEY (room_id),
    CONSTRAINT uq_rooms_number UNIQUE (room_number),
    CONSTRAINT chk_rooms_type CHECK
        (room_type IN ('General', 'Semi-Private', 'Private', 'ICU')),
    CONSTRAINT chk_rooms_capacity CHECK (capacity > 0),
    CONSTRAINT chk_rooms_rate CHECK (daily_rate > 0)
) ENGINE=InnoDB;


-- ----------------------------------------------------------
-- 6. medications
-- ----------------------------------------------------------


CREATE TABLE medications (
    medication_id  INT           NOT NULL AUTO_INCREMENT,
    med_code       VARCHAR(20)   NOT NULL,
    med_name       VARCHAR(100)  NOT NULL,
    category       VARCHAR(50)   NOT NULL,
    unit_price     DECIMAL(10,2) NOT NULL,
    stock_qty      INT           NOT NULL DEFAULT 0,
    CONSTRAINT pk_medications PRIMARY KEY (medication_id),
    CONSTRAINT uq_medications_code UNIQUE (med_code),
    CONSTRAINT chk_medications_price CHECK (unit_price > 0),
    CONSTRAINT chk_medications_stock CHECK (stock_qty >= 0)
) ENGINE=InnoDB;

-- ----------------------------------------------------------
-- 7. appointments
-- ----------------------------------------------------------


CREATE TABLE appointments (
    appointment_id    INT         NOT NULL AUTO_INCREMENT,
    patient_id        INT         NOT NULL,
    doctor_id         INT         NOT NULL,
    appointment_date  DATE        NOT NULL,
    appointment_time  TIME        NOT NULL,
    status            VARCHAR(20) NOT NULL DEFAULT 'Scheduled',
    notes             TEXT        NULL,
    CONSTRAINT pk_appointments PRIMARY KEY (appointment_id),
    CONSTRAINT uq_appointments_doctor_slot
        UNIQUE (doctor_id, appointment_date, appointment_time),
    CONSTRAINT chk_appointments_status CHECK
        (status IN ('Scheduled', 'Completed', 'Cancelled', 'No-Show')),
    CONSTRAINT fk_appointments_patient FOREIGN KEY (patient_id)
        REFERENCES patients (patient_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_appointments_doctor FOREIGN KEY (doctor_id)
        REFERENCES doctors (doctor_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------
-- 8. admissions
-- ----------------------------------------------------------


CREATE TABLE admissions (
    admission_id         INT          NOT NULL AUTO_INCREMENT,
    patient_id           INT          NOT NULL,
    room_id              INT          NOT NULL,
    admitting_doctor_id  INT          NOT NULL,
    admission_date       DATE         NOT NULL,
    discharge_date       DATE         NULL,
    diagnosis            VARCHAR(255) NULL,
    CONSTRAINT pk_admissions PRIMARY KEY (admission_id),
    CONSTRAINT chk_admissions_dates CHECK
        (discharge_date IS NULL OR discharge_date >= admission_date),
    CONSTRAINT fk_admissions_patient FOREIGN KEY (patient_id)
        REFERENCES patients (patient_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_admissions_room FOREIGN KEY (room_id)
        REFERENCES rooms (room_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_admissions_doctor FOREIGN KEY (admitting_doctor_id)
        REFERENCES doctors (doctor_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------
-- 9. prescriptions
--    appointment_id is optional: a prescription may exist
--    without an appointment, and survives its deletion.
-- ----------------------------------------------------------
CREATE TABLE prescriptions (
    prescription_id    INT  NOT NULL AUTO_INCREMENT,
    patient_id         INT  NOT NULL,
    doctor_id          INT  NOT NULL,
    appointment_id     INT  NULL,
    prescription_date  DATE NOT NULL,
    instructions       TEXT NULL,
    CONSTRAINT pk_prescriptions PRIMARY KEY (prescription_id),
    CONSTRAINT fk_prescriptions_patient FOREIGN KEY (patient_id)
        REFERENCES patients (patient_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_prescriptions_doctor FOREIGN KEY (doctor_id)
        REFERENCES doctors (doctor_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_prescriptions_appointment FOREIGN KEY (appointment_id)
        REFERENCES appointments (appointment_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;


-- ----------------------------------------------------------
-- 10. prescription_items (junction table: prescriptions M:N medications)
-- ----------------------------------------------------------

CREATE TABLE prescription_items (
    prescription_id  INT          NOT NULL,
    medication_id    INT          NOT NULL,
    quantity         INT          NOT NULL,
    dosage           VARCHAR(100) NOT NULL,
    CONSTRAINT pk_prescription_items PRIMARY KEY (prescription_id, medication_id),
    CONSTRAINT chk_items_quantity CHECK (quantity > 0),
    CONSTRAINT fk_items_prescription FOREIGN KEY (prescription_id)
        REFERENCES prescriptions (prescription_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_items_medication FOREIGN KEY (medication_id)
        REFERENCES medications (medication_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;


-- ----------------------------------------------------------
-- 11. invoices
--     Rule: an invoice belongs to EXACTLY ONE of appointment / admission.
--     NOTE: MySQL forbids a CHECK on columns that have a CASCADE / SET NULL
--     foreign-key action, so appointment_id and admission_id use RESTRICT.
-- ----------------------------------------------------------

CREATE TABLE invoices (
    invoice_id      INT           NOT NULL AUTO_INCREMENT,
    patient_id      INT           NOT NULL,
    appointment_id  INT           NULL,
    admission_id    INT           NULL,
    invoice_date    DATE          NOT NULL,
    total_amount    DECIMAL(10,2) NOT NULL,
    status          VARCHAR(20)   NOT NULL DEFAULT 'Unpaid',
    CONSTRAINT pk_invoices PRIMARY KEY (invoice_id),
    CONSTRAINT chk_invoices_total CHECK (total_amount >= 0),
    CONSTRAINT chk_invoices_status CHECK
        (status IN ('Unpaid', 'Partially Paid', 'Paid', 'Cancelled')),
    CONSTRAINT chk_invoices_one_source CHECK
        ((appointment_id IS NULL) <> (admission_id IS NULL)),
    CONSTRAINT fk_invoices_patient FOREIGN KEY (patient_id)
        REFERENCES patients (patient_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_invoices_appointment FOREIGN KEY (appointment_id)
        REFERENCES appointments (appointment_id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_invoices_admission FOREIGN KEY (admission_id)
        REFERENCES admissions (admission_id)
        ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB;


-- ----------------------------------------------------------
-- 12. payments
-- ----------------------------------------------------------


CREATE TABLE payments (
    payment_id      INT           NOT NULL AUTO_INCREMENT,
    invoice_id      INT           NOT NULL,
    payment_date    DATE          NOT NULL,
    amount          DECIMAL(10,2) NOT NULL,
    payment_method  VARCHAR(20)   NOT NULL,
    CONSTRAINT pk_payments PRIMARY KEY (payment_id),
    CONSTRAINT chk_payments_amount CHECK (amount > 0),
    CONSTRAINT chk_payments_method CHECK
        (payment_method IN ('Cash', 'Card', 'Insurance', 'Bank Transfer')),
    CONSTRAINT fk_payments_invoice FOREIGN KEY (invoice_id)
        REFERENCES invoices (invoice_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;



-- Quick sanity check
SHOW TABLES;

