USE RikkeiClinicDB;
/*
Thiết kế giao tiếp
Procedure Master: dùng tham số IN cho dữ liệu đầu vào, và OUT để nhận thông báo trạng thái.
Procedure phụ: dùng tham số IN: mã khoa và OUT: mã giường trống tìm được
*/
DELIMITER //

CREATE PROCEDURE FindEmptyBed
	(IN p_dept_id INT,
    OUT p_bed_id INT)
BEGIN
    SELECT bed_id INTO p_bed_id FROM Beds WHERE dept_id = p_dept_id AND patient_id IS NULL
    LIMIT 1;
END //

DELIMITER ;


DELIMITER //

CREATE PROCEDURE AdmitPatient
	(IN p_patient_id INT, 
	IN p_doctor_id INT, 
    IN p_date DATETIME, 
    IN p_dept_id INT,
    OUT p_message VARCHAR(100))
BEGIN
    DECLARE bed_id_check INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi: Hệ thống gặp sự cố!';
    END;

    START TRANSACTION;
    IF EXISTS (SELECT 1 FROM Beds WHERE patient_id = p_patient_id) THEN
        ROLLBACK;
        SET p_message = 'Từ chối: Bệnh nhân đang lưu trú';
    ELSE
        CALL FindEmptyBed(p_dept_id,  bed_id_check);

        IF  bed_id_check IS NULL THEN
            ROLLBACK;
            SET p_message = 'Từ chối: Khoa hiện đã hết giường';
        ELSE
            INSERT INTO Appointments(patient_id, doctor_id, appointment_date, status)
            VALUES(p_patient_id, p_doctor_id, p_date, 'Pending');

            UPDATE Beds SET patient_id = p_patient_id WHERE bed_id =  bed_id_check;

            COMMIT;
            SET p_message = 'Nhập viện thành công';
        END IF;
    END IF;
END //

DELIMITER ;
CALL AdmitPatient(1, 101, '2026-05-12 09:00:00', 1, @msg);
SELECT @msg;

-- Hết gường trống 
UPDATE Beds SET patient_id = 3 WHERE bed_id = 201;
CALL AdmitPatient(3, 102, '2026-05-12 10:00:00', 2, @msg);
SELECT @msg;

-- Bệnh nhân đang nội trú 
CALL AdmitPatient(2, 101, '2026-05-12 11:00:00', 1, @msg);
SELECT @msg;

-- Không có khoa tồn tại 
CALL AdmitPatient(1, 101, '2026-05-12 12:00:00', 99, @msg);
SELECT @ms