--											                    	Task 01
SELECT C.Code AS Code,
UPPER(C.Title) AS CourseName,
D.Name AS DepartmentName,
CONCAT(CAST(C.CreditHours AS int), ' credit hours')  AS CreditHours,
CONCAT(C.Price , ' ', 'EGP') AS CoursePrice
FROM academic.Courses AS C
INNER JOIN academic.Departments AS D
		ON C.DepartmentId = D.Id
		WHERE C.IsActive=1
	ORDER BY C.Price DESC , C.CODE
--																	Task 02
SELECT D.Code AS DeptCode,
D.Name AS Department,
C.Code AS CourseCode,
COALESCE(C.Title,'No Courses Available') AS Course
FROM academic.Departments AS D
LEFT JOIN academic.Courses AS C
ON C.DepartmentId = D.Id
ORDER BY Department ,Course
--																	Task 03
SELECT S.StudentNumber AS StudentNo
, CONCAT(U.FirstName , ' ' , U.LastName) AS FullName,
U.Email as Email ,
COALESCE(U.PhoneNumber, 'Not Provided') AS Phone,
S.AdmissionDate AS Admitted ,
DATEDIFF(DAY ,S.AdmissionDate , SYSUTCDATETIME()) AS DaysSinceAdmission,
S.CurrentGpa AS GPA
FROM [identity].StudentProfiles AS S
INNER JOIN [identity].Users AS U
		ON S.UserId =U.Id
		ORDER BY Admitted DESC,StudentNo
--																	Task 04
SELECT C.Code AS Code ,
C.Title AS Course ,
CAST(C.CreditHours AS INT) AS  CreditHours 
, C.Price AS Price
FROM academic.Courses AS C
LEFT JOIN content.CourseModules AS CM
ON C.Id =CM.CourseId
WHERE Cm.Id IS NULL AND C.IsActive=1
ORDER BY CreditHours DESC,Course
--																	Task 05
SELECT S.StudentNumber AS StudentNo,
I.InvoiceNumber AS Invoice ,
I.TotalAmount AS Total ,
I.PaidAmount as Paid  ,
I.TotalAmount - I.PaidAmount AS Remaining ,
i.DueAtUtc AS DueUTC ,
DATEDIFF(DAY , SYSUTCDATETIME() , I.DueAtUtc) AS DaysUntilDue
FROM [identity].StudentProfiles AS S
INNER JOIN finance.Invoices AS I
 ON I.StudentId = S.Id
 WHERE I.TotalAmount > I.PaidAmount  
 ORDER BY Remaining DESC ,Invoice
 --																	Task 06
 SELECT I.InvoiceNumber AS Invoice
 , I.TotalAmount  AS InvoiceTotal,
COALESCE(P.Amount, 0.00) AS Payment ,
 p.PaidAtUtc as PaidAtUTC ,
 CASE 
 WHEN P.Id IS NOT NULL THEN 'Payment Recorded'
        ELSE 'No Qualifying Payment'
 END AS Status
 FROM finance.Invoices AS  I
 LEFT JOIN finance.Payments AS P
 ON P.InvoiceId = I.Id AND P.Amount >=500
 ORDER BY Invoice ,PaidAtUTC DESC
 --																	Task 07
 SELECT C.Title AS  Course ,
 CONCAT(C.Code ,'-' ,S.SectionCode) AS Section,
	A.Name AS Term,
 S.Capacity AS Seats ,
 DATEDIFF (DAY , A.StartDate ,A.EndDate) AS TermLengthDays
 FROM delivery.Sections AS S
 INNER JOIN delivery.AcademicTerms AS A 
		ON S.TermId =A.Id 
INNER JOIN academic.Courses AS C
		ON C.ID =S.CourseId
		WHERE C.IsActive=1
		ORDER BY A.StartDate DESC ,Section
--																	Task 08
SELECT SP.StudentNumber AS StudentNo
, CONCAT_WS (' ',U.FirstName , U.LastName) AS FullName
, S.SectionCode AS Section ,
E.EnrolledAtUtc AS EnrolledAtUTC ,
E.FinalScore AS FinalScore,
COALESCE(E.FinalGrade, 'Pending')AS Grade
FROM delivery.Enrollments AS E 
INNER JOIN delivery.Sections AS S 
		ON S.Id = E.SectionId
INNER JOIN [identity].StudentProfiles AS SP
		ON E.StudentId = SP.Id
