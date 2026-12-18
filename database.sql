-- ACADERIX — Consolidated Code Collection
-- Compiled from the saved Phase 1–4 project files.
-- Phase 4 contains eight complete stored-program listings, extracted below.
-- Phase 2 report references Acaderix_Phase2_MySQL.sql, but that companion .sql file
-- was not present among the accessible project files. The report contains only a
-- partial DDL excerpt, so it is not presented here as a complete executable script.
-- Phase 3 report similarly references Acaderix_Phase3_MySQL.sql, but that companion
-- .sql file was not present among the accessible project files. Only verification
-- commands are listed in the report. Phase 1 is a React/Vite presentation, not source code.
-- No React source files were included in the saved Phase 1 presentation.

-- PHASE 1 — Frontend technology references (not executable source)
-- React, Vite, JavaScript/JSX, CSS, localStorage; useState, useEffect, map(),
-- controlled inputs, children prop, App.jsx hash navigation.

-- PHASE 2 — DDL fragment printed in report (incomplete; not executable as a full schema)
-- CREATE DATABASE IF NOT EXISTS AcaderixDB;
-- USE AcaderixDB;
-- The report's CREATE TABLE Enrollment excerpt is truncated in the PDF.

-- PHASE 3 — Verification commands printed in report
-- SHOW TABLES;
-- DESCRIBE Student;
-- SELECT * FROM Student;


-- Program 1 – Cursor: Student Learning Progress Report
USE Acaderix_Phase3;
  DROP PROCEDURE IF EXISTS sp_student_learning_progress_report;
  DELIMITER $$

  CREATE PROCEDURE sp_student_learning_progress_report()
  BEGIN
      DECLARE v_done INT DEFAULT 0;
      DECLARE v_student_id INT;
      DECLARE v_first_name VARCHAR(60);
      DECLARE v_last_name VARCHAR(60);
      DECLARE v_progress_count INT DEFAULT 0;
      DECLARE v_average DECIMAL(5,2) DEFAULT 0.00;

       DECLARE cur_students CURSOR FOR
           SELECT Student_ID, First_Name, Last_Name
           FROM Student
           ORDER BY Student_ID;

       DECLARE CONTINUE HANDLER FOR NOT FOUND
           SET v_done = 1;

       CREATE TEMPORARY TABLE IF NOT EXISTS tmp_student_progress_report (
           Student_ID INT,
           Student_Name VARCHAR(125),
           Progress_Records INT,
           Average_Completion DECIMAL(5,2)
       );

       DELETE FROM tmp_student_progress_report;
       OPEN cur_students;

       student_loop: LOOP
           FETCH cur_students INTO v_student_id, v_first_name, v_last_name;

           IF v_done = 1 THEN
               LEAVE student_loop;
           END IF;

           SELECT COUNT(*), COALESCE(AVG(Completion_Percentage), 0.00)
           INTO v_progress_count, v_average
           FROM Progress
           WHERE Student_ID = v_student_id;

           INSERT INTO tmp_student_progress_report
           VALUES (
               v_student_id,
               CONCAT(v_first_name, ' ', v_last_name),
               v_progress_count,
               v_average
           );
       END LOOP;

       CLOSE cur_students;

      SELECT Student_ID, Student_Name, Progress_Records, Average_Completion
      FROM tmp_student_progress_report
      ORDER BY Student_ID;
  END$$

  DELIMITER ;


-- Program 2 – Cursor: Course and Revision Summary
USE Acaderix_Phase3;
  DROP PROCEDURE IF EXISTS sp_course_revision_summary;
  DELIMITER $$

  CREATE PROCEDURE sp_course_revision_summary()
  BEGIN
      DECLARE v_done INT DEFAULT 0;
      DECLARE v_course_id INT;
      DECLARE v_course_name VARCHAR(120);
      DECLARE v_topic_count INT DEFAULT 0;
      DECLARE v_set_count INT DEFAULT 0;
      DECLARE v_item_count INT DEFAULT 0;
      DECLARE v_enrollment_count INT DEFAULT 0;

       DECLARE cur_courses CURSOR FOR
           SELECT Course_ID, Course_Name
           FROM Course
           ORDER BY Course_ID;

       DECLARE CONTINUE HANDLER FOR NOT FOUND
           SET v_done = 1;

       CREATE TEMPORARY TABLE IF NOT EXISTS tmp_course_revision_summary (
           Course_ID INT,
           Course_Name VARCHAR(120),
           Total_Topics INT,
           Revision_Sets INT,
           Revision_Items INT,
           Enrollments INT
       );

       DELETE FROM tmp_course_revision_summary;
       OPEN cur_courses;

       course_loop: LOOP
           FETCH cur_courses INTO v_course_id, v_course_name;

           IF v_done = 1 THEN
               LEAVE course_loop;
           END IF;

           SELECT COUNT(*) INTO v_topic_count
           FROM Topic
           WHERE Course_ID = v_course_id;

           SELECT COUNT(*) INTO v_set_count
           FROM Revision_Set
           WHERE Course_ID = v_course_id;

           SELECT COUNT(ri.Revision_Item_ID) INTO v_item_count
           FROM Revision_Set rs
           LEFT JOIN Revision_Item ri
               ON ri.Revision_Set_ID = rs.Revision_Set_ID
           WHERE rs.Course_ID = v_course_id;

           SELECT COUNT(*) INTO v_enrollment_count
           FROM Enrollment
           WHERE Course_ID = v_course_id;




