USE RikkeiClinicDB;
-- Luồng:
-- Đầu tiên khai báo biến lưu tạm v_balance để lấy balance từ bảng Wallets ra để so sánh
-- Đặt lệnh start transaction sau khi khai báo vì ko thể khai báo trong transaction
-- select...into lấy balance ra
-- if tiền thanh toán âm thì rollback và báo lỗi
-- tiếp tục if tiền thanh toán > số dư ví thì lại rollback và báo lỗi
-- còn ko dính 2 cái trên thì tiến hành update
-- đặt commit sau 2 lệnh update vì commit sẽ giúp xác nhận toàn bộ thành công và lưu dữ liệu vĩnh viễn
-- trường hợp bị ngắt thì commit sẽ chỉ lưu trạng thái ví bị trừ tiền tạm thời, sau khi kết nối lại sẽ tự rollback lại và thực hiện lệnh lại

-- code
delimiter //
create procedure one_touch_payment (in p_patient_id int, in p_total_price decimal(18, 2))
begin
	declare v_balance decimal(18, 2);
    
    start transaction;
    select balance into v_balance from Wallets
    where patient_id = p_patient_id;
    
	if p_total_price < 0 then
		rollback;
		signal sqlstate '45000'
        set message_text = 'Tiền thanh toán ko đc âm';
	end if;
    
    if v_balance < p_total_price then
		rollback;
		signal sqlstate '45000'
        set message_text = 'Số dư ví không đủ';
	end if; 
    
		update Wallets
        set balance = balance - p_total_price
        where patient_id = p_patient_id;
        
        update Patient_Invoices
        set total_due = total_due - p_total_price
        where patient_id = p_patient_id;
        
        commit;
        select 'Thanh toán thành công' as message;
end //
delimiter ;

-- test
call one_touch_payment(1, 360000);
call one_touch_payment(2, 630000);
call one_touch_payment(3, -4000);