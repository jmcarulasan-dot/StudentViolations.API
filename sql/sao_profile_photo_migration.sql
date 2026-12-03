USE [StudentViolations]
GO

IF COL_LENGTH('dbo.Users', 'ProfilePhoto') IS NULL
BEGIN
    ALTER TABLE dbo.Users ADD ProfilePhoto NVARCHAR(MAX) NULL;
END
GO

CREATE OR ALTER PROCEDURE dbo.SP_SAO
    @statementType VARCHAR(50),
    @StudentID INT = NULL,
    @FirstName VARCHAR(100) = NULL,
    @LastName VARCHAR(100) = NULL,
    @Email VARCHAR(100) = NULL,
    @ContactNumber VARCHAR(20) = NULL,
    @Gender VARCHAR(20) = NULL,
    @Address VARCHAR(255) = NULL,
    @StudentNo VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF (@statementType = 'GETALLUSERS')
        BEGIN
            SELECT u.StudentID, u.Username, u.FirstName, u.LastName, u.Email,
                   u.Role, u.Gender, u.Course, u.Year, u.Address, u.ContactNumber,
                   u.StudentNo, u.RegistrationDate,
                   COALESCE(NULLIF(s.ProfilePhoto, ''), NULLIF(u.ProfilePhoto, '')) AS ProfilePhoto
            FROM dbo.Users u
            LEFT JOIN dbo.Students s ON u.StudentNo = s.StudentNo
            ORDER BY u.Role, u.LastName;
        END
        ELSE IF (@statementType = 'GETUSERBYID')
        BEGIN
            SELECT * FROM dbo.Users WHERE StudentID = @StudentID;
        END
        ELSE IF (@statementType = 'UPDATEUSER')
        BEGIN
            UPDATE dbo.Users
            SET FirstName = @FirstName, LastName = @LastName, Email = @Email,
                ContactNumber = @ContactNumber, Gender = @Gender, Address = @Address
            WHERE StudentID = @StudentID;
        END
        ELSE IF (@statementType = 'GETPENDINGDISMISSAL')
        BEGIN
            SELECT u.StudentID, u.FirstName, u.LastName, u.StudentNo,
                   s.Course, s.Year, s.Status, s.ProfilePhoto
            FROM dbo.Users u
            INNER JOIN dbo.Students s ON u.StudentNo = s.StudentNo
            WHERE s.Status = 'PendingDismissal' AND u.Role = 'Student'
            ORDER BY u.LastName;
        END
        ELSE IF (@statementType = 'GETDISMISSED')
        BEGIN
            SELECT u.StudentID, u.FirstName, u.LastName, u.StudentNo,
                   s.Course, s.Year, s.Status, s.ProfilePhoto
            FROM dbo.Users u
            INNER JOIN dbo.Students s ON u.StudentNo = s.StudentNo
            WHERE s.Status = 'Dismissed' AND u.Role = 'Student'
            ORDER BY u.LastName;
        END
        ELSE IF (@statementType = 'DELETEUSER')
        BEGIN
            DELETE FROM dbo.Students
            WHERE StudentNo = (SELECT StudentNo FROM dbo.Users WHERE StudentID = @StudentID);
            DELETE FROM dbo.Users WHERE StudentID = @StudentID;
        END
        ELSE IF (@statementType = 'ARCHIVEVIOLATIONS')
        BEGIN
            UPDATE dbo.Violations SET IsArchived = 1 WHERE StudentId = @StudentID;
        END
        ELSE IF (@statementType = 'GETVIOLATIONLEVEL')
        BEGIN
            DECLARE @ActiveCount INT;
            SELECT @ActiveCount = COUNT(*)
            FROM dbo.Violations v
            INNER JOIN dbo.Students s ON v.StudentId = s.StudentID
            WHERE s.StudentNo = @StudentNo
              AND ISNULL(v.IsArchived, 0) = 0
              AND v.Status IN ('Pending', 'Approved');

            SELECT @StudentNo AS StudentNo, @ActiveCount AS ActiveViolations,
                CASE WHEN @ActiveCount = 0 THEN 'Green'
                     WHEN @ActiveCount = 1 THEN 'Yellow'
                     WHEN @ActiveCount = 2 THEN 'Orange' ELSE 'Red' END AS ViolationLevel,
                CASE WHEN @ActiveCount = 0 THEN 'No Action'
                     WHEN @ActiveCount = 1 THEN 'Warning'
                     WHEN @ActiveCount = 2 THEN 'Counseling'
                     ELSE 'Dismissal Recommendation' END AS RecommendedAction;
        END
    END TRY
    BEGIN CATCH
        SELECT ERROR_MESSAGE() AS ErrorMessage;
        RETURN;
    END CATCH
END
GO