ACADERIX | Phase 4 Submission | Smark Singh                                                                            Page 4

           INSERT INTO tmp_course_revision_summary
           VALUES (v_course_id, v_course_name, v_topic_count,
                   v_set_count, v_item_count, v_enrollment_count);
       END LOOP;

       CLOSE cur_courses;

      SELECT Course_ID, Course_Name, Total_Topics, Revision_Sets,
             Revision_Items, Enrollments
      FROM tmp_course_revision_summary
      ORDER BY Course_ID;
  END$$

  DELIMITER ;


-- Program 3 – Stored Procedure: Enroll Student in Course
USE Acaderix_Phase3;
  DROP PROCEDURE IF EXISTS sp_enroll_student;
  DELIMITER $$

  CREATE PROCEDURE sp_enroll_student(
      IN p_student_id INT,
      IN p_course_id INT,
      OUT p_message VARCHAR(150)
  )
  BEGIN
      DECLARE v_student_count INT DEFAULT 0;
      DECLARE v_course_count INT DEFAULT 0;
      DECLARE v_existing_count INT DEFAULT 0;
      DECLARE v_new_id INT DEFAULT 0;

       DECLARE EXIT HANDLER FOR SQLEXCEPTION
       BEGIN
           ROLLBACK;
           RESIGNAL;
       END;

       START TRANSACTION;

       SELECT COUNT(*) INTO v_student_count
       FROM Student
       WHERE Student_ID = p_student_id;

       IF v_student_count = 0 THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Student does not exist';
       END IF;




ACADERIX | Phase 4 Submission | Smark Singh                                                                             Page 5

       SELECT COUNT(*) INTO v_course_count
       FROM Course
       WHERE Course_ID = p_course_id
         AND Status = 'Active';

       IF v_course_count = 0 THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Active course does not exist';
       END IF;

       SELECT COUNT(*) INTO v_existing_count
       FROM Enrollment
       WHERE Student_ID = p_student_id
         AND Course_ID = p_course_id;

       IF v_existing_count > 0 THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Student is already enrolled in this course';
       END IF;

       SELECT COALESCE(MAX(Enrollment_ID), 0) + 1
       INTO v_new_id
       FROM Enrollment;

       INSERT INTO Enrollment
           (Enrollment_ID, Student_ID, Course_ID, Enrolled_At, Status)
       VALUES
           (v_new_id, p_student_id, p_course_id, CURDATE(), 'Active');

      COMMIT;
      SET p_message = 'Enrollment successful';
  END$$

  DELIMITER ;


-- Program 4 – Stored Procedure: Submit Assignment
USE Acaderix_Phase3;
  DROP PROCEDURE IF EXISTS sp_submit_assignment;
  DELIMITER $$




ACADERIX | Phase 4 Submission | Smark Singh                                                                          Page 6

  CREATE PROCEDURE sp_submit_assignment(
      IN p_student_id INT,
      IN p_assignment_id INT,
      IN p_answer_text TEXT,
      IN p_attachment_link VARCHAR(500),
      OUT p_message VARCHAR(150)
  )
  BEGIN
      DECLARE v_student_count INT DEFAULT 0;
      DECLARE v_assignment_count INT DEFAULT 0;
      DECLARE v_due_date DATE;
      DECLARE v_status VARCHAR(20);
      DECLARE v_new_id INT DEFAULT 0;

       DECLARE EXIT HANDLER FOR SQLEXCEPTION
       BEGIN
           ROLLBACK;
           RESIGNAL;
       END;

       START TRANSACTION;

       SELECT COUNT(*) INTO v_student_count
       FROM Student
       WHERE Student_ID = p_student_id;

       IF v_student_count = 0 THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Student does not exist';
       END IF;

       SELECT COUNT(*), MAX(Due_Date), MAX(Status)
       INTO v_assignment_count, v_due_date, v_status
       FROM Assignment
       WHERE Assignment_ID = p_assignment_id;

       IF v_assignment_count = 0 THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Assignment does not exist';
       END IF;

       IF v_status <> 'Published' THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Assignment is not published';
       END IF;

       IF v_due_date < CURDATE() THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Assignment submission deadline has passed';
       END IF;

       SELECT COALESCE(MAX(Submission_ID), 0) + 1
       INTO v_new_id
       FROM Submission;

       INSERT INTO Submission
           (Submission_ID, Student_ID, Assignment_ID, Answer_Text,
            Attachment_Link, Score, Result_Status)
       VALUES
           (v_new_id, p_student_id, p_assignment_id, p_answer_text,
            p_attachment_link, NULL, 'Pending');

      COMMIT;
      SET p_message = 'Assignment submitted successfully';
  END$$

  DELIMITER ;


