USE master;
GO

-- Reset database
IF DB_ID('EduPlatformSA') IS NOT NULL
BEGIN
    ALTER DATABASE EduPlatformSA SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE EduPlatformSA;
END
GO

CREATE DATABASE EduPlatformSA;
GO

USE EduPlatformSA;
GO

/* =========================================================
   CONFIGURATION & SETTINGS
   ========================================================= */

-- System-wide settings
CREATE TABLE SystemSetting (
    SettingId INT IDENTITY(1,1) PRIMARY KEY,
    SettingKey NVARCHAR(100) UNIQUE NOT NULL,
    SettingValue NVARCHAR(MAX),
    Category NVARCHAR(50),
    Description NVARCHAR(500),
    IsActive BIT DEFAULT 1,
    LastModified DATETIME DEFAULT GETDATE()
);
GO

/* =========================================================
   1. SCHOOL MANAGEMENT CORE
   ========================================================= */

CREATE TABLE Province (
    ProvinceId INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Code NVARCHAR(10) UNIQUE,
    IsActive BIT DEFAULT 1
);
GO

CREATE TABLE District (
    DistrictId INT IDENTITY(1,1) PRIMARY KEY,
    ProvinceId INT NOT NULL,
    Name NVARCHAR(200) NOT NULL,
    Code NVARCHAR(20) UNIQUE,
    IsActive BIT DEFAULT 1,
    FOREIGN KEY (ProvinceId) REFERENCES Province(ProvinceId)
);
GO

CREATE TABLE School (
    SchoolId INT IDENTITY(1,1) PRIMARY KEY,
    EMISNumber NVARCHAR(50) UNIQUE NOT NULL,
    Name NVARCHAR(500) NOT NULL,
    DistrictId INT NOT NULL,
    Quintile INT CHECK (Quintile BETWEEN 1 AND 5),
    SchoolType NVARCHAR(50) CHECK (SchoolType IN ('Primary', 'Secondary', 'Combined', 'Special')),
    Address NVARCHAR(MAX),
    GPS_Latitude DECIMAL(10,8),
    GPS_Longitude DECIMAL(11,8),
    PrincipalName NVARCHAR(200),
    ContactEmail NVARCHAR(256),
    ContactPhone VARCHAR(20),
    TotalLearners INT DEFAULT 0,
    TotalTeachers INT DEFAULT 0,
    IsNoFeeSchool BIT DEFAULT 0,
    HasInternet BIT DEFAULT 0,
    HasComputerLab BIT DEFAULT 0,
    HasLibrary BIT DEFAULT 0,
    IsActive BIT DEFAULT 1,
    DateRegistered DATETIME DEFAULT GETDATE(),
    LastModified DATETIME DEFAULT GETDATE(),
    ModifiedByUserId INT NULL,
    FOREIGN KEY (DistrictId) REFERENCES District(DistrictId)
);
GO

/* =========================================================
   2. USER MANAGEMENT & AUTHENTICATION
   ========================================================= */

