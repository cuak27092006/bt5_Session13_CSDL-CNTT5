/*
PHẦN A — PHÂN TÍCH TRIGGER
1. Trigger sử dụng
Loại Trigger: BEFORE INSERT
Bảng áp dụng: Service_Usages
2. Lý do chọn BEFORE INSERT

Trigger cần:

Kiểm tra ví trước khi lưu dữ liệu
Chặn giao dịch nếu ví khóa hoặc không đủ tiền
Tự động lấy giá dịch vụ
Tự động trừ tiền ví

Nếu dùng AFTER INSERT thì dữ liệu đã lưu trước khi kiểm tra lỗi.
3. Luồng xử lý
Bước 1: Lấy price từ bảng Services bằng NEW.service_id.
Bước 2: Lấy balance và status từ bảng Wallets bằng NEW.patient_id.
Bước 3: Nếu status = 'Inactive' → báo lỗi "Thất bại: Ví trả trước đang bị khóa".
Bước 4: Nếu balance < price → báo lỗi "Thất bại: Số dư ví không đủ để thanh toán".
Bước 5: Gán NEW.actual_price = service_price.
Bước 6: Trừ tiền ví balance = balance - actual_price.
*/
-- PHẦN B
USE RikkeiClinicDB;

DROP TRIGGER IF EXISTS AutoDeductWallet;

DELIMITER //

CREATE TRIGGER AutoDeductWallet
BEFORE INSERT ON Service_Usages
FOR EACH ROW
BEGIN

    DECLARE v_service_price DECIMAL(18,2);
    DECLARE v_wallet_balance DECIMAL(18,2);
    DECLARE v_wallet_status VARCHAR(20);

    SELECT price
    INTO v_service_price
    FROM Services
    WHERE service_id = NEW.service_id;

    SELECT balance, status
    INTO v_wallet_balance, v_wallet_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;

    IF v_wallet_status = 'Inactive' THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Thất bại: Ví trả trước đang bị khóa';

    END IF;

    IF v_wallet_balance < v_service_price THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Thất bại: Số dư ví không đủ để thanh toán';

    END IF;

    SET NEW.actual_price = v_service_price;

    UPDATE Wallets
    SET balance = balance - v_service_price
    WHERE patient_id = NEW.patient_id;

END //

DELIMITER ;

INSERT INTO Service_Usages (patient_id,service_id)
VALUES (1,1);

SELECT * FROM Wallets
WHERE patient_id = 1;

INSERT INTO Service_Usages (patient_id,service_id)
VALUES (3,1);

INSERT INTO Service_Usages (patient_id,service_id)
VALUES (2,1);

SELECT * FROM Service_Usages;