INNER JOIN [identity].Users AS U
ON SP.UserId = U.Id
ORDER BY FinalScore DESC ,StudentNo
--																	Task 09
SELECT C.Title AS Course ,
CM.Title AS Module,
L.Title AS Lesson ,
COALESCE(L.EstimatedMinutes, 0) AS Minutes,
CASE
        WHEN CM.Id IS NULL THEN 'Module Missing'
        WHEN L.Id IS NULL THEN 'Lesson Missing'
        WHEN L.IsPublished = 0 THEN 'Draft'
        ELSE 'Ready'
    END AS Status
FROM academic.Courses as C
LEFT JOIN content.CourseModules AS CM
		ON C.Id= CM.CourseId 
LEFT JOIN content.Lessons AS L
		ON CM.Id=L.ModuleId 
ORDER BY Course ,CM.SortOrder ,L.SortOrder
--																	Task 10
SELECT I.EmployeeNumber AS EmployeeNo,
CONCAT_WS(' ',U.FirstName,U.LastName ) AS Instructor,
I.AcademicTitle AS Title ,
C.Title as Course ,
S.SectionCode AS Section,
DATEDIFF (MONTH ,I.HireDate ,SYSUTCDATETIME())AS MonthsOfService,
CASE
WHEN SI.IsPrimary = 1 THEN 'Lead Instructor'
ELSE 'Supporting Instructor'
END AS Responsibility
FROM [identity].InstructorProfiles AS I
INNER JOIN [identity].Users AS U
		ON I.UserId=U.Id
INNER JOIN delivery.SectionInstructors AS SI
		ON SI.InstructorId=I.Id
INNER JOIN delivery.Sections AS S
		ON S.ID=SI.SectionId 
INNER JOIN academic.Courses AS C
		ON S.CourseId = C.Id
ORDER BY I.HireDate , Instructor
--																	Task 11
SELECT SP.StudentNumber AS StudentNo,
CONCAT_WS (' ' , U.FirstName ,U.LastName) AS Name,
C.Code AS Code ,
C.Title AS Course,
S.SectionCode AS Section,
C.PassingScore AS PassMark,
E.FinalScore AS Score,
E.FinalScore - C.PassingScore AS Difference ,
CASE
WHEN E.FinalScore IS NULL
THEN 'Pending'
WHEN E.FinalScore >= C.PassingScore 
THEN 'Passed'
ELSE 'Failed'
END AS Result
FROM [identity].StudentProfiles AS SP
INNER JOIN [identity].Users AS U
		ON SP.UserId =U.Id
INNER JOIN delivery.Enrollments AS E 
		ON E.StudentId =SP.Id
INNER JOIN delivery.Sections AS S
		ON S.Id = E.SectionId 
INNER JOIN academic.Courses AS C
		ON C.Id =S.CourseId 
ORDER BY Course ,Score DESC
--																	Task 12
SELECT
    C.Title AS Course,
    S.SectionCode AS Section,
    S.Capacity AS Capacity,
    E.SeatsTaken,
    S.Capacity - E.SeatsTaken AS SeatsLeft,
    CAST(E.SeatsTaken * 100.0 / NULLIF(S.Capacity, 0) AS DECIMAL(10, 2)) AS OccupancyPct
FROM (
    SELECT
        En.SectionId,
        COUNT(*) AS SeatsTaken
    FROM delivery.Enrollments AS En
    INNER JOIN ref.EnrollmentStatuses AS ES
        ON En.EnrollmentStatusId = ES.Id
    WHERE ES.CountsTowardCapacity = 1
    GROUP BY En.SectionId
    HAVING COUNT(*) >= 20
) AS E
INNER JOIN delivery.Sections AS S
    ON E.SectionId = S.Id
INNER JOIN academic.Courses AS C
    ON S.CourseId = C.Id
WHERE C.IsActive = 1
ORDER BY
    OccupancyPct DESC,
    Section ASC;
--                                                      Task 13
SELECT C.Code AS Code ,
       C.Title AS Course,
       COUNT (*) AS Graded,
       MAX(E.FinalScore) AS Highest,
       MIN(E.FinalScore) AS Lowest,
       CAST(AVG(E.FinalScore) AS DECIMAL(5, 2)) AS Average,
       SUM(CASE WHEN E.FinalScore >= C.PassingScore THEN 1 ELSE 0 END) AS Passed,
       SUM(CASE WHEN E.FinalScore < C.PassingScore THEN 1 ELSE 0 END) AS Failed
FROM delivery.Enrollments AS E
INNER JOIN delivery.Sections AS S
        ON E.SectionId =S.Id