-- Program 5 – Stored Function: Calculate Student Learning
USE Acaderix_Phase3;
  DROP FUNCTION IF EXISTS fn_student_learning_progress;
  DELIMITER $$

  CREATE FUNCTION fn_student_learning_progress(
      p_student_id INT
  )
  RETURNS DECIMAL(5,2)
  READS SQL DATA
  BEGIN
      DECLARE v_progress_count INT DEFAULT 0;
      DECLARE v_average DECIMAL(5,2) DEFAULT 0.00;

       SELECT COUNT(*), COALESCE(AVG(Completion_Percentage), 0.00)
       INTO v_progress_count, v_average
       FROM Progress
       WHERE Student_ID = p_student_id;

       IF v_progress_count = 0 THEN
           RETURN 0.00;
       END IF;

      RETURN v_average;
  END$$

  DELIMITER ;


-- Program 6 – Stored Function: Calculate Student
USE Acaderix_Phase3;
  DROP FUNCTION IF EXISTS fn_student_assignment_performance;
  DELIMITER $$

  CREATE FUNCTION fn_student_assignment_performance(
      p_student_id INT
  )
  RETURNS DECIMAL(5,2)
  READS SQL DATA
  BEGIN
      DECLARE v_evaluated_count INT DEFAULT 0;
      DECLARE v_average_percentage DECIMAL(5,2) DEFAULT 0.00;

       SELECT COUNT(*),
              COALESCE(
                  AVG((s.Score * 100.00) / NULLIF(a.Total_Marks, 0)),
                  0.00
              )
       INTO v_evaluated_count, v_average_percentage
       FROM Submission s
       INNER JOIN Assignment a
           ON a.Assignment_ID = s.Assignment_ID
       WHERE s.Student_ID = p_student_id
         AND s.Score IS NOT NULL
         AND a.Total_Marks > 0;

       IF v_evaluated_count = 0 THEN
           RETURN 0.00;
       END IF;

      RETURN v_average_percentage;
  END$$

  DELIMITER ;


-- Program 7 – Trigger: Validate Submission Marks Before
USE Acaderix_Phase3;
  DROP TRIGGER IF EXISTS trg_validate_submission_marks;
  DELIMITER $$

  CREATE TRIGGER trg_validate_submission_marks
  BEFORE INSERT ON Submission
  FOR EACH ROW
  BEGIN
      DECLARE v_total_marks DECIMAL(7,2) DEFAULT NULL;

       IF NEW.Score IS NOT NULL THEN
           SELECT Total_Marks
           INTO v_total_marks
           FROM Assignment
           WHERE Assignment_ID = NEW.Assignment_ID;

           IF v_total_marks IS NULL THEN
               SIGNAL SQLSTATE '45000'
                   SET MESSAGE_TEXT = 'Assignment total marks could not be found';
           END IF;

          IF NEW.Score < 0 OR NEW.Score > v_total_marks THEN
              SIGNAL SQLSTATE '45000'
                  SET MESSAGE_TEXT = 'Submission score must be between 0 and total assignment marks';
          END IF;
      END IF;
  END$$

  DELIMITER ;


-- Program 8 – Trigger: Update Progress Completion Date
USE Acaderix_Phase3;
  DROP TRIGGER IF EXISTS trg_update_progress_completion_date;
  DELIMITER $$

  CREATE TRIGGER trg_update_progress_completion_date
  BEFORE UPDATE ON Progress
  FOR EACH ROW
  BEGIN
      IF NEW.Completion_Percentage < 0
         OR NEW.Completion_Percentage > 100 THEN
          SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Completion percentage must be between 0 and 100';
      END IF;

      IF NEW.Completion_Percentage = 100 THEN
          SET NEW.Completed_At = CURRENT_TIMESTAMP;
      ELSE
          SET NEW.Completed_At = NULL;
      END IF;
  END$$

  DELIMITER ;