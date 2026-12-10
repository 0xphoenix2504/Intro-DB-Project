-- 02: Triggers and procedures. Run after 01_schema.sql
USE hospital_management_db;
DELIMITER $$

-- Rule: hire date cannot be in the future
CREATE TRIGGER trg_doctor_bi BEFORE INSERT ON doctors FOR EACH ROW
BEGIN
  IF NEW.hire_date > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hire date cannot be in the future';
  END IF;
  IF NEW.supervisor_id = NEW.doctor_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A doctor cannot supervise himself';
  END IF;
END$$

CREATE TRIGGER trg_doctor_bu BEFORE UPDATE ON doctors FOR EACH ROW
BEGIN
  IF NEW.hire_date > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hire date cannot be in the future';
  END IF;
  IF NEW.supervisor_id = NEW.doctor_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A doctor cannot supervise himself';
  END IF;
END$$

-- Rules: room capacity, and one active admission per patient
CREATE TRIGGER trg_admission_bi BEFORE INSERT ON admissions FOR EACH ROW
BEGIN
  IF NEW.discharge_date IS NULL THEN
    IF EXISTS (SELECT 1 FROM admissions
               WHERE patient_id = NEW.patient_id AND discharge_date IS NULL) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient is already admitted';
    END IF;
    IF (SELECT COUNT(*) FROM admissions
        WHERE room_id = NEW.room_id AND discharge_date IS NULL)
       >= (SELECT capacity FROM rooms WHERE room_id = NEW.room_id) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Room is full';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_admission_bu BEFORE UPDATE ON admissions FOR EACH ROW
BEGIN
  IF NEW.discharge_date IS NULL THEN
    IF EXISTS (SELECT 1 FROM admissions WHERE patient_id = NEW.patient_id
               AND discharge_date IS NULL AND admission_id <> OLD.admission_id) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient is already admitted';
    END IF;
    IF (SELECT COUNT(*) FROM admissions WHERE room_id = NEW.room_id
        AND discharge_date IS NULL AND admission_id <> OLD.admission_id)
       >= (SELECT capacity FROM rooms WHERE room_id = NEW.room_id) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Room is full';
    END IF;
  END IF;
END$$

-- Rule: a prescription must match its appointment's patient and doctor
CREATE TRIGGER trg_prescription_bi BEFORE INSERT ON prescriptions FOR EACH ROW
BEGIN
  IF NEW.appointment_id IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM appointments WHERE appointment_id = NEW.appointment_id
       AND patient_id = NEW.patient_id AND doctor_id = NEW.doctor_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Prescription does not match the appointment';
  END IF;
END$$