INNER JOIN academic.Courses AS C
        ON S.CourseId=C.Id
        WHERE E.FinalScore IS NOT NULL AND C.IsActive=1
        GROUP BY C.CODE ,C.Title,C.Id,C.PassingScore
        HAVING AVG(E.FinalScore)>= 85.00 AND   COUNT (*)>=10 
        ORDER BY Average DESC ,Code 
--                                                   Task 14
SELECT YEAR(E.EnrolledAtUtc) AS Year,
MONTH(E.EnrolledAtUtc) AS MonthNo,
DATENAME(MONTH, E.EnrolledAtUtc)AS Month,
COUNT(E.Id) AS Enrollments ,
COUNT(DISTINCT E.StudentId) AS Students ,
COUNT(DISTINCT S.CourseId) AS Courses
FROM  delivery.Enrollments AS E 
INNER JOIN delivery.Sections AS S
        ON E.SectionId = S.Id
        WHERE E.EnrolledAtUtc >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1)
  AND E.EnrolledAtUtc <  DATEFROMPARTS(YEAR(SYSUTCDATETIME()) + 1, 1, 1)
        GROUP BY YEAR(E.EnrolledAtUtc),MONTH(E.EnrolledAtUtc),DATENAME(MONTH, E.EnrolledAtUtc)
        HAVING COUNT(E.Id) >= 20
        ORDER BY YEAR ,MonthNo
--                                                  Task 15
SELECT Code ,Title AS Course ,Price
FROM academic.Courses 
WHERE Price > (SELECT AVG(PRICE) 
FROM academic.Courses
WHERE IsActive=1
) AND IsActive=1
ORDER BY Price DESC ,CODE 
--                                                  Task 16
SELECT Code ,Title AS Course ,CreditHours ,Price 
FROM academic.Courses 
WHERE CreditHours IN (SELECT DISTINCT TOP(2)CreditHours
FROM academic.Courses
WHERE IsActive=1
ORDER BY CreditHours DESC) AND IsActive=1
ORDER BY CreditHours DESC ,Price DESC,Code 
--                                                  Task 17
SELECT Code ,Title AS Course, CreditHours,Price
FROM academic.Courses 
WHERE PRICE =(
SELECT MAX(PRICE)
FROM academic.Courses 
WHERE Price<
(SELECT MAX(Price)
FROM academic.Courses 
WHERE IsActive=1
)  AND IsActive=1
) AND IsActive=1
ORDER BY CreditHours DESC ,Course ,Code
--                                                  Task 18
SELECT
    D.Name AS Department,
    C.Code AS Code,
    C.Title AS Course,
    C.Price AS Price
FROM academic.Courses AS C
INNER JOIN academic.Departments AS D
    ON C.DepartmentId = D.Id
WHERE C.IsActive = 1
  AND C.Price = (
      SELECT MAX(C2.Price)
      FROM academic.Courses AS C2
      WHERE C2.DepartmentId = C.DepartmentId
        AND C2.IsActive = 1
  )
ORDER BY
    Department ,
    Course ,
    Code ;
--                                                          Task 19
SELECT
    D.Name AS Department,
    COUNT(*) AS GradedCourses,
    CAST(AVG(CA.CourseAvg) AS DECIMAL(5, 2)) AS DepartmentAverage
FROM (
    SELECT
        C.DepartmentId,
        AVG(E.FinalScore) AS CourseAvg
    FROM academic.Courses AS C
    INNER JOIN delivery.Sections AS S
        ON S.CourseId = C.Id
    INNER JOIN delivery.Enrollments AS E
        ON E.SectionId = S.Id
    WHERE E.FinalScore IS NOT NULL
    GROUP BY
        C.Id,
        C.DepartmentId
) AS CA
INNER JOIN academic.Departments AS D
    ON D.Id = CA.DepartmentId
GROUP BY
    D.Id,
    D.Name
ORDER BY
    DepartmentAverage DESC,
    Department ASC;
--                                                      Task 20
--                                                          A
SET STATISTICS IO ON
SET STATISTICS TIME ON
SELECT DISTINCT
 s.Id,
 s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;
SET STATISTICS IO OFF
SET STATISTICS TIME OFF
--                                                          B
SET STATISTICS IO ON
SET STATISTICS TIME ON
SELECT
 s.Id,
 s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS
(
SELECT 1
FROM delivery.Enrollments AS e
WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;
SET STATISTICS IO OFF
SET STATISTICS TIME OFF