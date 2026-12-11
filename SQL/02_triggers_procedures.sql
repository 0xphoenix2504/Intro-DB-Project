-- 02: Rules R9-R15 (triggers + procedures). Run after 01
USE hospital_db;
DELIMITER //

-- R9
CREATE TRIGGER trg_emp_manager_bi BEFORE INSERT ON employees FOR EACH ROW
BEGIN
  IF NEW.manager_id = NEW.employee_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An employee cannot be their own manager';
  END IF;
END//

-- R9
CREATE TRIGGER trg_emp_no_self_manager BEFORE UPDATE ON employees FOR EACH ROW
BEGIN
  IF NEW.manager_id = NEW.employee_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An employee cannot be their own manager';
  END IF;
END//

-- R10 (safety net for direct INSERT / UPDATE)
CREATE TRIGGER trg_room_capacity_bi BEFORE INSERT ON admissions FOR EACH ROW
BEGIN
  IF NEW.discharge_date IS NULL AND
     (SELECT COUNT(*) FROM admissions WHERE room_id = NEW.room_id AND discharge_date IS NULL)
     >= (SELECT capacity FROM rooms WHERE room_id = NEW.room_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Room is full';
  END IF;
END//

-- R10 (safety net for direct INSERT / UPDATE)
CREATE TRIGGER trg_room_capacity_bu BEFORE UPDATE ON admissions FOR EACH ROW
BEGIN
  IF NEW.discharge_date IS NULL AND
     (SELECT COUNT(*) FROM admissions WHERE room_id = NEW.room_id AND discharge_date IS NULL AND admission_id <> OLD.admission_id)
     >= (SELECT capacity FROM rooms WHERE room_id = NEW.room_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Room is full';
  END IF;
END//

-- R12
CREATE TRIGGER trg_payments_bi BEFORE INSERT ON payments FOR EACH ROW
BEGIN
  IF NEW.amount + (SELECT COALESCE(SUM(amount),0) FROM payments WHERE invoice_id = NEW.invoice_id)
     > (SELECT total_amount FROM billing_invoices WHERE invoice_id = NEW.invoice_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payments exceed invoice total';
  END IF;
END//

-- R12
CREATE TRIGGER trg_payments_bu BEFORE UPDATE ON payments FOR EACH ROW
BEGIN
  IF NEW.amount + (SELECT COALESCE(SUM(amount),0) FROM payments WHERE invoice_id = NEW.invoice_id AND payment_id <> OLD.payment_id)
     > (SELECT total_amount FROM billing_invoices WHERE invoice_id = NEW.invoice_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payments exceed invoice total';
  END IF;
END//

-- R13
CREATE TRIGGER trg_app_daily_limit BEFORE INSERT ON appointments FOR EACH ROW
BEGIN
  IF NEW.status <> 'Cancelled' AND (SELECT COUNT(*) FROM appointments
      WHERE doctor_id = NEW.doctor_id AND DATE(appointment_datetime) = DATE(NEW.appointment_datetime)
      AND status <> 'Cancelled') >= 20 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Doctor already has 20 appointments that day';
  END IF;
END//

-- R13
CREATE TRIGGER trg_app_daily_limit_bu BEFORE UPDATE ON appointments FOR EACH ROW
BEGIN
  IF NEW.status <> 'Cancelled' AND (SELECT COUNT(*) FROM appointments
      WHERE doctor_id = NEW.doctor_id AND DATE(appointment_datetime) = DATE(NEW.appointment_datetime)
      AND status <> 'Cancelled' AND appointment_id <> OLD.appointment_id) >= 20 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Doctor already has 20 appointments that day';
  END IF;
END//

-- R14
CREATE TRIGGER trg_app_not_admitted BEFORE INSERT ON appointments FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM admissions WHERE patient_id = NEW.patient_id AND discharge_date IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient is currently admitted';
  END IF;
END//

-- R15
CREATE TRIGGER trg_presc_authorized BEFORE INSERT ON prescriptions FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM appointments WHERE patient_id = NEW.patient_id
        AND doctor_id = NEW.doctor_id AND status <> 'Cancelled')
     AND NOT EXISTS (SELECT 1 FROM admissions WHERE patient_id = NEW.patient_id
        AND attending_doctor_id = NEW.doctor_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Doctor is not treating this patient';
  END IF;
END//

-- R10
CREATE PROCEDURE admit_patient(IN p_patient INT, IN p_room INT, IN p_doctor INT)
BEGIN
  DECLARE v_cap INT; DECLARE v_occupied INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT capacity INTO v_cap FROM rooms WHERE room_id = p_room FOR UPDATE;
  SELECT COUNT(*) INTO v_occupied FROM admissions WHERE room_id = p_room AND discharge_date IS NULL;
  IF v_occupied >= v_cap THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Room is full';
  END IF;
  IF EXISTS (SELECT 1 FROM admissions WHERE patient_id = p_patient AND discharge_date IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient is already admitted';
  END IF;
  INSERT INTO admissions (patient_id, room_id, attending_doctor_id, admission_date)
  VALUES (p_patient, p_room, p_doctor, NOW());
  COMMIT;
END//

-- R11
CREATE PROCEDURE dispense_medication(IN p_med INT, IN p_qty INT)
BEGIN
  DECLARE v_stock INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT stock_qty INTO v_stock FROM medications WHERE medication_id = p_med FOR UPDATE;
  IF v_stock < p_qty THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock';
  END IF;
  UPDATE medications SET stock_qty = stock_qty - p_qty WHERE medication_id = p_med;
  COMMIT;
END//

-- R11 helper: one prescription line (no COMMIT, the caller owns the transaction)
CREATE PROCEDURE add_prescription_line(IN p_presc INT, IN p_med INT, IN p_qty INT)
BEGIN
  DECLARE v_stock INT;
  SELECT stock_qty INTO v_stock FROM medications WHERE medication_id = p_med FOR UPDATE;
  IF v_stock < p_qty THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock';
  END IF;
  INSERT INTO prescription_items (prescription_id, medication_id, quantity) VALUES (p_presc, p_med, p_qty);
  UPDATE medications SET stock_qty = stock_qty - p_qty WHERE medication_id = p_med;
END//

-- Operation: all or nothing
CREATE PROCEDURE create_prescription(IN p_patient INT, IN p_doctor INT,
  IN p_med1 INT, IN p_qty1 INT, IN p_med2 INT, IN p_qty2 INT)
BEGIN
  DECLARE v_id INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO prescriptions (patient_id, doctor_id, issued_at) VALUES (p_patient, p_doctor, NOW());
  SET v_id = LAST_INSERT_ID();
  CALL add_prescription_line(v_id, p_med1, p_qty1);
  CALL add_prescription_line(v_id, p_med2, p_qty2);
  COMMIT;
END//

-- Operation: partial rollback with SAVEPOINT
CREATE PROCEDURE create_prescription_partial(IN p_patient INT, IN p_doctor INT,
  IN p_med1 INT, IN p_qty1 INT, IN p_med2 INT, IN p_qty2 INT)
BEGIN
  DECLARE v_id INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO prescriptions (patient_id, doctor_id, issued_at) VALUES (p_patient, p_doctor, NOW());
  SET v_id = LAST_INSERT_ID();
  CALL add_prescription_line(v_id, p_med1, p_qty1);
  SAVEPOINT after_first;
  BEGIN
    DECLARE EXIT HANDLER FOR SQLSTATE '45000'
    BEGIN
      ROLLBACK TO SAVEPOINT after_first;
      SELECT 'Second medication skipped: insufficient stock' AS warning;
    END;
    CALL add_prescription_line(v_id, p_med2, p_qty2);
  END;
  COMMIT;
END//

-- Operation: finish a visit and bill it (2 tables)
CREATE PROCEDURE complete_appointment(IN p_app INT, IN p_fee DECIMAL(10,2))
BEGIN
  DECLARE v_patient INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT patient_id INTO v_patient FROM appointments
  WHERE appointment_id = p_app AND status = 'Scheduled' FOR UPDATE;
  IF v_patient IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No scheduled appointment with this id';
  END IF;
  UPDATE appointments SET status = 'Completed' WHERE appointment_id = p_app;
  INSERT INTO billing_invoices (patient_id, issue_date, total_amount) VALUES (v_patient, CURDATE(), p_fee);
  COMMIT;
END//

-- Operation: discharge and bill the stay (2 tables)
CREATE PROCEDURE discharge_patient(IN p_adm INT)
BEGIN
  DECLARE v_patient INT; DECLARE v_total DECIMAL(10,2);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT a.patient_id, GREATEST(DATEDIFF(NOW(), a.admission_date),1) * r.daily_rate
    INTO v_patient, v_total
  FROM admissions a JOIN rooms r ON r.room_id = a.room_id
  WHERE a.admission_id = p_adm AND a.discharge_date IS NULL FOR UPDATE;
  IF v_patient IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No active admission with this id';
  END IF;
  UPDATE admissions SET discharge_date = NOW() WHERE admission_id = p_adm;
  INSERT INTO billing_invoices (patient_id, issue_date, total_amount) VALUES (v_patient, CURDATE(), v_total);
  COMMIT;
END//
DELIMITER ;
