DELIMITER //
CREATE PROCEDURE usp_FindAvailableBed(
    IN p_DeptID VARCHAR(10),
    OUT p_AvailableBedID INT
)
BEGIN
    SELECT BedID INTO p_AvailableBedID
    FROM Beds
    WHERE DeptID = p_DeptID AND Status = 'Available'
    LIMIT 1;
END //

CREATE PROCEDURE usp_TransferPatient(
    IN p_PatientID INT,
    IN p_TargetDeptID VARCHAR(10),
    OUT p_NewBedID INT,
    OUT p_StatusMessage VARCHAR(255)
)
BEGIN
    DECLARE v_CurrentStatus VARCHAR(20);
    DECLARE v_DeptName VARCHAR(100);
    DECLARE v_OldBedID INT;
    DECLARE v_FoundBedID INT;

    SET p_NewBedID = NULL;

    SELECT DeptName INTO v_DeptName FROM Departments WHERE DeptID = p_TargetDeptID;
    
    IF v_DeptName IS NULL THEN
        SET p_StatusMessage = 'Error: Target department ID does not exist.';
    ELSE
        SELECT Status, CurrentBedID INTO v_CurrentStatus, v_OldBedID 
        FROM PatientRecords 
        WHERE PatientID = p_PatientID;

        IF v_CurrentStatus = 'Completed' THEN
            SET p_StatusMessage = 'Error: Patient has already been discharged.';
        
        ELSE
            CALL usp_FindAvailableBed(p_TargetDeptID, v_FoundBedID);

            IF v_FoundBedID IS NULL THEN
                SET p_StatusMessage = CONCAT('Refused: Department [', v_DeptName, '] is out of beds.');
            
            ELSE
                START TRANSACTION;
                
                IF v_OldBedID IS NOT NULL THEN
                    UPDATE Beds SET Status = 'Available' WHERE BedID = v_OldBedID;
                END IF;

                UPDATE Beds SET Status = 'Occupied' WHERE BedID = v_FoundBedID;
                UPDATE PatientRecords 
                SET CurrentBedID = v_FoundBedID, 
                    DeptID = p_TargetDeptID 
                WHERE PatientID = p_PatientID;

                COMMIT;

                SET p_NewBedID = v_FoundBedID;
                SET p_StatusMessage = 'Success: Patient transferred successfully.';
            END IF;
        END IF;
    END IF;
END //
DELIMITER ;

SET @out_Bed = 0;
SET @out_Msg = '';

CALL usp_TransferPatient(101, 'ICU', @out_Bed, @out_Msg);
SELECT @out_Bed AS NewBed, @out_Msg AS Status;

CALL usp_TransferPatient(102, 'FULL_DEPT', @out_Bed, @out_Msg);
SELECT @out_Bed AS NewBed, @out_Msg AS Status;

CALL usp_TransferPatient(103, 'ICU', @out_Bed, @out_Msg);
SELECT @out_Bed AS NewBed, @out_Msg AS Status;

CALL usp_TransferPatient(101, 'INVALID', @out_Bed, @out_Msg);
SELECT @out_Bed AS NewBed, @out_Msg AS Status;