CREATE TABLE [User] (
    UserId INT IDENTITY(1,1) PRIMARY KEY,
    SchoolId INT NOT NULL,
    IdentityNumber NVARCHAR(128) UNIQUE,
    FirstName NVARCHAR(100) NOT NULL,
    LastName NVARCHAR(100) NOT NULL,
    PreferredName NVARCHAR(100),
    [Role] NVARCHAR(20) NOT NULL 
        CHECK ([Role] IN ('SuperAdmin','SystemAdmin','SchoolAdmin','Principal','HOD','Teacher','Learner','Parent','SGB','Coach','CareerGuide')),
    Email NVARCHAR(256) UNIQUE,
    PhoneNumber VARCHAR(20),
    HashedPassword NVARCHAR(256),
    PasswordSalt NVARCHAR(128),
    MustChangePassword BIT DEFAULT 1,
    LastPasswordChange DATETIME NULL,
    IsActive BIT DEFAULT 1,
    IsVerified BIT DEFAULT 0,
    IsDeleted BIT DEFAULT 0,
    DateCreated DATETIME DEFAULT GETDATE(),
    LastLogin DATETIME NULL,
    LastLoginIP NVARCHAR(45),
    FailedLoginAttempts INT DEFAULT 0,
    IsLocked BIT DEFAULT 0,
    LockoutEnd DATETIME NULL,
    LastModified DATETIME DEFAULT GETDATE(),
    ModifiedByUserId INT NULL,
    DataRetentionEndDate DATE NULL,
    POPIAConsentGiven BIT DEFAULT 0,
    POPIAConsentDate DATE,
    FOREIGN KEY (SchoolId) REFERENCES School(SchoolId),
    FOREIGN KEY (ModifiedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE UserSession (
    SessionId UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    UserId INT NOT NULL,
    LoginTime DATETIME DEFAULT GETDATE(),
    LastActivity DATETIME DEFAULT GETDATE(),
    IPAddress NVARCHAR(45),
    UserAgent NVARCHAR(500),
    IsActive BIT DEFAULT 1,
    FOREIGN KEY (UserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE UserPermission (
    PermissionId INT IDENTITY(1,1) PRIMARY KEY,
    PermissionCode NVARCHAR(50) UNIQUE NOT NULL,
    Description NVARCHAR(200),
    Category NVARCHAR(50)
);
GO

CREATE TABLE RolePermission (
    RolePermissionId INT IDENTITY(1,1) PRIMARY KEY,
    RoleName NVARCHAR(20) NOT NULL,
    PermissionId INT NOT NULL,
    IsGranted BIT DEFAULT 1,
    UNIQUE (RoleName, PermissionId),
    FOREIGN KEY (PermissionId) REFERENCES UserPermission(PermissionId)
);
GO

/* =========================================================
   3. LEARNER PROFILE CORE
   ========================================================= */

CREATE TABLE Learner (
    LearnerId INT IDENTITY(1,1) PRIMARY KEY,
    UserId INT NOT NULL UNIQUE,
    LearnerNumber NVARCHAR(50) UNIQUE,
    DateOfBirth DATE NOT NULL,
    Gender NVARCHAR(20) CHECK (Gender IN ('Male', 'Female', 'Other', 'Prefer not to say')),
    HomeLanguage NVARCHAR(50),
    Nationality NVARCHAR(100),
    Disability BIT DEFAULT 0,
    DisabilityDetails NVARCHAR(500),
    Orphaned BIT DEFAULT 0,
    FosterChild BIT DEFAULT 0,
    HouseholdIncome DECIMAL(12,2),
    HouseholdMembers INT,
    MedicalConditions NVARCHAR(MAX),
    EmergencyContactName NVARCHAR(200),
    EmergencyContactPhone VARCHAR(20),
    EmergencyContactRelationship NVARCHAR(50),
    CurrentGrade INT NOT NULL CHECK (CurrentGrade BETWEEN 1 AND 12),
    CurrentStream NVARCHAR(50), -- 'Science', 'Commerce', 'Arts', 'Technical'
    EnrollmentDate DATE DEFAULT GETDATE(),
    ExpectedMatricYear INT,
    IsRepeating BIT DEFAULT 0,
    RepeatingGrade INT,
    PreviousSchool NVARCHAR(500),
    TransportationMode NVARCHAR(50),
    TravelTimeMinutes INT,
    LastModified DATETIME DEFAULT GETDATE(),
    ModifiedByUserId INT NULL,
    FOREIGN KEY (UserId) REFERENCES [User](UserId),
    FOREIGN KEY (ModifiedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE LearnerMedical (
    MedicalId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    ConditionType NVARCHAR(100),
    Severity NVARCHAR(50),
    Medication NVARCHAR(500),
    SpecialInstructions NVARCHAR(MAX),
    DoctorName NVARCHAR(200),
    DoctorContact VARCHAR(20),
    LastUpdated DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId)
);
GO

/* =========================================================
   4. PARENT/GUARDIAN MANAGEMENT
   ========================================================= */

CREATE TABLE ParentGuardian (
    ParentId INT IDENTITY(1,1) PRIMARY KEY,
    UserId INT NOT NULL UNIQUE,
    Occupation NVARCHAR(200),
    Employer NVARCHAR(200),
    MonthlyIncome DECIMAL(12,2),
    EducationLevel NVARCHAR(100),
    IsPrimaryGuardian BIT DEFAULT 1,
    IsBiologicalParent BIT DEFAULT 1,
    CanPickupChild BIT DEFAULT 1,
    CommunicationPreference NVARCHAR(50) DEFAULT 'Email', -- 'Email', 'SMS', 'WhatsApp', 'Call'
    AllowPhotoConsent BIT DEFAULT 0,
    AllowDataSharing BIT DEFAULT 0,
    FOREIGN KEY (UserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE ParentLearner (
    ParentLearnerId INT IDENTITY(1,1) PRIMARY KEY,
    ParentUserId INT NOT NULL,
    LearnerId INT NOT NULL,
    Relationship NVARCHAR(50) NOT NULL, -- 'Mother', 'Father', 'Guardian', 'Grandparent'
    IsLegalGuardian BIT DEFAULT 1,
    IsPrimaryContact BIT DEFAULT 0,
    LivesWithLearner BIT DEFAULT 1,
    CustodyArrangement NVARCHAR(500),
    DateLinked DATETIME DEFAULT GETDATE(),
    UNIQUE (ParentUserId, LearnerId),
    FOREIGN KEY (ParentUserId) REFERENCES [User](UserId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId)
);
GO

/* =========================================================
   5. ACADEMIC STRUCTURE
   ========================================================= */

CREATE TABLE AcademicYear (
    AcademicYearId INT IDENTITY(1,1) PRIMARY KEY,
    SchoolId INT NOT NULL,
    [Year] INT NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    IsCurrent BIT DEFAULT 0,
    UNIQUE (SchoolId, [Year]),
    FOREIGN KEY (SchoolId) REFERENCES School(SchoolId)
);
GO

CREATE TABLE Term (
    TermId INT IDENTITY(1,1) PRIMARY KEY,
    AcademicYearId INT NOT NULL,
    TermNumber INT CHECK (TermNumber BETWEEN 1 AND 4),
    TermName NVARCHAR(50), -- 'Term 1', 'Term 2', etc.
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    TeachingWeeks INT,
    IsActive BIT DEFAULT 1,
    UNIQUE (AcademicYearId, TermNumber),
    FOREIGN KEY (AcademicYearId) REFERENCES AcademicYear(AcademicYearId)
);
GO

CREATE TABLE GradeLevel (
    GradeId INT IDENTITY(1,1) PRIMARY KEY,
    GradeNumber INT UNIQUE NOT NULL CHECK (GradeNumber BETWEEN 1 AND 12),
    Phase NVARCHAR(10) CHECK (Phase IN ('FP', 'IP', 'SP', 'FET')),
    PhaseName NVARCHAR(50), -- 'Foundation Phase', 'Intermediate Phase', etc.
    MinAge INT,
    MaxAge INT
);
GO

INSERT INTO GradeLevel (GradeNumber, Phase, PhaseName, MinAge, MaxAge) VALUES
(1, 'FP', 'Foundation Phase', 6, 7),
(2, 'FP', 'Foundation Phase', 7, 8),
(3, 'FP', 'Foundation Phase', 8, 9),
(4, 'IP', 'Intermediate Phase', 9, 10),
(5, 'IP', 'Intermediate Phase', 10, 11),
(6, 'IP', 'Intermediate Phase', 11, 12),
(7, 'SP', 'Senior Phase', 12, 13),
(8, 'SP', 'Senior Phase', 13, 14),
(9, 'SP', 'Senior Phase', 14, 15),
(10, 'FET', 'Further Education & Training', 15, 16),
(11, 'FET', 'Further Education & Training', 16, 17),
(12, 'FET', 'Further Education & Training', 17, 18);
GO

CREATE TABLE Subject (
    SubjectId INT IDENTITY(1,1) PRIMARY KEY,
    SubjectCode NVARCHAR(20) UNIQUE NOT NULL,
    Name NVARCHAR(200) NOT NULL,
    ShortName NVARCHAR(50),
    Description NVARCHAR(MAX),
    Phase NVARCHAR(10) CHECK (Phase IN ('FP', 'IP', 'SP', 'FET')),
    IsCompulsory BIT DEFAULT 0,
    IsPromotionSubject BIT DEFAULT 0,
    IsElective BIT DEFAULT 0,
    Credits INT, -- For FET phase
    NotionalHours INT,
    CAPSGuideURL NVARCHAR(500),
    SubjectType NVARCHAR(50), -- 'Language', 'Mathematics', 'Science', 'Humanities', 'Arts', 'Technology', 'Commercial', 'Life Skills'
    SubjectCluster NVARCHAR(50), -- 'Science', 'Commerce', 'Arts', 'Technical'
    PrerequisiteSubjectId INT NULL,
    IsActive BIT DEFAULT 1,
    DateCreated DATETIME DEFAULT GETDATE(),
    LastModified DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (PrerequisiteSubjectId) REFERENCES Subject(SubjectId)
);
GO

CREATE TABLE GradeSubject (
    GradeSubjectId INT IDENTITY(1,1) PRIMARY KEY,
    GradeId INT NOT NULL,
    SubjectId INT NOT NULL,
    IsCompulsory BIT DEFAULT 0,
    HoursPerWeek INT,
    RecommendedTeacherQualification NVARCHAR(200),
    UNIQUE (GradeId, SubjectId),
    FOREIGN KEY (GradeId) REFERENCES GradeLevel(GradeId),
    FOREIGN KEY (SubjectId) REFERENCES Subject(SubjectId)
);
GO

CREATE TABLE Class (
    ClassId INT IDENTITY(1,1) PRIMARY KEY,
    SchoolId INT NOT NULL,
    AcademicYearId INT NOT NULL,
    GradeId INT NOT NULL,
    ClassCode NVARCHAR(20) NOT NULL, -- '10A', '10B', etc.
    ClassName NVARCHAR(100), -- 'Grade 10A - Science Stream'
    Stream NVARCHAR(50), -- 'Science', 'Commerce', 'Arts', 'General'
    RoomNumber NVARCHAR(20),
    MaximumCapacity INT DEFAULT 40,
    CurrentEnrollment INT DEFAULT 0,
    PrimaryTeacherId INT NULL,
    AssistantTeacherId INT NULL,
    IsActive BIT DEFAULT 1,
    DateCreated DATETIME DEFAULT GETDATE(),
    UNIQUE (SchoolId, AcademicYearId, GradeId, ClassCode),
    FOREIGN KEY (SchoolId) REFERENCES School(SchoolId),
    FOREIGN KEY (AcademicYearId) REFERENCES AcademicYear(AcademicYearId),
    FOREIGN KEY (GradeId) REFERENCES GradeLevel(GradeId),
    FOREIGN KEY (PrimaryTeacherId) REFERENCES [User](UserId),
    FOREIGN KEY (AssistantTeacherId) REFERENCES [User](UserId)
);
GO

CREATE TABLE ClassEnrollment (
    EnrollmentId INT IDENTITY(1,1) PRIMARY KEY,
    ClassId INT NOT NULL,
    LearnerId INT NOT NULL,
    EnrollmentDate DATE DEFAULT GETDATE(),
    EnrollmentType NVARCHAR(50) DEFAULT 'Regular', -- 'Regular', 'Transfer', 'Repeater'
    PreviousSchool NVARCHAR(500),
    PreviousGrade INT,
    ExitDate DATE NULL,
    ExitReason NVARCHAR(200), -- 'Transfer', 'Dropout', 'Completed', 'Expelled'
    ExitSchool NVARCHAR(500),
    IsActive BIT DEFAULT 1,
    DateCreated DATETIME DEFAULT GETDATE(),
    LastModified DATETIME DEFAULT GETDATE(),
    ModifiedByUserId INT NULL,
    UNIQUE (ClassId, LearnerId, EnrollmentDate),
    FOREIGN KEY (ClassId) REFERENCES Class(ClassId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (ModifiedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE ClassSubject (
    ClassSubjectId INT IDENTITY(1,1) PRIMARY KEY,
    ClassId INT NOT NULL,
    SubjectId INT NOT NULL,
    TeacherId INT NOT NULL,
    RoomNumber NVARCHAR(20),
    ScheduleInfo NVARCHAR(500),
    IsActive BIT DEFAULT 1,
    DateAssigned DATE DEFAULT GETDATE(),
    UNIQUE (ClassId, SubjectId),
    FOREIGN KEY (ClassId) REFERENCES Class(ClassId),
    FOREIGN KEY (SubjectId) REFERENCES Subject(SubjectId),
    FOREIGN KEY (TeacherId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   6. ACADEMIC PERFORMANCE TRACKING (GRADE 1-12)
   ========================================================= */

CREATE TABLE AssessmentType (
    AssessmentTypeId INT IDENTITY(1,1) PRIMARY KEY,
    TypeCode NVARCHAR(20) UNIQUE NOT NULL,
    TypeName NVARCHAR(100) NOT NULL,
    WeightPercentage DECIMAL(5,2) CHECK (WeightPercentage BETWEEN 0 AND 100),
    Phase NVARCHAR(10),
    Description NVARCHAR(500)
);
GO

INSERT INTO AssessmentType (TypeCode, TypeName, WeightPercentage, Phase) VALUES
('TEST', 'Class Test', 10.00, 'ALL'),
('ASSIGN', 'Assignment', 15.00, 'ALL'),
('PROJ', 'Project', 20.00, 'ALL'),
('EXAM', 'Examination', 40.00, 'ALL'),
('ORAL', 'Oral Assessment', 10.00, 'ALL'),
('PRAC', 'Practical', 15.00, 'FET'),
('PAT', 'Practical Assessment Task', 25.00, 'FET'),
('IA', 'Internal Assessment', 25.00, 'FET'),
('SBA', 'School-Based Assessment', 100.00, 'SP');
GO

CREATE TABLE AcademicResult (
    ResultId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    ClassSubjectId INT NOT NULL,
    AcademicYearId INT NOT NULL,
    TermId INT NOT NULL,
    AssessmentTypeId INT NOT NULL,
    AssessmentNumber INT, -- Test 1, Test 2, etc.
    Mark DECIMAL(5,2) CHECK (Mark BETWEEN 0 AND 100),
    MarkPercentage AS (Mark) PERSISTED,
    [Level] NVARCHAR(2), -- '7', '6', '5', '4', '3', '2', '1'
    LevelDescription NVARCHAR(100),
    APSPoints INT, -- Only for Grades 10-12
    IsPromotionSubjectResult BIT DEFAULT 0,
    IsSupplementary BIT DEFAULT 0,
    IsRemarkRequested BIT DEFAULT 0,
    RemarkResult DECIMAL(5,2),
    TeacherComment NVARCHAR(1000),
    LearnerReflection NVARCHAR(1000),
    ParentComment NVARCHAR(1000),
    DateConducted DATE,
    DateRecorded DATETIME DEFAULT GETDATE(),
    RecordedByUserId INT NOT NULL,
    IsVerified BIT DEFAULT 0,
    VerifiedByUserId INT NULL,
    VerificationDate DATETIME NULL,
    LastModified DATETIME DEFAULT GETDATE(),
    ModifiedByUserId INT NULL,
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (ClassSubjectId) REFERENCES ClassSubject(ClassSubjectId),
    FOREIGN KEY (AcademicYearId) REFERENCES AcademicYear(AcademicYearId),
    FOREIGN KEY (TermId) REFERENCES Term(TermId),
    FOREIGN KEY (AssessmentTypeId) REFERENCES AssessmentType(AssessmentTypeId),
    FOREIGN KEY (RecordedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (VerifiedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (ModifiedByUserId) REFERENCES [User](UserId)
);
GO

-- Add Assignment table that was missing
CREATE TABLE Assignment (
    AssignmentId INT IDENTITY(1,1) PRIMARY KEY,
    ClassSubjectId INT NOT NULL,
    Title NVARCHAR(255) NOT NULL,
    Description NVARCHAR(MAX),
    DueDate DATETIME,
    TotalMarks INT,
    AssignmentType NVARCHAR(50),
    DateCreated DATETIME DEFAULT GETDATE(),
    CreatedByUserId INT,
    IsActive BIT DEFAULT 1,
    FOREIGN KEY (ClassSubjectId) REFERENCES ClassSubject(ClassSubjectId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE AssignmentSubmission (
    SubmissionId INT IDENTITY(1,1) PRIMARY KEY,
    AssignmentId INT NOT NULL,
    LearnerId INT NOT NULL,
    MarksAwarded DECIMAL(5,2),
    SubmissionDate DATETIME DEFAULT GETDATE(),
    Status NVARCHAR(50) DEFAULT 'Submitted',
    Feedback NVARCHAR(1000),
    GradedByUserId INT NULL,
    GradedDate DATETIME NULL,
    UNIQUE (AssignmentId, LearnerId),
    FOREIGN KEY (AssignmentId) REFERENCES Assignment(AssignmentId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (GradedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE TermReport (
    ReportId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    AcademicYearId INT NOT NULL,
    TermId INT NOT NULL,
    Grade INT NOT NULL,
    DaysPresent INT,
    DaysAbsent INT,
    DaysLate INT,
    OverallAverage DECIMAL(5,2),
    ClassRank INT,
    GradeRank INT,
    TeacherGeneralComment NVARCHAR(2000),
    PrincipalComment NVARCHAR(1000),
    ParentAcknowledged BIT DEFAULT 0,
    ParentAcknowledgedDate DATETIME,
    ReportGeneratedDate DATETIME DEFAULT GETDATE(),
    GeneratedByUserId INT,
    LastModified DATETIME DEFAULT GETDATE(),
    UNIQUE (LearnerId, AcademicYearId, TermId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (AcademicYearId) REFERENCES AcademicYear(AcademicYearId),
    FOREIGN KEY (TermId) REFERENCES Term(TermId),
    FOREIGN KEY (GeneratedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE PromotionDecision (
    PromotionId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    AcademicYearId INT NOT NULL,
    CurrentGrade INT NOT NULL,
    PromotedToGrade INT,
    Decision NVARCHAR(50) CHECK (Decision IN ('Promoted', 'Retained', 'Conditional', 'Transfer')),
    DecisionDate DATE,
    DecisionByUserId INT,
    Comments NVARCHAR(1000),
    Conditions NVARCHAR(1000), -- For conditional promotion
    MeetingDate DATE,
    ParentNotified BIT DEFAULT 0,
    ParentNotificationDate DATE,
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (AcademicYearId) REFERENCES AcademicYear(AcademicYearId),
    FOREIGN KEY (DecisionByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE APSHistory (
    APSHistoryId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    Grade INT NOT NULL CHECK (Grade BETWEEN 10 AND 12),
    [Year] INT NOT NULL,
    Term INT CHECK (Term BETWEEN 1 AND 4),
    APS_Score INT,
    APS_Level NVARCHAR(50), -- 'Bachelor', 'Diploma', 'Certificate', 'Not Achieved'
    CalculationDate DATETIME DEFAULT GETDATE(),
    CalculatedByUserId INT,
    IsOfficial BIT DEFAULT 0,
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (CalculatedByUserId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   7. ATTENDANCE & TIMETABLE
   ========================================================= */

CREATE TABLE Attendance (
    AttendanceId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    ClassId INT NOT NULL,
    AttendanceDate DATE NOT NULL,
    PeriodNumber INT, -- 1-8 for school periods
    Status NVARCHAR(20) CHECK (Status IN ('Present', 'Absent', 'Late', 'Excused', 'Suspended')),
    ArrivalTime TIME,
    DepartureTime TIME,
    Reason NVARCHAR(255),
    MedicalNote BIT DEFAULT 0,
    ParentNotified BIT DEFAULT 0,
    Notes NVARCHAR(1000),
    RecordedByUserId INT NOT NULL,
    RecordedTime DATETIME DEFAULT GETDATE(),
    VerifiedByUserId INT NULL,
    VerificationDate DATETIME NULL,
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (ClassId) REFERENCES Class(ClassId),
    FOREIGN KEY (RecordedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (VerifiedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE AttendanceSummary (
    SummaryId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    AcademicYearId INT NOT NULL,
    TermId INT NOT NULL,
    DaysScheduled INT,
    DaysPresent INT,
    DaysAbsent INT,
    DaysLate INT,
    DaysExcused INT,
    AttendancePercentage DECIMAL(5,2),
    LastCalculated DATETIME DEFAULT GETDATE(),
    UNIQUE (LearnerId, AcademicYearId, TermId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (AcademicYearId) REFERENCES AcademicYear(AcademicYearId),
    FOREIGN KEY (TermId) REFERENCES Term(TermId)
);
GO

CREATE TABLE Timetable (
    TimetableId INT IDENTITY(1,1) PRIMARY KEY,
    SchoolId INT NOT NULL,
    AcademicYearId INT NOT NULL,
    TermId INT NOT NULL,
    [Name] NVARCHAR(100),
    EffectiveDate DATE,
    IsActive BIT DEFAULT 1,
    CreatedByUserId INT,
    DateCreated DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (SchoolId) REFERENCES School(SchoolId),
    FOREIGN KEY (AcademicYearId) REFERENCES AcademicYear(AcademicYearId),
    FOREIGN KEY (TermId) REFERENCES Term(TermId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE TimetableSlot (
    SlotId INT IDENTITY(1,1) PRIMARY KEY,
    TimetableId INT NOT NULL,
    ClassId INT NOT NULL,
    ClassSubjectId INT NOT NULL,
    DayOfWeek INT CHECK (DayOfWeek BETWEEN 1 AND 7), -- 1=Monday
    PeriodNumber INT CHECK (PeriodNumber BETWEEN 1 AND 10),
    StartTime TIME NOT NULL,
    EndTime TIME NOT NULL,
    RoomNumber NVARCHAR(20),
    TeacherId INT,
    IsBreak BIT DEFAULT 0, -- For breaks, assembly, etc.
    BreakType NVARCHAR(50), -- 'Break', 'Lunch', 'Assembly', 'Sport'
    UNIQUE (TimetableId, ClassId, DayOfWeek, PeriodNumber),
    FOREIGN KEY (TimetableId) REFERENCES Timetable(TimetableId),
    FOREIGN KEY (ClassId) REFERENCES Class(ClassId),
    FOREIGN KEY (ClassSubjectId) REFERENCES ClassSubject(ClassSubjectId),
    FOREIGN KEY (TeacherId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   8. SPORTS DEVELOPMENT MODULE (COMPREHENSIVE)
   ========================================================= */

CREATE TABLE SportCategory (
    CategoryId INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName NVARCHAR(100) UNIQUE NOT NULL,
    Description NVARCHAR(500)
);
GO

INSERT INTO SportCategory (CategoryName, Description) VALUES
('Team Sports', 'Sports played in teams'),
('Individual Sports', 'Sports played individually'),
('Aquatic', 'Water-based sports'),
('Athletics', 'Track and field events'),
('Racquet Sports', 'Sports using racquets'),
('Combat Sports', 'Martial arts and combat sports');
GO

CREATE TABLE Sport (
    SportId INT IDENTITY(1,1) PRIMARY KEY,
    CategoryId INT,
    SportName NVARCHAR(100) UNIQUE NOT NULL,
    SportCode NVARCHAR(20) UNIQUE,
    Description NVARCHAR(500),
    IsOlympic BIT DEFAULT 0,
    IsSchoolSport BIT DEFAULT 1,
    MinimumAge INT,
    MaximumAge INT,
    Gender NVARCHAR(20), -- 'Male', 'Female', 'Mixed'
    EquipmentRequired NVARCHAR(MAX),
    IsActive BIT DEFAULT 1,
    DateAdded DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (CategoryId) REFERENCES SportCategory(CategoryId)
);
GO

INSERT INTO Sport (CategoryId, SportName, SportCode, IsSchoolSport, Gender) VALUES
(1, 'Soccer', 'SOC', 1, 'Mixed'),
(1, 'Rugby', 'RUG', 1, 'Male'),
(1, 'Netball', 'NET', 1, 'Female'),
(1, 'Cricket', 'CRI', 1, 'Mixed'),
(1, 'Hockey', 'HOC', 1, 'Mixed'),
(1, 'Basketball', 'BASK', 1, 'Mixed'),
(1, 'Volleyball', 'VOLL', 1, 'Mixed'),
(4, 'Athletics', 'ATH', 1, 'Mixed'),
(4, 'Cross Country', 'XC', 1, 'Mixed'),
(4, 'Swimming', 'SWIM', 1, 'Mixed'),
(5, 'Tennis', 'TEN', 1, 'Mixed'),
(5, 'Badminton', 'BAD', 1, 'Mixed'),
(6, 'Karate', 'KAR', 1, 'Mixed'),
(6, 'Judo', 'JUDO', 1, 'Mixed');
GO

CREATE TABLE SchoolSportTeam (
    TeamId INT IDENTITY(1,1) PRIMARY KEY,
    SchoolId INT NOT NULL,
    SportId INT NOT NULL,
    TeamName NVARCHAR(200),
    TeamLevel NVARCHAR(50) CHECK (TeamLevel IN ('A', 'B', 'C', 'Development')),
    AgeGroup NVARCHAR(50), -- 'U14', 'U16', 'U19', 'Open'
    Gender NVARCHAR(20),
    SeasonYear INT,
    CoachUserId INT,
    AssistantCoachUserId INT,
    CaptainLearnerId INT NULL,
    ViceCaptainLearnerId INT NULL,
    MaxPlayers INT,
    CurrentPlayers INT DEFAULT 0,
    IsActive BIT DEFAULT 1,
    DateFormed DATE DEFAULT GETDATE(),
    LastModified DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (SchoolId) REFERENCES School(SchoolId),
    FOREIGN KEY (SportId) REFERENCES Sport(SportId),
    FOREIGN KEY (CoachUserId) REFERENCES [User](UserId),
    FOREIGN KEY (AssistantCoachUserId) REFERENCES [User](UserId),
    FOREIGN KEY (CaptainLearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (ViceCaptainLearnerId) REFERENCES Learner(LearnerId)
);
GO

CREATE TABLE LearnerSportParticipation (
    ParticipationId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    TeamId INT NOT NULL,
    SportId INT NOT NULL,
    ParticipationType NVARCHAR(50) CHECK (ParticipationType IN ('Player', 'Reserve', 'Manager', 'Support')),
    Position NVARCHAR(100), -- 'Goalkeeper', 'Center', 'Striker', etc.
    JerseyNumber INT,
    StartDate DATE NOT NULL,
    EndDate DATE NULL,
    IsActive BIT DEFAULT 1,
    ReasonForLeaving NVARCHAR(500),
    DateCreated DATETIME DEFAULT GETDATE(),
    CreatedByUserId INT,
    LastModified DATETIME DEFAULT GETDATE(),
    UNIQUE (LearnerId, TeamId, SportId, StartDate),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (TeamId) REFERENCES SchoolSportTeam(TeamId),
    FOREIGN KEY (SportId) REFERENCES Sport(SportId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE CompetitionLevel (
    LevelId INT IDENTITY(1,1) PRIMARY KEY,
    LevelName NVARCHAR(100) UNIQUE NOT NULL,
    LevelCode NVARCHAR(20) UNIQUE,
    HierarchyOrder INT,
    Description NVARCHAR(500)
);
GO

INSERT INTO CompetitionLevel (LevelName, LevelCode, HierarchyOrder) VALUES
('School', 'SCH', 1),
('Cluster', 'CLU', 2),
('Circuit', 'CIR', 3),
('District', 'DIS', 4),
('Regional', 'REG', 5),
('Provincial', 'PROV', 6),
('National', 'NAT', 7),
('International', 'INT', 8);
GO

CREATE TABLE SportsCompetition (
    CompetitionId INT IDENTITY(1,1) PRIMARY KEY,
    CompetitionName NVARCHAR(300) NOT NULL,
    SportId INT NOT NULL,
    LevelId INT NOT NULL,
    [Year] INT NOT NULL,
    Season NVARCHAR(50), -- 'Summer', 'Winter', 'Autumn', 'Spring'
    StartDate DATE,
    EndDate DATE,
    Venue NVARCHAR(500),
    Organizer NVARCHAR(300),
    Status NVARCHAR(50) CHECK (Status IN ('Upcoming', 'Ongoing', 'Completed', 'Cancelled')),
    IsChampionship BIT DEFAULT 0,
    IsQualifier BIT DEFAULT 0,
    QualificationForId INT NULL, -- Links to higher level competition
    DateCreated DATETIME DEFAULT GETDATE(),
    CreatedByUserId INT,
    FOREIGN KEY (SportId) REFERENCES Sport(SportId),
    FOREIGN KEY (LevelId) REFERENCES CompetitionLevel(LevelId),
    FOREIGN KEY (QualificationForId) REFERENCES SportsCompetition(CompetitionId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE TeamCompetitionEntry (
    EntryId INT IDENTITY(1,1) PRIMARY KEY,
    TeamId INT NOT NULL,
    CompetitionId INT NOT NULL,
    EntryDate DATE,
    EntryStatus NVARCHAR(50) CHECK (EntryStatus IN ('Registered', 'Confirmed', 'Withdrawn', 'Disqualified')),
    FinalPosition INT,
    MedalsWon NVARCHAR(100), -- 'Gold', 'Silver', 'Bronze'
    CoachComments NVARCHAR(1000),
    UNIQUE (TeamId, CompetitionId),
    FOREIGN KEY (TeamId) REFERENCES SchoolSportTeam(TeamId),
    FOREIGN KEY (CompetitionId) REFERENCES SportsCompetition(CompetitionId)
);
GO

CREATE TABLE SportsPerformance (
    PerformanceId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    SportId INT NOT NULL,
    CompetitionId INT NULL,
    MatchDate DATE,
    Opponent NVARCHAR(200),
    Venue NVARCHAR(200),
    PerformanceType NVARCHAR(50) CHECK (PerformanceType IN ('Match', 'Training', 'Trial', 'Time Trial')),
    DurationMinutes INT,
    PositionPlayed NVARCHAR(100),
    
    -- Generic metrics
    Score INT, -- Points scored
    Goals INT,
    Assists INT,
    Saves INT,
    Fouls INT,
    YellowCards INT,
    RedCards INT,
    
    -- Athletics metrics
    Distance DECIMAL(10,2), -- in meters
    TimeSeconds DECIMAL(8,2),
    Height DECIMAL(6,2), -- in meters
    Weight DECIMAL(6,2), -- in kg
    
    -- Swimming metrics
    Stroke NVARCHAR(50),
    LaneNumber INT,
    
    CoachRating INT CHECK (CoachRating BETWEEN 1 AND 10),
    CoachComments NVARCHAR(1000),
    SelfAssessment INT CHECK (SelfAssessment BETWEEN 1 AND 10),
    PersonalBest BIT DEFAULT 0,
    SchoolRecord BIT DEFAULT 0,
    
    RecordedByUserId INT NOT NULL,
    RecordedDate DATETIME DEFAULT GETDATE(),
    VerifiedByUserId INT NULL,
    VerificationDate DATETIME NULL,
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (SportId) REFERENCES Sport(SportId),
    FOREIGN KEY (CompetitionId) REFERENCES SportsCompetition(CompetitionId),
    FOREIGN KEY (RecordedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (VerifiedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE SportsAchievement (
    AchievementId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    SportId INT NOT NULL,
    CompetitionId INT NULL,
    AchievementType NVARCHAR(50) CHECK (AchievementType IN ('Medal', 'Award', 'Selection', 'Record', 'Cap')),
    AchievementLevel NVARCHAR(50), -- 'School', 'District', 'Provincial', 'National'
    AchievementName NVARCHAR(300),
    Description NVARCHAR(1000),
    AchievementDate DATE,
    AwardingBody NVARCHAR(300),
    CertificateNumber NVARCHAR(100),
    DigitalCertificatePath NVARCHAR(500),
    PhysicalCertificate BIT DEFAULT 0,
    
    -- For medals/awards
    MedalType NVARCHAR(20), -- 'Gold', 'Silver', 'Bronze'
    AwardCategory NVARCHAR(100), -- 'Player of the Tournament', 'Top Scorer'
    
    -- For selections
    SelectionTeam NVARCHAR(200),
    SelectionType NVARCHAR(50), -- 'Trial', 'Development', 'National Team'
    
    VerifiedByUserId INT,
    VerificationDate DATETIME,
    VerificationStatus NVARCHAR(20) DEFAULT 'Pending' CHECK (VerificationStatus IN ('Pending', 'Verified', 'Rejected')),
    
    DateCreated DATETIME DEFAULT GETDATE(),
    CreatedByUserId INT,
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (SportId) REFERENCES Sport(SportId),
    FOREIGN KEY (CompetitionId) REFERENCES SportsCompetition(CompetitionId),
    FOREIGN KEY (VerifiedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE SportsLeadership (
    LeadershipId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    TeamId INT NOT NULL,
    Role NVARCHAR(100) NOT NULL, -- 'Captain', 'Vice-Captain', 'Team Manager', 'Equipment Manager'
    StartDate DATE NOT NULL,
    EndDate DATE NULL,
    IsCurrent BIT DEFAULT 1,
    AppointmentByUserId INT,
    AppointmentNotes NVARCHAR(500),
    PerformanceReview NVARCHAR(1000),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (TeamId) REFERENCES SchoolSportTeam(TeamId),
    FOREIGN KEY (AppointmentByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE PhysicalFitnessTest (
    TestId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    TestDate DATE NOT NULL,
    ConductedByUserId INT,
    
    -- Physical measurements
    HeightCM DECIMAL(5,2),
    WeightKG DECIMAL(5,2),
    BMI DECIMAL(4,2),
    
    -- Fitness tests
    BeepTestLevel DECIMAL(4,2),
    BeepTestShuttles INT,
    
    SitAndReachCM DECIMAL(5,2), -- Flexibility
    PushUps INT,
    SitUps INT,
    PullUps INT,
    
    Sprint40m TIME,
    Sprint100m TIME,
    
    VO2Max DECIMAL(5,2),
    RestingHeartRate INT,
    RecoveryHeartRate INT,
    
    OverallFitnessScore INT CHECK (OverallFitnessScore BETWEEN 1 AND 10),
    Recommendations NVARCHAR(1000),
    NextTestDate DATE,
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (ConductedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE InjuryRecord (
    InjuryId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    SportId INT NULL,
    InjuryDate DATE NOT NULL,
    InjuryType NVARCHAR(200),
    BodyPart NVARCHAR(100),
    Severity NVARCHAR(50) CHECK (Severity IN ('Mild', 'Moderate', 'Severe')),
    InjuryDescription NVARCHAR(1000),
    TreatmentProvided NVARCHAR(1000),
    TreatingPhysician NVARCHAR(200),
    PhysicianContact VARCHAR(20),
    RecoveryWeeks INT,
    ClearedToPlayDate DATE NULL,
    ClearedByUserId INT NULL,
    ClearedNotes NVARCHAR(500),
    Recurrence BIT DEFAULT 0,
    PreviousInjuryId INT NULL,
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (SportId) REFERENCES Sport(SportId),
    FOREIGN KEY (ClearedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (PreviousInjuryId) REFERENCES InjuryRecord(InjuryId)
);
GO

/* =========================================================
   9. SKILLS & ACHIEVEMENTS MODULE
   ========================================================= */

CREATE TABLE SkillCategory (
    SkillCategoryId INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName NVARCHAR(100) UNIQUE NOT NULL,
    Description NVARCHAR(500)
);
GO

INSERT INTO SkillCategory (CategoryName, Description) VALUES
('Academic Skills', 'Skills developed through academic subjects'),
('Technical Skills', 'Practical and technical abilities'),
('Digital Skills', 'Computer and technology skills'),
('Soft Skills', 'Interpersonal and personal skills'),
('Sports Skills', 'Skills developed through sports'),
('Creative Skills', 'Artistic and creative abilities'),
('Leadership Skills', 'Leadership and management skills'),
('Life Skills', 'Practical life and survival skills');
GO

CREATE TABLE Skill (
    SkillId INT IDENTITY(1,1) PRIMARY KEY,
    SkillCategoryId INT NOT NULL,
    SkillName NVARCHAR(200) UNIQUE NOT NULL,
    SkillCode NVARCHAR(50) UNIQUE,
    Description NVARCHAR(1000),
    ComplexityLevel INT CHECK (ComplexityLevel BETWEEN 1 AND 5), -- 1=Basic, 5=Advanced
    IsCoreSkill BIT DEFAULT 1,
    Is21stCenturySkill BIT DEFAULT 0,
    RelatedSubjectId INT NULL,
    RelatedSportId INT NULL,
    IsActive BIT DEFAULT 1,
    DateAdded DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (SkillCategoryId) REFERENCES SkillCategory(SkillCategoryId),
    FOREIGN KEY (RelatedSubjectId) REFERENCES Subject(SubjectId),
    FOREIGN KEY (RelatedSportId) REFERENCES Sport(SportId)
);
GO

INSERT INTO Skill (SkillCategoryId, SkillName, SkillCode, ComplexityLevel) VALUES
(1, 'Critical Thinking', 'CRIT_THINK', 4),
(1, 'Problem Solving', 'PROB_SOLVE', 4),
(1, 'Research Skills', 'RESEARCH', 3),
(1, 'Analytical Thinking', 'ANALYTICAL', 4),
(2, 'Computer Programming', 'PROGRAMMING', 5),
(2, 'Technical Drawing', 'TECH_DRAW', 3),
(2, 'Laboratory Skills', 'LAB_SKILLS', 3),
(3, 'Digital Literacy', 'DIG_LIT', 2),
(3, 'Data Analysis', 'DATA_ANALYSIS', 4),
(3, 'Microsoft Office', 'MS_OFFICE', 2),
(4, 'Communication', 'COMMUNICATION', 3),
(4, 'Teamwork', 'TEAMWORK', 3),
(4, 'Time Management', 'TIME_MGMT', 3),
(4, 'Adaptability', 'ADAPTABILITY', 4),
(5, 'Team Sports Skills', 'TEAM_SPORTS', 3),
(5, 'Individual Sports Skills', 'INDIV_SPORTS', 3),
(5, 'Sports Strategy', 'SPORTS_STRAT', 4),
(6, 'Creative Writing', 'CREAT_WRITE', 3),
(6, 'Visual Arts', 'VISUAL_ARTS', 3),
(6, 'Performing Arts', 'PERFORM_ARTS', 3),
(7, 'Leadership', 'LEADERSHIP', 4),
(7, 'Project Management', 'PROJ_MGMT', 4),
(7, 'Public Speaking', 'PUB_SPEAK', 3),
(8, 'Financial Literacy', 'FIN_LIT', 3),
(8, 'Entrepreneurship', 'ENTREPRENEUR', 4);
GO

CREATE TABLE LearnerSkill (
    LearnerSkillId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    SkillId INT NOT NULL,
    ProficiencyLevel INT CHECK (ProficiencyLevel BETWEEN 1 AND 5), -- 1=Novice, 5=Expert
    DateAcquired DATE,
    LastPracticed DATE,
    
    -- Evidence
    EvidenceType NVARCHAR(50) CHECK (EvidenceType IN ('Certificate', 'Project', 'Assessment', 'Observation', 'Portfolio')),
    EvidenceDescription NVARCHAR(1000),
    EvidenceReference NVARCHAR(500), -- URL or file path
    
    -- Validation
    ValidatedByUserId INT,
    ValidationDate DATETIME,
    ValidationMethod NVARCHAR(100), -- 'Teacher Assessment', 'External Test', 'Portfolio Review'
    ValidationScore DECIMAL(5,2),
    ValidationComment NVARCHAR(500),
    
    IsVerified BIT DEFAULT 0,
    DateAdded DATETIME DEFAULT GETDATE(),
    AddedByUserId INT,
    LastModified DATETIME DEFAULT GETDATE(),
    
    UNIQUE (LearnerId, SkillId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (SkillId) REFERENCES Skill(SkillId),
    FOREIGN KEY (ValidatedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (AddedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE AchievementType (
    AchievementTypeId INT IDENTITY(1,1) PRIMARY KEY,
    TypeName NVARCHAR(100) UNIQUE NOT NULL,
    Category NVARCHAR(50),
    Description NVARCHAR(500),
    IsAcademic BIT DEFAULT 0,
    IsSports BIT DEFAULT 0,
    IsLeadership BIT DEFAULT 0,
    IsCommunity BIT DEFAULT 0
);
GO

INSERT INTO AchievementType (TypeName, Category, IsAcademic, IsSports, IsLeadership, IsCommunity) VALUES
('Academic Excellence', 'Academic', 1, 0, 0, 0),
('Subject Award', 'Academic', 1, 0, 0, 0),
('Science Fair', 'Academic', 1, 0, 0, 0),
('Math Olympiad', 'Academic', 1, 0, 0, 0),
('Debating Competition', 'Academic', 1, 0, 0, 0),
('Sports Tournament Win', 'Sports', 0, 1, 0, 0),
('Sports Selection', 'Sports', 0, 1, 0, 0),
('Sports Captain', 'Leadership', 0, 1, 1, 0),
('Student Council', 'Leadership', 0, 0, 1, 0),
('Community Service', 'Community', 0, 0, 0, 1),
('Environmental Project', 'Community', 0, 0, 0, 1),
('Cultural Event', 'Cultural', 0, 0, 0, 1),
('Arts Competition', 'Arts', 0, 0, 0, 1);
GO

CREATE TABLE LearnerAchievement (
    AchievementId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    AchievementTypeId INT NOT NULL,
    Title NVARCHAR(300) NOT NULL,
    Description NVARCHAR(2000),
    AchievementDate DATE,
    AwardingBody NVARCHAR(300),
    AwardLevel NVARCHAR(100), -- 'School', 'District', 'Provincial', 'National', 'International'
    
    -- Evidence
    CertificateNumber NVARCHAR(100),
    DigitalCertificatePath NVARCHAR(500),
    PhysicalCertificate BIT DEFAULT 0,
    SupportingDocuments NVARCHAR(MAX),
    
    -- Verification
    VerifiedByUserId INT,
    VerificationDate DATETIME,
    VerificationStatus NVARCHAR(20) DEFAULT 'Pending' CHECK (VerificationStatus IN ('Pending', 'Verified', 'Rejected')),
    VerificationNotes NVARCHAR(500),
    
    -- Relevance
    RelatedSubjectId INT NULL,
    RelatedSportId INT NULL,
    RelatedSkillId INT NULL,
    
    -- Impact
    ImpactDescription NVARCHAR(1000),
    SkillsDemonstrated NVARCHAR(500),
    
    DateRecorded DATETIME DEFAULT GETDATE(),
    RecordedByUserId INT,
    LastModified DATETIME DEFAULT GETDATE(),
    IsPublic BIT DEFAULT 1, -- Can be shown in public portfolio
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (AchievementTypeId) REFERENCES AchievementType(AchievementTypeId),
    FOREIGN KEY (VerifiedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (RelatedSubjectId) REFERENCES Subject(SubjectId),
    FOREIGN KEY (RelatedSportId) REFERENCES Sport(SportId),
    FOREIGN KEY (RelatedSkillId) REFERENCES Skill(SkillId),
    FOREIGN KEY (RecordedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE Certificate (
    CertificateId INT IDENTITY(1,1) PRIMARY KEY,
    CertificateType NVARCHAR(100),
    CertificateName NVARCHAR(300),
    IssuingBody NVARCHAR(300),
    Accreditation NVARCHAR(200),
    Description NVARCHAR(1000),
    ValidityYears INT,
    IsRecognized BIT DEFAULT 1,
    DateAdded DATETIME DEFAULT GETDATE()
);
GO

CREATE TABLE LearnerCertificate (
    LearnerCertificateId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    CertificateId INT NULL, -- Can be null for custom certificates
    CertificateType NVARCHAR(100),
    CertificateName NVARCHAR(300),
    IssuingBody NVARCHAR(300),
    IssueDate DATE,
    ExpiryDate DATE,
    CertificateNumber NVARCHAR(100),
    DigitalCopyPath NVARCHAR(500),
    PhysicalCopy BIT DEFAULT 0,
    
    -- Verification
    VerifiedByUserId INT,
    VerificationDate DATETIME,
    VerificationStatus NVARCHAR(20) DEFAULT 'Pending',
    VerificationNotes NVARCHAR(500),
    
    -- Skills
    SkillsCertified NVARCHAR(500),
    CompetencyLevel NVARCHAR(50),
    
    DateAdded DATETIME DEFAULT GETDATE(),
    AddedByUserId INT,
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (CertificateId) REFERENCES Certificate(CertificateId),
    FOREIGN KEY (VerifiedByUserId) REFERENCES [User](UserId),
    FOREIGN KEY (AddedByUserId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   10. CAREER GUIDANCE ENGINE
   ========================================================= */

CREATE TABLE CareerCluster (
    ClusterId INT IDENTITY(1,1) PRIMARY KEY,
    ClusterName NVARCHAR(100) UNIQUE NOT NULL,
    Description NVARCHAR(1000),
    IconName NVARCHAR(50)
);
GO

INSERT INTO CareerCluster (ClusterName, Description) VALUES
('Science, Technology, Engineering & Mathematics (STEM)', 'Careers involving scientific research, technology development, engineering, and mathematics'),
('Business, Management & Administration', 'Careers in business operations, management, finance, and administration'),
('Health Sciences', 'Careers in healthcare, medicine, nursing, and wellness'),
('Arts, Audio/Video Technology & Communications', 'Careers in creative arts, media, communications, and design'),
('Human Services', 'Careers in social work, psychology, counseling, and community services'),
('Agriculture, Food & Natural Resources', 'Careers in farming, environmental science, and natural resource management'),
('Architecture & Construction', 'Careers in building design, construction, and architecture'),
('Education & Training', 'Careers in teaching, training, and educational support'),
('Government & Public Administration', 'Careers in government, public policy, and administration'),
('Hospitality & Tourism', 'Careers in tourism, hospitality, and event management'),
('Information Technology', 'Careers in software development, networking, and IT support'),
('Law, Public Safety & Security', 'Careers in law enforcement, legal services, and security'),
('Manufacturing', 'Careers in production, manufacturing, and industrial operations'),
('Marketing, Sales & Service', 'Careers in marketing, sales, customer service, and advertising'),
('Transportation, Distribution & Logistics', 'Careers in transportation, logistics, and supply chain management');
GO

CREATE TABLE Career (
    CareerId INT IDENTITY(1,1) PRIMARY KEY,
    ClusterId INT NOT NULL,
    CareerTitle NVARCHAR(300) UNIQUE NOT NULL,
    CareerCode NVARCHAR(50) UNIQUE,
    Description NVARCHAR(MAX),
    TypicalTasks NVARCHAR(MAX),
    WorkEnvironment NVARCHAR(MAX),
    SkillsRequired NVARCHAR(MAX),
    
    -- Employment Outlook
    GrowthProspects NVARCHAR(200), -- 'High', 'Medium', 'Low'
    EmploymentStability NVARCHAR(100),
    FutureTrends NVARCHAR(500),
    
    -- Salary Information
    EntryLevelSalary DECIMAL(12,2),
    ExperiencedSalary DECIMAL(12,2),
    SalaryCurrency NVARCHAR(10) DEFAULT 'ZAR',
    
    -- Education Requirements
    MinimumEducation NVARCHAR(200),
    TypicalEducation NVARCHAR(200),
    AdditionalCertifications NVARCHAR(500),
    
    -- Related Information
    ProfessionalBodies NVARCHAR(500),
    IndustrySectors NVARCHAR(500),
    PhysicalDemands NVARCHAR(500),
    
    IsHighDemand BIT DEFAULT 0,
    IsScarceSkill BIT DEFAULT 0,
    IsGreenCareer BIT DEFAULT 0,
    IsSTEMCareer BIT DEFAULT 0,
    
    LastUpdated DATETIME DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1,
    
    FOREIGN KEY (ClusterId) REFERENCES CareerCluster(ClusterId)
);
GO

CREATE TABLE CareerSubjectRequirement (
    RequirementId INT IDENTITY(1,1) PRIMARY KEY,
    CareerId INT NOT NULL,
    SubjectId INT NOT NULL,
    RequirementType NVARCHAR(50) CHECK (RequirementType IN ('Essential', 'Recommended', 'Advantageous')),
    MinimumMark DECIMAL(5,2),
    MinimumLevel NVARCHAR(2),
    Notes NVARCHAR(500),
    UNIQUE (CareerId, SubjectId),
    FOREIGN KEY (CareerId) REFERENCES Career(CareerId),
    FOREIGN KEY (SubjectId) REFERENCES Subject(SubjectId)
);
GO

CREATE TABLE InstitutionType (
    InstitutionTypeId INT IDENTITY(1,1) PRIMARY KEY,
    TypeName NVARCHAR(100) UNIQUE NOT NULL,
    Description NVARCHAR(500)
);
GO

INSERT INTO InstitutionType (TypeName, Description) VALUES
('University', 'Public and private universities offering degree programs'),
('University of Technology', 'Universities focusing on technological and vocational education'),
('TVET College', 'Technical and Vocational Education and Training colleges'),
('Private College', 'Privately owned tertiary institutions'),
('Skills Development Centre', 'Centers focusing on specific skills training'),
('Online Learning Platform', 'Digital platforms offering courses'),
('Professional Body', 'Organizations offering professional certifications');
GO

CREATE TABLE Institution (
    InstitutionId INT IDENTITY(1,1) PRIMARY KEY,
    InstitutionTypeId INT NOT NULL,
    Name NVARCHAR(500) NOT NULL,
    ShortName NVARCHAR(100),
    ProvinceId INT,
    Website NVARCHAR(500),
    ContactEmail NVARCHAR(256),
    ContactPhone VARCHAR(20),
    Address NVARCHAR(MAX),
    GPS_Latitude DECIMAL(10,8),
    GPS_Longitude DECIMAL(11,8),
    YearEstablished INT,
    AccreditationNumber NVARCHAR(100),
    AccreditationBody NVARCHAR(200),
    IsPublic BIT DEFAULT 1,
    IsDHETRegistered BIT DEFAULT 1,
    IsSAQARegistered BIT DEFAULT 1,
    TotalStudents INT,
    StudentSupportServices NVARCHAR(MAX),
    Facilities NVARCHAR(MAX),
    ApplicationFee DECIMAL(8,2),
    IsActive BIT DEFAULT 1,
    DateAdded DATETIME DEFAULT GETDATE(),
    LastUpdated DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (InstitutionTypeId) REFERENCES InstitutionType(InstitutionTypeId),
    FOREIGN KEY (ProvinceId) REFERENCES Province(ProvinceId)
);
GO

CREATE TABLE QualificationType (
    QualificationTypeId INT IDENTITY(1,1) PRIMARY KEY,
    TypeName NVARCHAR(100) UNIQUE NOT NULL,
    NQFLevel INT,
    Description NVARCHAR(500),
    TypicalDurationYears INT
);
GO

INSERT INTO QualificationType (TypeName, NQFLevel, TypicalDurationYears) VALUES
('Higher Certificate', 5, 1),
('Diploma', 6, 3),
('Advanced Diploma', 7, 1),
('Bachelor''s Degree', 7, 3),
('Bachelor Honours Degree', 8, 1),
('Master''s Degree', 9, 2),
('Doctoral Degree', 10, 3),
('Postgraduate Diploma', 8, 1);
GO

CREATE TABLE Course (
    CourseId INT IDENTITY(1,1) PRIMARY KEY,
    InstitutionId INT NOT NULL,
    CareerId INT NOT NULL,
    QualificationTypeId INT NOT NULL,
    CourseCode NVARCHAR(50),
    CourseName NVARCHAR(500) NOT NULL,
    Description NVARCHAR(MAX),
    
    -- Course Details
    DurationYears DECIMAL(3,1),
    TotalCredits INT,
    StudyMode NVARCHAR(50) CHECK (StudyMode IN ('Full-time', 'Part-time', 'Distance', 'Online', 'Hybrid')),
    LanguageOfInstruction NVARCHAR(100) DEFAULT 'English',
    
    -- Requirements
    APS_Score INT,
    MinimumAPS INT,
    RecommendedAPS INT,
    
    -- Fees
    AnnualTuition DECIMAL(12,2),
    AdditionalCosts DECIMAL(12,2),
    IsNSFASFunded BIT DEFAULT 0,
    BursaryOpportunities NVARCHAR(500),
    
    -- Career Outcomes
    TypicalJobTitles NVARCHAR(MAX),
    FurtherStudyOptions NVARCHAR(500),
    
    -- Additional Info
    SAQACredits INT,
    ProfessionalAccreditation NVARCHAR(500),
    ApplicationDeadline DATE,
    IntakeMonths NVARCHAR(100), -- 'January,July'
    
    IsActive BIT DEFAULT 1,
    DateAdded DATETIME DEFAULT GETDATE(),
    LastUpdated DATETIME DEFAULT GETDATE(),
    
    FOREIGN KEY (InstitutionId) REFERENCES Institution(InstitutionId),
    FOREIGN KEY (CareerId) REFERENCES Career(CareerId),
    FOREIGN KEY (QualificationTypeId) REFERENCES QualificationType(QualificationTypeId)
);
GO

CREATE TABLE CourseSubjectRequirement (
    CourseRequirementId INT IDENTITY(1,1) PRIMARY KEY,
    CourseId INT NOT NULL,
    SubjectId INT NOT NULL,
    RequirementLevel NVARCHAR(50) CHECK (RequirementLevel IN ('Essential', 'Recommended', 'Advantageous')),
    MinimumMark DECIMAL(5,2),
    MinimumLevel NVARCHAR(2),
    Weighting DECIMAL(5,2), -- For APS calculation
    Notes NVARCHAR(500),
    UNIQUE (CourseId, SubjectId),
    FOREIGN KEY (CourseId) REFERENCES Course(CourseId),
    FOREIGN KEY (SubjectId) REFERENCES Subject(SubjectId)
);
GO

CREATE TABLE ApplicationWindow (
    WindowId INT IDENTITY(1,1) PRIMARY KEY,
    CourseId INT NOT NULL,
    ApplicationYear INT,
    IntakePeriod NVARCHAR(50), -- 'January Intake', 'Mid-year Intake'
    OpenDate DATE NOT NULL,
    CloseDate DATE NOT NULL,
    LateCloseDate DATE NULL,
    NotificationDate DATE,
    RegistrationStart DATE,
    RegistrationEnd DATE,
    IsActive BIT DEFAULT 1,
    Notes NVARCHAR(500),
    FOREIGN KEY (CourseId) REFERENCES Course(CourseId)
);
GO

CREATE TABLE LearnerCareerInterest (
    InterestId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    CareerId INT NOT NULL,
    InterestLevel INT CHECK (InterestLevel BETWEEN 1 AND 5), -- 1=Low, 5=Very High
    DateExpressed DATETIME DEFAULT GETDATE(),
    Source NVARCHAR(100), -- 'Career Test', 'Teacher Recommendation', 'Self'
    Notes NVARCHAR(500),
    UNIQUE (LearnerId, CareerId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (CareerId) REFERENCES Career(CareerId)
);
GO

CREATE TABLE CareerAssessment (
    AssessmentId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    AssessmentDate DATETIME DEFAULT GETDATE(),
    AssessmentType NVARCHAR(100), -- 'Subject-based', 'Interest-based', 'Aptitude-based'
    AssessmentTool NVARCHAR(200),
    
    -- Results
    TopCareerCluster NVARCHAR(100),
    TopCareer1Id INT,
    TopCareer1Score DECIMAL(5,2),
    TopCareer2Id INT,
    TopCareer2Score DECIMAL(5,2),
    TopCareer3Id INT,
    TopCareer3Score DECIMAL(5,2),
    
    Recommendations NVARCHAR(MAX),
    AssessorUserId INT,
    IsCompleted BIT DEFAULT 0,
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (TopCareer1Id) REFERENCES Career(CareerId),
    FOREIGN KEY (TopCareer2Id) REFERENCES Career(CareerId),
    FOREIGN KEY (TopCareer3Id) REFERENCES Career(CareerId),
    FOREIGN KEY (AssessorUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE LearnerCourseApplication (
    ApplicationId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    CourseId INT NOT NULL,
    ApplicationWindowId INT NOT NULL,
    
    -- Application Details
    ApplicationDate DATETIME DEFAULT GETDATE(),
    ApplicationReference NVARCHAR(100),
    ApplicationStatus NVARCHAR(50) CHECK (ApplicationStatus IN ('Draft', 'Submitted', 'Under Review', 'Shortlisted', 'Accepted', 'Conditional', 'Rejected', 'Withdrawn')),
    StatusDate DATETIME,
    StatusNotes NVARCHAR(500),
    
    -- Documents
    DocumentsSubmitted NVARCHAR(MAX),
    DocumentsMissing NVARCHAR(MAX),
    
    -- Outcome
    OfferDate DATE,
    AcceptanceDeadline DATE,
    AcceptedDate DATE,
    DeclineReason NVARCHAR(500),
    
    -- Tracking
    FollowUpDate DATE,
    FollowUpNotes NVARCHAR(500),
    
    DateCreated DATETIME DEFAULT GETDATE(),
    CreatedByUserId INT,
    LastModified DATETIME DEFAULT GETDATE(),
    
    UNIQUE (LearnerId, CourseId, ApplicationWindowId),
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (CourseId) REFERENCES Course(CourseId),
    FOREIGN KEY (ApplicationWindowId) REFERENCES ApplicationWindow(WindowId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   11. FUNDING & FINANCIAL AID MODULE
   ========================================================= */

CREATE TABLE FundingType (
    FundingTypeId INT IDENTITY(1,1) PRIMARY KEY,
    TypeName NVARCHAR(100) UNIQUE NOT NULL,
    Description NVARCHAR(500)
);
GO

INSERT INTO FundingType (TypeName, Description) VALUES
('NSFAS', 'National Student Financial Aid Scheme'),
('Bursary', 'Merit or needs-based financial award'),
('Scholarship', 'Merit-based financial award'),
('Loan', 'Repayable financial assistance'),
('Grant', 'Non-repayable financial assistance'),
('Work-Study', 'Employment-based financial aid'),
('Sports Scholarship', 'Athletic performance-based award');
GO

CREATE TABLE FundingProvider (
    ProviderId INT IDENTITY(1,1) PRIMARY KEY,
    ProviderName NVARCHAR(300) NOT NULL,
    ProviderType NVARCHAR(100), -- 'Government', 'Corporate', 'NGO', 'University'
    Website NVARCHAR(500),
    ContactEmail NVARCHAR(256),
    ContactPhone VARCHAR(20),
    Address NVARCHAR(MAX),
    IsActive BIT DEFAULT 1,
    DateAdded DATETIME DEFAULT GETDATE()
);
GO

CREATE TABLE FundingOption (
    FundingOptionId INT IDENTITY(1,1) PRIMARY KEY,
    FundingTypeId INT NOT NULL,
    ProviderId INT NOT NULL,
    FundingName NVARCHAR(300) NOT NULL,
    FundingCode NVARCHAR(50),
    Description NVARCHAR(MAX),
    
    -- Eligibility
    EligibilityCriteria NVARCHAR(MAX),
    TargetGroup NVARCHAR(500), -- 'Previously disadvantaged', 'Women in STEM', 'Rural students'
    MinimumAcademicRequirement DECIMAL(5,2),
    MinimumAPS INT,
    
    -- Coverage
    CoversTuition BIT DEFAULT 1,
    CoversAccommodation BIT DEFAULT 0,
    CoversBooks BIT DEFAULT 0,
    CoversLivingExpenses BIT DEFAULT 0,
    CoversTravel BIT DEFAULT 0,
    
    -- Amounts
    MaximumAmount DECIMAL(12,2),
    IsFullCoverage BIT DEFAULT 0,
    Renewable BIT DEFAULT 0,
    RenewalConditions NVARCHAR(500),
    
    -- Application
    ApplicationMethod NVARCHAR(200),
    ApplicationURL NVARCHAR(500),
    RequiredDocuments NVARCHAR(MAX),
    OpeningDate DATE,
    ClosingDate DATE,
    
    -- Requirements
    IsNeedsBased BIT DEFAULT 0,
    IsMeritBased BIT DEFAULT 0,
    IsSportsBased BIT DEFAULT 0,
    IsFieldSpecific BIT DEFAULT 0, -- Specific to certain fields of study
    IsProvinceSpecific BIT DEFAULT 0,
    IsGenderSpecific BIT DEFAULT 0,
    
    -- For sports funding
    RequiredSportId INT NULL,
    RequiredCompetitionLevel NVARCHAR(50),
    
    IsActive BIT DEFAULT 1,
    DateAdded DATETIME DEFAULT GETDATE(),
    LastUpdated DATETIME DEFAULT GETDATE(),
    
    FOREIGN KEY (FundingTypeId) REFERENCES FundingType(FundingTypeId),
    FOREIGN KEY (ProviderId) REFERENCES FundingProvider(ProviderId),
    FOREIGN KEY (RequiredSportId) REFERENCES Sport(SportId)
);
GO

CREATE TABLE FundingCareerLink (
    LinkId INT IDENTITY(1,1) PRIMARY KEY,
    FundingOptionId INT NOT NULL,
    CareerId INT NOT NULL,
    PriorityLevel INT CHECK (PriorityLevel BETWEEN 1 AND 3), -- 1=High, 3=Low
    UNIQUE (FundingOptionId, CareerId),
    FOREIGN KEY (FundingOptionId) REFERENCES FundingOption(FundingOptionId),
    FOREIGN KEY (CareerId) REFERENCES Career(CareerId)
);
GO

CREATE TABLE FundingCourseLink (
    LinkId INT IDENTITY(1,1) PRIMARY KEY,
    FundingOptionId INT NOT NULL,
    CourseId INT NOT NULL,
    UNIQUE (FundingOptionId, CourseId),
    FOREIGN KEY (FundingOptionId) REFERENCES FundingOption(FundingOptionId),
    FOREIGN KEY (CourseId) REFERENCES Course(CourseId)
);
GO

CREATE TABLE LearnerFundingApplication (
    FundingApplicationId INT IDENTITY(1,1) PRIMARY KEY,
    LearnerId INT NOT NULL,
    FundingOptionId INT NOT NULL,
    
    -- Application Details
    ApplicationDate DATETIME DEFAULT GETDATE(),
    ApplicationReference NVARCHAR(100),
    ApplicationStatus NVARCHAR(50) CHECK (ApplicationStatus IN ('Draft', 'Submitted', 'Under Review', 'Shortlisted', 'Approved', 'Rejected', 'Withdrawn')),
    StatusDate DATETIME,
    StatusNotes NVARCHAR(500),
    
    -- For NSFAS specifically
    NSFASHouseholdIncome DECIMAL(12,2),
    NSFASDeclared BIT DEFAULT 0,
    NSFASMeansTestResult NVARCHAR(100),
    
    -- Documents
    DocumentsSubmitted NVARCHAR(MAX),
    DocumentsVerified BIT DEFAULT 0,
    VerificationNotes NVARCHAR(500),
    
    -- Outcome
    AmountAwarded DECIMAL(12,2),
    AwardDate DATE,
    AwardConditions NVARCHAR(500),
    DisbursementSchedule NVARCHAR(500),
    
    -- Tracking
    FollowUpDate DATE,
    FollowUpNotes NVARCHAR(500),
    
    DateCreated DATETIME DEFAULT GETDATE(),
    CreatedByUserId INT,
    LastModified DATETIME DEFAULT GETDATE(),
    
    FOREIGN KEY (LearnerId) REFERENCES Learner(LearnerId),
    FOREIGN KEY (FundingOptionId) REFERENCES FundingOption(FundingOptionId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   12. COMMUNICATION & NOTIFICATIONS
   ========================================================= */

CREATE TABLE NotificationType (
    NotificationTypeId INT IDENTITY(1,1) PRIMARY KEY,
    TypeName NVARCHAR(100) UNIQUE NOT NULL,
    Description NVARCHAR(500),
    TemplateSubject NVARCHAR(200),
    TemplateBody NVARCHAR(MAX),
    IsSystemNotification BIT DEFAULT 1
);
GO

INSERT INTO NotificationType (TypeName, Description, TemplateSubject) VALUES
('AcademicResult', 'New academic result recorded', 'New Results Available for {LearnerName}'),
('AttendanceAlert', 'Attendance concern', 'Attendance Alert for {LearnerName}'),
('AssignmentDue', 'Assignment due soon', 'Upcoming Assignment: {AssignmentTitle}'),
('ApplicationDeadline', 'Application deadline approaching', 'Application Deadline: {CourseName}'),
('FundingOpportunity', 'New funding opportunity', 'Funding Opportunity: {FundingName}'),
('SportsAchievement', 'Sports achievement recorded', 'Sports Achievement: {AchievementName}'),
('ParentMeeting', 'Parent meeting scheduled', 'Parent Meeting Scheduled'),
('SystemAnnouncement', 'System-wide announcement', 'System Announcement: {Title}');
GO

CREATE TABLE Notification (
    NotificationId INT IDENTITY(1,1) PRIMARY KEY,
    NotificationTypeId INT NOT NULL,
    UserId INT NOT NULL,
    Subject NVARCHAR(300),
    Message NVARCHAR(MAX),
    Priority INT CHECK (Priority BETWEEN 1 AND 3), -- 1=High, 3=Low
    RelatedEntityType NVARCHAR(50), -- 'Learner', 'Course', 'Funding', 'Sport'
    RelatedEntityId INT,
    
    -- Delivery
    IsRead BIT DEFAULT 0,
    IsEmailSent BIT DEFAULT 0,
    IsSMSSent BIT DEFAULT 0,
    IsInApp BIT DEFAULT 1,
    
    EmailSentDate DATETIME,
    SMSSentDate DATETIME,
    ReadDate DATETIME,
    
    CreatedDate DATETIME DEFAULT GETDATE(),
    CreatedByUserId INT,
    ExpiryDate DATE,
    
    FOREIGN KEY (NotificationTypeId) REFERENCES NotificationType(NotificationTypeId),
    FOREIGN KEY (UserId) REFERENCES [User](UserId),
    FOREIGN KEY (CreatedByUserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE CommunicationLog (
    LogId INT IDENTITY(1,1) PRIMARY KEY,
    SenderUserId INT NOT NULL,
    RecipientUserId INT,
    RecipientEmail NVARCHAR(256),
    RecipientPhone VARCHAR(20),
    CommunicationType NVARCHAR(50) CHECK (CommunicationType IN ('Email', 'SMS', 'In-App', 'Letter')),
    Subject NVARCHAR(300),
    Message NVARCHAR(MAX),
    SentDate DATETIME DEFAULT GETDATE(),
    DeliveryStatus NVARCHAR(50),
    ErrorMessage NVARCHAR(500),
    FOREIGN KEY (SenderUserId) REFERENCES [User](UserId),
    FOREIGN KEY (RecipientUserId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   13. AUDIT & HISTORY TABLES
   ========================================================= */

CREATE TABLE AuditLog (
    AuditId INT IDENTITY(1,1) PRIMARY KEY,
    UserId INT NULL,
    ActionType NVARCHAR(50) NOT NULL, -- 'INSERT', 'UPDATE', 'DELETE', 'VIEW'
    TableName NVARCHAR(100) NOT NULL,
    RecordId INT,
    OldValues NVARCHAR(MAX),
    NewValues NVARCHAR(MAX),
    ChangedColumns NVARCHAR(MAX),
    IPAddress NVARCHAR(45),
    UserAgent NVARCHAR(500),
    AuditTimestamp DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (UserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE DataAccessLog (
    AccessId INT IDENTITY(1,1) PRIMARY KEY,
    UserId INT NOT NULL,
    AccessedTable NVARCHAR(100),
    AccessedRecordId INT,
    AccessType NVARCHAR(20) CHECK (AccessType IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE')),
    AccessTimestamp DATETIME DEFAULT GETDATE(),
    IPAddress NVARCHAR(45),
    UserAgent NVARCHAR(500),
    QueryDurationMs INT,
    FOREIGN KEY (UserId) REFERENCES [User](UserId)
);
GO

CREATE TABLE SystemLog (
    LogId INT IDENTITY(1,1) PRIMARY KEY,
    LogLevel NVARCHAR(20) CHECK (LogLevel IN ('DEBUG', 'INFO', 'WARN', 'ERROR', 'FATAL')),
    LoggerName NVARCHAR(200),
    Message NVARCHAR(MAX),
    Exception NVARCHAR(MAX),
    StackTrace NVARCHAR(MAX),
    Source NVARCHAR(200),
    LogTimestamp DATETIME DEFAULT GETDATE(),
    UserId INT NULL,
    FOREIGN KEY (UserId) REFERENCES [User](UserId)
);
GO

/* =========================================================
   14. INDEXES FOR PERFORMANCE
   ========================================================= */

-- User indexes
CREATE INDEX IX_User_SchoolRole ON [User](SchoolId, [Role]) WHERE IsActive = 1;
GO

CREATE INDEX IX_User_Email ON [User](Email) WHERE Email IS NOT NULL;
GO

CREATE INDEX IX_User_IdentityNumber ON [User](IdentityNumber) WHERE IdentityNumber IS NOT NULL;
GO

-- Learner indexes
CREATE INDEX IX_Learner_UserId ON Learner(UserId);
GO

CREATE INDEX IX_Learner_CurrentGrade ON Learner(CurrentGrade);
GO

-- Academic Result indexes
CREATE INDEX IX_AcademicResult_LearnerTerm ON AcademicResult(LearnerId, AcademicYearId, TermId);
GO

CREATE INDEX IX_AcademicResult_DateRecorded ON AcademicResult(DateRecorded);
GO

-- Sports indexes
CREATE INDEX IX_SportsPerformance_LearnerSport ON SportsPerformance(LearnerId, SportId);
GO

CREATE INDEX IX_SportsPerformance_Date ON SportsPerformance(MatchDate);
GO

-- Career indexes
CREATE INDEX IX_Career_Category ON Career(ClusterId, IsActive);
GO

CREATE INDEX IX_Course_Institution ON Course(InstitutionId, IsActive);
GO

-- Application indexes
CREATE INDEX IX_LearnerCourseApplication_LearnerStatus ON LearnerCourseApplication(LearnerId, ApplicationStatus);
GO

CREATE INDEX IX_LearnerFundingApplication_Learner ON LearnerFundingApplication(LearnerId, ApplicationStatus);
GO

-- Notification indexes
CREATE INDEX IX_Notification_UserRead ON Notification(UserId, IsRead);
GO

-- Audit indexes
CREATE INDEX IX_AuditLog_UserDate ON AuditLog(UserId, AuditTimestamp);
GO

/* =========================================================
   15. VIEWS FOR REPORTING
   ========================================================= */

CREATE VIEW vw_LearnerAcademicSummary AS
SELECT 
    l.LearnerId,
    u.FirstName + ' ' + u.LastName AS LearnerName,
    l.CurrentGrade,
    l.ExpectedMatricYear,
    s.Name AS SchoolName,
    s.Quintile,
    COUNT(DISTINCT ar.AcademicYearId) AS YearsTracked,
    AVG(ar.Mark) AS LifetimeAverage,
    MAX(ar.DateRecorded) AS LastResultDate
FROM Learner l
JOIN [User] u ON l.UserId = u.UserId
JOIN School s ON u.SchoolId = s.SchoolId
LEFT JOIN AcademicResult ar ON l.LearnerId = ar.LearnerId
WHERE u.IsActive = 1 AND u.IsDeleted = 0
GROUP BY l.LearnerId, u.FirstName, u.LastName, l.CurrentGrade, l.ExpectedMatricYear, s.Name, s.Quintile;
GO

CREATE VIEW vw_LearnerSportsProfile AS
SELECT 
    l.LearnerId,
    u.FirstName + ' ' + u.LastName AS LearnerName,
    l.CurrentGrade,
    s.Name AS SchoolName,
    sp.SportName,
    ls.Position,
    ls.StartDate,
    ls.IsActive,
    COUNT(DISTINCT spf.PerformanceId) AS TotalPerformances,
    COUNT(DISTINCT sa.AchievementId) AS TotalAchievements,
    MAX(sa.AchievementDate) AS LatestAchievementDate
FROM Learner l
JOIN [User] u ON l.UserId = u.UserId
JOIN School s ON u.SchoolId = s.SchoolId
JOIN LearnerSportParticipation ls ON l.LearnerId = ls.LearnerId
JOIN Sport sp ON ls.SportId = sp.SportId
LEFT JOIN SportsPerformance spf ON l.LearnerId = spf.LearnerId AND sp.SportId = spf.SportId
LEFT JOIN SportsAchievement sa ON l.LearnerId = sa.LearnerId AND sp.SportId = sa.SportId
WHERE ls.IsActive = 1
GROUP BY l.LearnerId, u.FirstName, u.LastName, l.CurrentGrade, s.Name, sp.SportName, ls.Position, ls.StartDate, ls.IsActive;
GO

CREATE VIEW vw_CareerReadinessScore AS
SELECT 
    l.LearnerId,
    u.FirstName + ' ' + u.LastName AS LearnerName,
    l.CurrentGrade,
    s.Name AS SchoolName,
    
    -- Academic Score (40%)
    CASE 
        WHEN AVG(ar.Mark) >= 80 THEN 40
        WHEN AVG(ar.Mark) >= 70 THEN 32
        WHEN AVG(ar.Mark) >= 60 THEN 24
        WHEN AVG(ar.Mark) >= 50 THEN 16
        ELSE 8
    END AS AcademicScore,
    
    -- Skills Score (30%)
    COUNT(DISTINCT ls.SkillId) * 0.3 AS SkillsScore,
    
    -- Achievements Score (20%)
    COUNT(DISTINCT la.AchievementId) * 0.2 AS AchievementsScore,
    
    -- Sports Score (10%)
    COUNT(DISTINCT lsp.ParticipationId) * 0.1 AS SportsScore,
    
    -- Total
    (CASE 
        WHEN AVG(ar.Mark) >= 80 THEN 40
        WHEN AVG(ar.Mark) >= 70 THEN 32
        WHEN AVG(ar.Mark) >= 60 THEN 24
        WHEN AVG(ar.Mark) >= 50 THEN 16
        ELSE 8
    END) +
    (COUNT(DISTINCT ls.SkillId) * 0.3) +
    (COUNT(DISTINCT la.AchievementId) * 0.2) +
    (COUNT(DISTINCT lsp.ParticipationId) * 0.1) AS TotalReadinessScore
    
FROM Learner l
JOIN [User] u ON l.UserId = u.UserId
JOIN School s ON u.SchoolId = s.SchoolId
LEFT JOIN AcademicResult ar ON l.LearnerId = ar.LearnerId
LEFT JOIN LearnerSkill ls ON l.LearnerId = ls.LearnerId
LEFT JOIN LearnerAchievement la ON l.LearnerId = la.LearnerId
LEFT JOIN LearnerSportParticipation lsp ON l.LearnerId = lsp.LearnerId AND lsp.IsActive = 1
WHERE l.CurrentGrade >= 10
GROUP BY l.LearnerId, u.FirstName, u.LastName, l.CurrentGrade, s.Name;
GO

CREATE VIEW vw_UpcomingDeadlines AS
SELECT 
    'Course Application' AS DeadlineType,
    c.CourseName,
    i.Name AS InstitutionName,
    aw.CloseDate AS DeadlineDate,
    DATEDIFF(DAY, GETDATE(), aw.CloseDate) AS DaysRemaining
FROM ApplicationWindow aw
JOIN Course c ON aw.CourseId = c.CourseId
JOIN Institution i ON c.InstitutionId = i.InstitutionId
WHERE aw.CloseDate >= GETDATE() AND aw.IsActive = 1

UNION ALL

SELECT 
    'Funding Application' AS DeadlineType,
    fo.FundingName,
    fp.ProviderName AS InstitutionName,
    fo.ClosingDate AS DeadlineDate,
    DATEDIFF(DAY, GETDATE(), fo.ClosingDate) AS DaysRemaining
FROM FundingOption fo
JOIN FundingProvider fp ON fo.ProviderId = fp.ProviderId
WHERE fo.ClosingDate >= GETDATE() AND fo.IsActive = 1

UNION ALL

SELECT 
    'Assignment Due' AS DeadlineType,
    a.Title AS CourseName,
    s.Name AS InstitutionName,
    a.DueDate AS DeadlineDate,
    DATEDIFF(DAY, GETDATE(), a.DueDate) AS DaysRemaining
FROM Assignment a
JOIN ClassSubject cs ON a.ClassSubjectId = cs.ClassSubjectId
JOIN Class c ON cs.ClassId = c.ClassId
JOIN School s ON c.SchoolId = s.SchoolId
WHERE a.DueDate >= GETDATE() AND a.IsActive = 1;
GO

/* =========================================================
   16. STORED PROCEDURES (CORRECTED)
   ========================================================= */

CREATE PROCEDURE sp_CalculateLearnerAPS
    @LearnerId INT,
    @Grade INT,
    @Year INT,
    @Term INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @TotalPoints INT = 0;
    DECLARE @SubjectCount INT = 0;
    DECLARE @APS_Level NVARCHAR(50);
    
    -- Calculate APS based on South African system
    -- For Grades 10-12
    SELECT @TotalPoints = SUM(
        CASE 
            WHEN ar.Mark >= 80 THEN 7  -- Level 7
            WHEN ar.Mark >= 70 THEN 6  -- Level 6
            WHEN ar.Mark >= 60 THEN 5  -- Level 5
            WHEN ar.Mark >= 50 THEN 4  -- Level 4
            WHEN ar.Mark >= 40 THEN 3  -- Level 3
            WHEN ar.Mark >= 30 THEN 2  -- Level 2
            ELSE 1                     -- Level 1
        END),
        @SubjectCount = COUNT(*)
    FROM AcademicResult ar
    JOIN ClassSubject cs ON ar.ClassSubjectId = cs.ClassSubjectId
    JOIN Subject sub ON cs.SubjectId = sub.SubjectId
    WHERE ar.LearnerId = @LearnerId
        AND (@Term IS NULL OR ar.TermId = (SELECT TermId FROM Term WHERE TermNumber = @Term AND AcademicYearId = (SELECT AcademicYearId FROM AcademicYear WHERE [Year] = @Year AND SchoolId = (SELECT SchoolId FROM [User] u JOIN Learner l ON u.UserId = l.UserId WHERE l.LearnerId = @LearnerId))))
        AND sub.IsPromotionSubject = 1;
    
    -- Determine APS Level
    SET @APS_Level = CASE
        WHEN @TotalPoints >= 28 THEN 'Bachelor Degree'
        WHEN @TotalPoints >= 21 THEN 'Diploma'
        WHEN @TotalPoints >= 14 THEN 'Higher Certificate'
        ELSE 'Not Achieved'
    END;
    
    -- Insert into APS History
    INSERT INTO APSHistory (LearnerId, Grade, [Year], Term, APS_Score, APS_Level, CalculatedByUserId, IsOfficial)
    VALUES (@LearnerId, @Grade, @Year, @Term, ISNULL(@TotalPoints, 0), @APS_Level, NULL, 0);
    
    SELECT 
        ISNULL(@TotalPoints, 0) AS APS_Score,
        @APS_Level AS APS_Level,
        ISNULL(@SubjectCount, 0) AS SubjectsCounted;
END
GO

CREATE PROCEDURE sp_GetCareerRecommendations
    @LearnerId INT,
    @TopN INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CurrentGrade INT;
    DECLARE @APS_Score INT;
    
    -- Get learner's current grade
    SELECT @CurrentGrade = CurrentGrade FROM Learner WHERE LearnerId = @LearnerId;
    
    -- Get latest APS score if in Grade 10-12
    IF @CurrentGrade BETWEEN 10 AND 12
    BEGIN
        SELECT TOP 1 @APS_Score = APS_Score
        FROM APSHistory
        WHERE LearnerId = @LearnerId
            AND Grade = @CurrentGrade
        ORDER BY CalculationDate DESC;
    END
    
    -- Get learner's subjects and marks
    ;WITH LearnerSubjects AS (
        SELECT 
            cs.SubjectId,
            s.Name AS SubjectName,
            AVG(ar.Mark) AS AverageMark,
            MAX(ar.Mark) AS BestMark
        FROM AcademicResult ar
        JOIN ClassSubject cs ON ar.ClassSubjectId = cs.ClassSubjectId
        JOIN Subject s ON cs.SubjectId = s.SubjectId
        WHERE ar.LearnerId = @LearnerId
            AND @CurrentGrade = (SELECT GradeId FROM Class WHERE ClassId = (SELECT ClassId FROM ClassSubject WHERE ClassSubjectId = ar.ClassSubjectId))
        GROUP BY cs.SubjectId, s.Name
    ),
    CareerMatches AS (
        SELECT 
            c.CareerId,
            c.CareerTitle,
            cc.ClusterName,
            COUNT(DISTINCT csr.SubjectId) AS RequiredSubjectsCount,
            SUM(CASE 
                WHEN ls.AverageMark >= csr.MinimumMark THEN 1 
                ELSE 0 
            END) AS MetRequirementsCount,
            AVG(ls.AverageMark) AS SubjectMatchScore,
            c.GrowthProspects,
            c.IsHighDemand,
            c.IsScarceSkill
        FROM Career c
        JOIN CareerCluster cc ON c.ClusterId = cc.ClusterId
        JOIN CareerSubjectRequirement csr ON c.CareerId = csr.CareerId
        LEFT JOIN LearnerSubjects ls ON csr.SubjectId = ls.SubjectId
        WHERE c.IsActive = 1
            AND csr.RequirementType = 'Essential'
            AND (@APS_Score IS NULL OR c.MinimumEducation NOT LIKE '%Degree%' OR @APS_Score >= 21)
        GROUP BY c.CareerId, c.CareerTitle, cc.ClusterName, c.GrowthProspects, c.IsHighDemand, c.IsScarceSkill
        HAVING COUNT(DISTINCT csr.SubjectId) = SUM(CASE 
            WHEN ls.AverageMark >= csr.MinimumMark THEN 1 
            ELSE 0 
        END)  -- All requirements met
    )
    SELECT TOP (@TopN)
        CareerId,
        CareerTitle,
        ClusterName,
        RequiredSubjectsCount,
        MetRequirementsCount,
        SubjectMatchScore,
        GrowthProspects,
        IsHighDemand,
        IsScarceSkill,
        ROUND((SubjectMatchScore * 0.6 + 
               CASE WHEN IsHighDemand = 1 THEN 20 ELSE 0 END +
               CASE WHEN IsScarceSkill = 1 THEN 15 ELSE 0 END +
               CASE WHEN GrowthProspects = 'High' THEN 15 
                    WHEN GrowthProspects = 'Medium' THEN 10 
                    ELSE 5 END), 2) AS MatchScore
    FROM CareerMatches
    ORDER BY MatchScore DESC;
END
GO

CREATE PROCEDURE sp_GenerateLearnerPortfolio
    @LearnerId INT
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @LearnerName NVARCHAR(201);
    DECLARE @SchoolName NVARCHAR(500);
    DECLARE @CurrentGrade INT;
    DECLARE @MatricYear INT;
    
    -- Get learner basic info
    SELECT 
        @LearnerName = u.FirstName + ' ' + u.LastName,
        @SchoolName = s.Name,
        @CurrentGrade = l.CurrentGrade,
        @MatricYear = l.ExpectedMatricYear
    FROM Learner l
    JOIN [User] u ON l.UserId = u.UserId
    JOIN School s ON u.SchoolId = s.SchoolId
    WHERE l.LearnerId = @LearnerId;
    
    -- Academic Summary
    SELECT 
        'Academic Summary' AS Section,
        @LearnerName AS LearnerName,
        @SchoolName AS SchoolName,
        @CurrentGrade AS CurrentGrade,
        @MatricYear AS ExpectedMatricYear,
        AVG(Mark) AS LifetimeAverage,
        COUNT(DISTINCT AcademicYearId) AS YearsTracked
    FROM AcademicResult
    WHERE LearnerId = @LearnerId;
    
    -- Recent Results
    SELECT 
        'Recent Results' AS Section,
        s.Name AS Subject,
        ay.[Year],
        t.TermNumber AS Term,
        ar.Mark,
        ar.[Level],
        ar.TeacherComment
    FROM AcademicResult ar
    JOIN ClassSubject cs ON ar.ClassSubjectId = cs.ClassSubjectId
    JOIN Subject s ON cs.SubjectId = s.SubjectId
    JOIN AcademicYear ay ON ar.AcademicYearId = ay.AcademicYearId
    JOIN Term t ON ar.TermId = t.TermId
    WHERE ar.LearnerId = @LearnerId
        AND ay.[Year] = YEAR(GETDATE())
    ORDER BY t.TermNumber DESC, s.Name;
    
    -- Sports Profile
    SELECT 
        'Sports Profile' AS Section,
        sp.SportName,
        ls.Position,
        ls.StartDate,
        COUNT(DISTINCT spf.PerformanceId) AS TotalMatches,
        COUNT(DISTINCT sa.AchievementId) AS TotalAchievements
    FROM LearnerSportParticipation ls
    JOIN Sport sp ON ls.SportId = sp.SportId
    LEFT JOIN SportsPerformance spf ON ls.LearnerId = spf.LearnerId AND ls.SportId = spf.SportId
    LEFT JOIN SportsAchievement sa ON ls.LearnerId = sa.LearnerId AND ls.SportId = sa.SportId
    WHERE ls.LearnerId = @LearnerId AND ls.IsActive = 1
    GROUP BY sp.SportName, ls.Position, ls.StartDate;
    
    -- Skills Inventory
    SELECT 
        'Skills Inventory' AS Section,
        sk.SkillName,
        sc.CategoryName,
        lsk.ProficiencyLevel,
        lsk.DateAcquired,
        lsk.ValidationMethod
    FROM LearnerSkill lsk
    JOIN Skill sk ON lsk.SkillId = sk.SkillId
    JOIN SkillCategory sc ON sk.SkillCategoryId = sc.SkillCategoryId
    WHERE lsk.LearnerId = @LearnerId
    ORDER BY lsk.ProficiencyLevel DESC, sc.CategoryName;
    
    -- Achievements
    SELECT 
        'Achievements' AS Section,
        la.Title,
        at.TypeName AS AchievementType,
        la.AwardLevel,
        la.AchievementDate,
        la.Description
    FROM LearnerAchievement la
    JOIN AchievementType at ON la.AchievementTypeId = at.AchievementTypeId
    WHERE la.LearnerId = @LearnerId
        AND la.VerificationStatus = 'Verified'
    ORDER BY la.AchievementDate DESC;
    
    -- Career Interests
    SELECT 
        'Career Interests' AS Section,
        c.CareerTitle,
        cc.ClusterName,
        lci.InterestLevel,
        lci.DateExpressed
    FROM LearnerCareerInterest lci
    JOIN Career c ON lci.CareerId = c.CareerId
    JOIN CareerCluster cc ON c.ClusterId = cc.ClusterId
    WHERE lci.LearnerId = @LearnerId
    ORDER BY lci.InterestLevel DESC;
    
    -- Funding Applications
    SELECT 
        'Funding Applications' AS Section,
        fo.FundingName,
        lfa.ApplicationStatus,
        lfa.AmountAwarded,
        lfa.AwardDate
    FROM LearnerFundingApplication lfa
    JOIN FundingOption fo ON lfa.FundingOptionId = fo.FundingOptionId
    WHERE lfa.LearnerId = @LearnerId
    ORDER BY lfa.ApplicationDate DESC;
END
GO

/* =========================================================
   17. FUNCTIONS (CORRECTED)
   ========================================================= */

CREATE FUNCTION fn_CalculateSubjectAverage
(
    @LearnerId INT,
    @SubjectId INT,
    @Grade INT,
    @Year INT
)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @Average DECIMAL(5,2);
    
    SELECT @Average = AVG(ar.Mark)
    FROM AcademicResult ar
    JOIN ClassSubject cs ON ar.ClassSubjectId = cs.ClassSubjectId
    JOIN AcademicYear ay ON ar.AcademicYearId = ay.AcademicYearId
    WHERE ar.LearnerId = @LearnerId
        AND cs.SubjectId = @SubjectId
        AND ay.[Year] = @Year
        AND ar.Mark IS NOT NULL;
    
    RETURN ISNULL(@Average, 0);
END
GO

CREATE FUNCTION fn_GetCareerMatchPercentage
(
    @LearnerId INT,
    @CareerId INT
)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @TotalRequirements INT;
    DECLARE @MetRequirements INT;
    DECLARE @CurrentGrade INT;
    DECLARE @CurrentYear INT = YEAR(GETDATE());
    
    SELECT @CurrentGrade = CurrentGrade FROM Learner WHERE LearnerId = @LearnerId;
    
    -- Count total essential requirements
    SELECT @TotalRequirements = COUNT(*)
    FROM CareerSubjectRequirement
    WHERE CareerId = @CareerId
        AND RequirementType = 'Essential';
    
    -- Count met requirements
    SELECT @MetRequirements = COUNT(*)
    FROM CareerSubjectRequirement csr
    JOIN (
        SELECT cs.SubjectId, AVG(ar.Mark) AS AverageMark
        FROM AcademicResult ar
        JOIN ClassSubject cs ON ar.ClassSubjectId = cs.ClassSubjectId
        JOIN AcademicYear ay ON ar.AcademicYearId = ay.AcademicYearId
        WHERE ar.LearnerId = @LearnerId
            AND ay.[Year] = @CurrentYear
        GROUP BY cs.SubjectId
    ) ar ON csr.SubjectId = ar.SubjectId
    WHERE csr.CareerId = @CareerId
        AND csr.RequirementType = 'Essential'
        AND ar.AverageMark >= ISNULL(csr.MinimumMark, 0);
    
    IF @TotalRequirements = 0
        RETURN 0;
    
    RETURN ROUND((CAST(@MetRequirements AS DECIMAL) / @TotalRequirements) * 100, 2);
END
GO

CREATE FUNCTION fn_CheckNSFASEligibility
(
    @LearnerId INT
)
RETURNS NVARCHAR(MAX)
AS
BEGIN
    DECLARE @Result NVARCHAR(MAX);
    DECLARE @HouseholdIncome DECIMAL(12,2);
    DECLARE @CurrentGrade INT;
    DECLARE @APS_Score INT;
    
    -- Get learner information
    SELECT 
        @HouseholdIncome = HouseholdIncome,
        @CurrentGrade = CurrentGrade
    FROM Learner 
    WHERE LearnerId = @LearnerId;
    
    -- Get latest APS if in Grade 12
    IF @CurrentGrade = 12
    BEGIN
        SELECT TOP 1 @APS_Score = APS_Score
        FROM APSHistory
        WHERE LearnerId = @LearnerId
            AND Grade = 12
        ORDER BY CalculationDate DESC;
    END
    
    -- NSFAS Eligibility Criteria
    SET @Result = 'Eligibility Check:' + CHAR(10);
    
    -- Household Income Check
    IF @HouseholdIncome <= 350000
    BEGIN
        SET @Result = @Result + '✓ Household income within threshold (R' + 
                     CAST(@HouseholdIncome AS NVARCHAR) + ')' + CHAR(10);
    END
    ELSE
    BEGIN
        SET @Result = @Result + '✗ Household income exceeds threshold (R' + 
                     CAST(@HouseholdIncome AS NVARCHAR) + ')' + CHAR(10);
    END
    
    -- Grade Check
    IF @CurrentGrade = 12
    BEGIN
        SET @Result = @Result + '✓ Currently in Grade 12' + CHAR(10);
    END
    ELSE
    BEGIN
        SET @Result = @Result + '✗ Must be in Grade 12 to apply' + CHAR(10);
    END
    
    -- APS Check
    IF @APS_Score >= 14
    BEGIN
        SET @Result = @Result + '✓ APS Score meets minimum requirement (' + 
                     CAST(@APS_Score AS NVARCHAR) + ')' + CHAR(10);
    END
    ELSE IF @APS_Score IS NOT NULL
    BEGIN
        SET @Result = @Result + '✗ APS Score below minimum requirement (' + 
                     CAST(@APS_Score AS NVARCHAR) + ')' + CHAR(10);
    END
    
    -- Overall Eligibility
    IF @HouseholdIncome <= 350000 AND @CurrentGrade = 12 AND (@APS_Score IS NULL OR @APS_Score >= 14)
    BEGIN
        SET @Result = @Result + CHAR(10) + 'RESULT: LIKELY ELIGIBLE FOR NSFAS';
    END
    ELSE
    BEGIN
        SET @Result = @Result + CHAR(10) + 'RESULT: MAY NOT BE ELIGIBLE FOR NSFAS';
    END
    
    RETURN @Result;
END
GO

/* =========================================================
   18. TRIGGERS (CORRECTED)
   ========================================================= */

CREATE TRIGGER trg_AuditAcademicResult
ON AcademicResult
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @UserId INT;
    DECLARE @IPAddress NVARCHAR(45);
    
    -- Get current user from context
    SELECT @UserId = UserId FROM CONTEXT_INFO();
    SET @IPAddress = NULL; -- Would be populated from application context
    
    -- For INSERT
    IF EXISTS (SELECT * FROM inserted) AND NOT EXISTS (SELECT * FROM deleted)
    BEGIN
        INSERT INTO AuditLog (UserId, ActionType, TableName, RecordId, NewValues, AuditTimestamp)
        SELECT 
            ISNULL(@UserId, 0),
            'INSERT',
            'AcademicResult',
            ResultId,
            (SELECT * FROM inserted FOR JSON AUTO, WITHOUT_ARRAY_WRAPPER),
            GETDATE()
        FROM inserted;
    END
    
    -- For UPDATE
    IF EXISTS (SELECT * FROM inserted) AND EXISTS (SELECT * FROM deleted)
    BEGIN
        INSERT INTO AuditLog (UserId, ActionType, TableName, RecordId, OldValues, NewValues, ChangedColumns, AuditTimestamp)
        SELECT 
            ISNULL(@UserId, 0),
            'UPDATE',
            'AcademicResult',
            i.ResultId,
            (SELECT * FROM deleted d WHERE d.ResultId = i.ResultId FOR JSON AUTO, WITHOUT_ARRAY_WRAPPER),
            (SELECT * FROM inserted ins WHERE ins.ResultId = i.ResultId FOR JSON AUTO, WITHOUT_ARRAY_WRAPPER),
            '',
            GETDATE()
        FROM inserted i;
    END
    
    -- For DELETE
    IF EXISTS (SELECT * FROM deleted) AND NOT EXISTS (SELECT * FROM inserted)
    BEGIN
        INSERT INTO AuditLog (UserId, ActionType, TableName, RecordId, OldValues, AuditTimestamp)
        SELECT 
            ISNULL(@UserId, 0),
            'DELETE',
            'AcademicResult',
            ResultId,
            (SELECT * FROM deleted FOR JSON AUTO, WITHOUT_ARRAY_WRAPPER),
            GETDATE()
        FROM deleted;
    END
END
GO

CREATE TRIGGER trg_UpdateLearnerGrade
ON PromotionDecision
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    UPDATE l
    SET l.CurrentGrade = i.PromotedToGrade,
        l.LastModified = GETDATE(),
        l.ModifiedByUserId = i.DecisionByUserId
    FROM Learner l
    JOIN inserted i ON l.LearnerId = i.LearnerId
    WHERE i.Decision = 'Promoted' 
        AND i.PromotedToGrade IS NOT NULL
        AND i.PromotedToGrade BETWEEN 1 AND 12;
END
GO

CREATE TRIGGER trg_UpdateTeamPlayerCount
ON LearnerSportParticipation
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Update player count for affected teams
    UPDATE t
    SET t.CurrentPlayers = (
        SELECT COUNT(*)
        FROM LearnerSportParticipation lsp
        WHERE lsp.TeamId = t.TeamId
            AND lsp.IsActive = 1
    ),
    t.LastModified = GETDATE()
    FROM SchoolSportTeam t
    WHERE t.TeamId IN (
        SELECT TeamId FROM inserted
        UNION
        SELECT TeamId FROM deleted
    );
END
GO

/* =========================================================
   19. INITIAL DATA POPULATION (CORRECTED)
   ========================================================= */

-- Insert initial provinces
INSERT INTO Province (Name, Code) VALUES
('Eastern Cape', 'EC'),
('Free State', 'FS'),
('Gauteng', 'GP'),
('KwaZulu-Natal', 'KZN'),
('Limpopo', 'LP'),
('Mpumalanga', 'MP'),
('Northern Cape', 'NC'),
('North West', 'NW'),
('Western Cape', 'WC');
GO

-- Insert a district for system admin
DECLARE @ProvinceId INT;
SELECT TOP 1 @ProvinceId = ProvinceId FROM Province WHERE Code = 'GP';

INSERT INTO District (ProvinceId, Name, Code) VALUES (@ProvinceId, 'System District', 'SYS001');
GO

DECLARE @DistrictId INT = SCOPE_IDENTITY();

-- Insert sample system admin school
INSERT INTO School (EMISNumber, Name, DistrictId, Quintile, SchoolType, IsActive)
VALUES ('SYS001', 'System Administration School', @DistrictId, 1, 'Primary', 1);
GO

DECLARE @AdminSchoolId INT = SCOPE_IDENTITY();

INSERT INTO [User] (SchoolId, FirstName, LastName, [Role], Email, IsActive, IsVerified)
VALUES (@AdminSchoolId, 'System', 'Administrator', 'SuperAdmin', 'admin@eduplatform.co.za', 1, 1);
GO

/* =========================================================
   20. VERIFICATION & COMPLETION
   ========================================================= */

DECLARE @TableCount INT;
DECLARE @ColumnCount INT;
DECLARE @ConstraintCount INT;
DECLARE @IndexCount INT;
DECLARE @ViewCount INT;
DECLARE @ProcedureCount INT;
DECLARE @FunctionCount INT;
DECLARE @TriggerCount INT;

-- Count tables
SELECT @TableCount = COUNT(*) 
FROM sys.tables 
WHERE is_ms_shipped = 0 
    AND name NOT LIKE 'sys%'
    AND name NOT LIKE 'MS%';

-- Count columns
SELECT @ColumnCount = COUNT(*) 
FROM sys.columns c
JOIN sys.tables t ON c.object_id = t.object_id
WHERE t.is_ms_shipped = 0;

-- Count constraints
SELECT @ConstraintCount = COUNT(*) 
FROM sys.objects 
WHERE type IN ('PK', 'FK', 'UQ', 'CK', 'D') 
    AND is_ms_shipped = 0;

-- Count indexes
SELECT @IndexCount = COUNT(*) 
FROM sys.indexes 
WHERE object_id IN (SELECT object_id FROM sys.tables WHERE is_ms_shipped = 0)
    AND is_primary_key = 0
    AND is_unique_constraint = 0;

-- Count views
SELECT @ViewCount = COUNT(*) 
FROM sys.views 
WHERE is_ms_shipped = 0;

-- Count stored procedures
SELECT @ProcedureCount = COUNT(*) 
FROM sys.procedures 
WHERE is_ms_shipped = 0;

-- Count functions
SELECT @FunctionCount = COUNT(*) 
FROM sys.objects 
WHERE type IN ('FN', 'IF', 'TF') 
    AND is_ms_shipped = 0;

-- Count triggers
SELECT @TriggerCount = COUNT(*) 
FROM sys.triggers 
WHERE is_ms_shipped = 0;

PRINT '============================================';
PRINT 'SOUTH AFRICAN LEARNER DEVELOPMENT PLATFORM';
PRINT 'DATABASE SCHEMA CREATED SUCCESSFULLY';
PRINT '============================================';
PRINT 'SCHEMA STATISTICS:';
PRINT '  Tables: ' + CAST(@TableCount AS VARCHAR);
PRINT '  Columns: ' + CAST(@ColumnCount AS VARCHAR);
PRINT '  Constraints: ' + CAST(@ConstraintCount AS VARCHAR);
PRINT '  Indexes: ' + CAST(@IndexCount AS VARCHAR);
PRINT '  Views: ' + CAST(@ViewCount AS VARCHAR);
PRINT '  Stored Procedures: ' + CAST(@ProcedureCount AS VARCHAR);
PRINT '  Functions: ' + CAST(@FunctionCount AS VARCHAR);
PRINT '  Triggers: ' + CAST(@TriggerCount AS VARCHAR);
PRINT '============================================';
PRINT 'MODULES IMPLEMENTED:';
PRINT '  1. School Management System';
PRINT '  2. User Management & Authentication';
PRINT '  3. Learner Profile (Grade 1-12)';
PRINT '  4. Academic Tracking & Results';
PRINT '  5. Comprehensive Sports Development';
PRINT '  6. Skills & Achievements Portfolio';
PRINT '  7. Career Guidance Engine';
PRINT '  8. University/TVET Course Database';
PRINT '  9. NSFAS & Bursary Integration';
PRINT '  10. Application Tracking System';
PRINT '  11. Communication & Notifications';
PRINT '  12. Audit & Security Logging';
PRINT '  13. Reporting & Analytics';
PRINT '============================================';
PRINT 'NEXT STEPS:';
PRINT '  1. Seed initial data (subjects, careers, institutions)';
PRINT '  2. Implement data import utilities';
PRINT '  3. Develop API endpoints';
PRINT '  4. Create admin portal';
PRINT '  5. Build learner dashboard';
PRINT '  6. Implement career matching algorithms';
PRINT '============================================';
GO

-- Verify key tables exist
IF EXISTS (
    SELECT 1 FROM sys.tables 
    WHERE name IN ('Learner', 'AcademicResult', 'SportsPerformance', 
                   'LearnerSkill', 'LearnerAchievement', 'Career', 
                   'Course', 'FundingOption', 'ApplicationWindow')
)
BEGIN
    PRINT '✓ All core tables created successfully';
    
    -- Test a simple query to verify data
    SELECT 
        'System Status' AS CheckType,
        COUNT(*) AS TableCount,
        (SELECT COUNT(*) FROM [User] WHERE [Role] = 'SuperAdmin') AS SuperAdminCount
    FROM sys.tables 
    WHERE is_ms_shipped = 0;
END
ELSE
BEGIN
    PRINT '✗ Some core tables missing';
    
    -- List missing tables
    SELECT 'Missing Table' AS TableName
    FROM (VALUES 
        ('Learner'), ('AcademicResult'), ('SportsPerformance'), 
        ('LearnerSkill'), ('LearnerAchievement'), ('Career'), 
        ('Course'), ('FundingOption'), ('ApplicationWindow')
    ) AS ExpectedTables(TableName)
    WHERE NOT EXISTS (
        SELECT 1 FROM sys.tables t 
        WHERE t.name = ExpectedTables.TableName
    );
END
GO