-- Rule: cannot dispense more than stock; dispensing reduces stock
CREATE TRIGGER trg_item_bi BEFORE INSERT ON prescription_items FOR EACH ROW
BEGIN
  IF NEW.quantity > (SELECT stock_qty FROM medications
                     WHERE medication_id = NEW.medication_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough medication in stock';
  END IF;
END$$

CREATE TRIGGER trg_item_ai AFTER INSERT ON prescription_items FOR EACH ROW
BEGIN
  UPDATE medications SET stock_qty = stock_qty - NEW.quantity
  WHERE medication_id = NEW.medication_id;
END$$

-- Rules: invoice patient matches its source; one active invoice per source
CREATE TRIGGER trg_invoice_bi BEFORE INSERT ON invoices FOR EACH ROW
BEGIN
  IF NEW.appointment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM appointments
       WHERE appointment_id = NEW.appointment_id AND patient_id = NEW.patient_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoice patient does not match appointment';
  END IF;
  IF NEW.admission_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM admissions
       WHERE admission_id = NEW.admission_id AND patient_id = NEW.patient_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoice patient does not match admission';
  END IF;
  IF EXISTS (SELECT 1 FROM invoices WHERE status <> 'Cancelled'
       AND (appointment_id = NEW.appointment_id OR admission_id = NEW.admission_id)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This visit is already invoiced';
  END IF;
END$$

-- Rule: payments never exceed the invoice total
CREATE TRIGGER trg_payment_bi BEFORE INSERT ON payments FOR EACH ROW
BEGIN
  IF (SELECT status FROM invoices WHERE invoice_id = NEW.invoice_id) = 'Cancelled' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot pay a cancelled invoice';
  END IF;
  IF NEW.amount + (SELECT COALESCE(SUM(amount),0) FROM payments WHERE invoice_id = NEW.invoice_id)
     > (SELECT total_amount FROM invoices WHERE invoice_id = NEW.invoice_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payments exceed invoice total';
  END IF;
END$$

CREATE TRIGGER trg_payment_ai AFTER INSERT ON payments FOR EACH ROW
BEGIN
  UPDATE invoices SET status = IF(
     (SELECT SUM(amount) FROM payments WHERE invoice_id = NEW.invoice_id) >= total_amount,
     'Paid', 'Partially Paid')
  WHERE invoice_id = NEW.invoice_id;
END$$

-- Payments are a financial record: no editing or deleting
CREATE TRIGGER trg_payment_bu BEFORE UPDATE ON payments FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payments cannot be edited';
END$$
CREATE TRIGGER trg_payment_bd BEFORE DELETE ON payments FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payments cannot be deleted';
END$$

-- ===================== Operations =====================
CREATE PROCEDURE sp_book_appointment(IN p_patient INT, IN p_doctor INT, IN p_date DATE, IN p_time TIME)
BEGIN
  IF p_date < CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot book in the past';
  END IF;
  INSERT INTO appointments (patient_id, doctor_id, appointment_date, appointment_time)
  VALUES (p_patient, p_doctor, p_date, p_time);
END$$

CREATE PROCEDURE sp_complete_appointment(IN p_appt INT)
BEGIN
  DECLARE v_patient INT; DECLARE v_fee DECIMAL(10,2);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT a.patient_id, d.consultation_fee INTO v_patient, v_fee
  FROM appointments a JOIN doctors d ON d.doctor_id = a.doctor_id
  WHERE a.appointment_id = p_appt AND a.status = 'Scheduled' FOR UPDATE;
  IF v_patient IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No scheduled appointment with this id';
  END IF;
  UPDATE appointments SET status = 'Completed' WHERE appointment_id = p_appt;
  INSERT INTO invoices (patient_id, appointment_id, invoice_date, total_amount)
  VALUES (v_patient, p_appt, CURDATE(), v_fee);
  COMMIT;
END$$

CREATE PROCEDURE sp_cancel_appointment(IN p_appt INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  UPDATE appointments SET status = 'Cancelled'
  WHERE appointment_id = p_appt AND status = 'Scheduled';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only scheduled appointments can be cancelled';
  END IF;
  UPDATE invoices SET status = 'Cancelled' WHERE appointment_id = p_appt AND status = 'Unpaid';
  COMMIT;
END$$

CREATE PROCEDURE sp_admit_patient(IN p_patient INT, IN p_room INT, IN p_doctor INT, IN p_diag VARCHAR(255))
BEGIN
  DECLARE v_capacity INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  -- lock the room so two users cannot take the last bed together
  SELECT capacity INTO v_capacity FROM rooms WHERE room_id = p_room FOR UPDATE;
  INSERT INTO admissions (patient_id, room_id, admitting_doctor_id, admission_date, diagnosis)
  VALUES (p_patient, p_room, p_doctor, CURDATE(), p_diag);
  COMMIT;
END$$

CREATE PROCEDURE sp_discharge_patient(IN p_adm INT)
BEGIN
  DECLARE v_patient INT; DECLARE v_total DECIMAL(10,2);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT a.patient_id, GREATEST(DATEDIFF(CURDATE(), a.admission_date),1) * r.daily_rate
    INTO v_patient, v_total
  FROM admissions a JOIN rooms r ON r.room_id = a.room_id
  WHERE a.admission_id = p_adm AND a.discharge_date IS NULL FOR UPDATE;
  IF v_patient IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No active admission with this id';
  END IF;
  UPDATE admissions SET discharge_date = CURDATE() WHERE admission_id = p_adm;
  INSERT INTO invoices (patient_id, admission_id, invoice_date, total_amount)
  VALUES (v_patient, p_adm, CURDATE(), v_total);
  COMMIT;
END$$

-- All or nothing: if any medication is out of stock, the whole prescription is undone
CREATE PROCEDURE sp_prescribe(IN p_patient INT, IN p_doctor INT,
    IN p_med1 INT, IN p_qty1 INT, IN p_med2 INT, IN p_qty2 INT)
BEGIN
  DECLARE v_id INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO prescriptions (patient_id, doctor_id, prescription_date)
  VALUES (p_patient, p_doctor, CURDATE());
  SET v_id = LAST_INSERT_ID();
  INSERT INTO prescription_items VALUES (v_id, p_med1, p_qty1, 'As directed');
  INSERT INTO prescription_items VALUES (v_id, p_med2, p_qty2, 'As directed');
  COMMIT;
END$$

-- Partial undo: if only the second medication fails, keep the first (SAVEPOINT)
CREATE PROCEDURE sp_prescribe_partial(IN p_patient INT, IN p_doctor INT,
    IN p_med1 INT, IN p_qty1 INT, IN p_med2 INT, IN p_qty2 INT)
BEGIN
  DECLARE v_id INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO prescriptions (patient_id, doctor_id, prescription_date)
  VALUES (p_patient, p_doctor, CURDATE());
  SET v_id = LAST_INSERT_ID();
  INSERT INTO prescription_items VALUES (v_id, p_med1, p_qty1, 'As directed');
  SAVEPOINT after_first;
  BEGIN
    DECLARE EXIT HANDLER FOR SQLSTATE '45000'
    BEGIN
      ROLLBACK TO SAVEPOINT after_first;
      SELECT 'Second medication skipped: not enough stock' AS warning;
    END;
    INSERT INTO prescription_items VALUES (v_id, p_med2, p_qty2, 'As directed');
  END;
  COMMIT;
END$$
DELIMITER ;
