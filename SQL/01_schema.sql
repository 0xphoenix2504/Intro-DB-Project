-- 01: Schema (Requirement 1 + rules R1-R8). Runs from scratch on MySQL 8.0.16+
DROP DATABASE IF EXISTS hospital_db;
CREATE DATABASE hospital_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE hospital_db;

CREATE TABLE departments (
  department_id   INT AUTO_INCREMENT PRIMARY KEY,
  department_name VARCHAR(100) NOT NULL UNIQUE,
  location_floor  INT NOT NULL,
  head_doctor_id  INT NULL
) ENGINE=InnoDB;

-- R8 (RESTRICT) + self-reference (manager_id)
CREATE TABLE employees (
  employee_id   INT AUTO_INCREMENT PRIMARY KEY,
  full_name     VARCHAR(100) NOT NULL,
  role          ENUM('Doctor','Nurse','Admin','Technician') NOT NULL,
  department_id INT NOT NULL,
  manager_id    INT NULL,
  hire_date     DATE NOT NULL,
  salary        DECIMAL(10,2) NOT NULL,
  CONSTRAINT chk_salary CHECK (salary > 0),
  CONSTRAINT fk_emp_dept FOREIGN KEY (department_id) REFERENCES departments(department_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_emp_manager FOREIGN KEY (manager_id) REFERENCES employees(employee_id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- R7: 1:1 with employees (shared primary key)
CREATE TABLE doctors (
  employee_id INT PRIMARY KEY,
  specialty   VARCHAR(80) NOT NULL,
  license_no  VARCHAR(30) NOT NULL UNIQUE,
  CONSTRAINT fk_doctor_emp FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Circular reference added after both tables exist
ALTER TABLE departments ADD CONSTRAINT fk_dept_head FOREIGN KEY (head_doctor_id)
  REFERENCES doctors(employee_id) ON DELETE SET NULL ON UPDATE CASCADE;

-- R1
CREATE TABLE patients (
  patient_id  INT AUTO_INCREMENT PRIMARY KEY,
  national_id CHAR(14) NOT NULL UNIQUE,
  full_name   VARCHAR(100) NOT NULL,
  birth_date  DATE NOT NULL,
  phone       VARCHAR(20) NULL
) ENGINE=InnoDB;

CREATE TABLE rooms (
  room_id     INT AUTO_INCREMENT PRIMARY KEY,
  room_number VARCHAR(10) NOT NULL UNIQUE,
  room_type   ENUM('General','Private','ICU') NOT NULL,
  capacity    INT NOT NULL,
  daily_rate  DECIMAL(8,2) NOT NULL,
  CONSTRAINT chk_capacity CHECK (capacity > 0)
) ENGINE=InnoDB;

-- R4
CREATE TABLE medications (
  medication_id INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(100) NOT NULL UNIQUE,
  category      VARCHAR(50) NOT NULL,
  unit_price    DECIMAL(8,2) NOT NULL,
  stock_qty     INT NOT NULL DEFAULT 0,
  expiry_date   DATE NULL,
  CONSTRAINT chk_med_price CHECK (unit_price >= 0),
  CONSTRAINT chk_med_stock CHECK (stock_qty >= 0)
) ENGINE=InnoDB;

-- R2, R3
CREATE TABLE appointments (
  appointment_id       INT AUTO_INCREMENT PRIMARY KEY,
  patient_id           INT NOT NULL,
  doctor_id            INT NOT NULL,
  appointment_datetime DATETIME NOT NULL,
  status ENUM('Scheduled','Completed','Cancelled') NOT NULL DEFAULT 'Scheduled',
  notes  VARCHAR(255) NULL,
  CONSTRAINT uq_doctor_slot UNIQUE (doctor_id, appointment_datetime),
  CONSTRAINT fk_app_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_app_doctor FOREIGN KEY (doctor_id) REFERENCES doctors(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- R5
CREATE TABLE admissions (
  admission_id        INT AUTO_INCREMENT PRIMARY KEY,
  patient_id          INT NOT NULL,
  room_id             INT NOT NULL,
  attending_doctor_id INT NOT NULL,
  admission_date      DATETIME NOT NULL,
  discharge_date      DATETIME NULL,
  CONSTRAINT chk_discharge CHECK (discharge_date IS NULL OR discharge_date > admission_date),
  CONSTRAINT fk_adm_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_adm_room FOREIGN KEY (room_id) REFERENCES rooms(room_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_adm_doctor FOREIGN KEY (attending_doctor_id) REFERENCES doctors(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE prescriptions (
  prescription_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id      INT NOT NULL,
  doctor_id       INT NOT NULL,
  issued_at       DATETIME NOT NULL,
  notes           VARCHAR(255) NULL,
  CONSTRAINT fk_pr_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_pr_doctor FOREIGN KEY (doctor_id) REFERENCES doctors(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- R6: M:N bridge
CREATE TABLE prescription_items (
  prescription_id INT NOT NULL,
  medication_id   INT NOT NULL,
  quantity        INT NOT NULL,
  dosage          VARCHAR(100) NULL,
  PRIMARY KEY (prescription_id, medication_id),
  CONSTRAINT chk_item_qty CHECK (quantity > 0),
  CONSTRAINT fk_item_presc FOREIGN KEY (prescription_id) REFERENCES prescriptions(prescription_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_item_med FOREIGN KEY (medication_id) REFERENCES medications(medication_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE billing_invoices (
  invoice_id   INT AUTO_INCREMENT PRIMARY KEY,
  patient_id   INT NOT NULL,
  issue_date   DATE NOT NULL,
  total_amount DECIMAL(10,2) NOT NULL,
  CONSTRAINT chk_invoice_total CHECK (total_amount >= 0),
  CONSTRAINT fk_inv_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  invoice_id INT NOT NULL,
  amount     DECIMAL(10,2) NOT NULL,
  paid_at    DATETIME NOT NULL,
  method     ENUM('Cash','Card','Insurance') NOT NULL,
  CONSTRAINT chk_pay_amount CHECK (amount > 0),
  CONSTRAINT fk_pay_invoice FOREIGN KEY (invoice_id) REFERENCES billing_invoices(invoice_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;
