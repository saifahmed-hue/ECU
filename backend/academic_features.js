const GRADE_SCALE = [
  { min: 90, letter: 'A+', points: 4.0 },
  { min: 85, letter: 'A', points: 4.0 },
  { min: 80, letter: 'B+', points: 3.5 },
  { min: 75, letter: 'B', points: 3.0 },
  { min: 70, letter: 'C+', points: 2.5 },
  { min: 65, letter: 'C', points: 2.0 },
  { min: 60, letter: 'D+', points: 1.5 },
  { min: 50, letter: 'D', points: 1.0 },
  { min: 0, letter: 'F', points: 0.0 },
];

function computeGrade(coursework, practical, finalExam, explicitStatus) {
  if (explicitStatus === 'withdrawn') {
    return { total: 0, letter: 'W', points: 0, status: 'withdrawn' };
  }
  const total = Math.max(0, Math.min(100, Number(coursework) + Number(practical) + Number(finalExam)));
  const entry = GRADE_SCALE.find((g) => total >= g.min) || GRADE_SCALE[GRADE_SCALE.length - 1];
  const status = explicitStatus || (total >= 50 ? 'passed' : 'failed');
  return {
    total: Number(total.toFixed(1)),
    letter: status === 'failed' && entry.letter !== 'F' ? 'F' : entry.letter,
    points: status === 'failed' ? 0.0 : entry.points,
    status,
  };
}

function getStudentAcademicSummary(db, studentId) {
  const grades = db.prepare(`
    SELECT g.*, c.code, c.name, c.hours, c.level, c.semester
    FROM student_grades g
    JOIN courses c ON c.id = g.course_id
    WHERE g.student_id = ?
    ORDER BY c.level, c.semester, c.code
  `).all(studentId);

  let totalPoints = 0;
  let totalHours = 0;
  let earnedHours = 0;
  const termMap = new Map();

  for (const row of grades) {
    if (row.status === 'withdrawn') continue;
    const hours = Number(row.hours || 3);
    const points = Number(row.gpa_points || 0);
    totalPoints += points * hours;
    totalHours += hours;
    if (row.status === 'passed') earnedHours += hours;

    const globalSem = (row.level - 1) * 2 + row.semester;
    if (!termMap.has(globalSem)) {
      termMap.set(globalSem, { semester: globalSem, points: 0, hours: 0, courses: [] });
    }
    const bucket = termMap.get(globalSem);
    bucket.points += points * hours;
    bucket.hours += hours;
    bucket.courses.push(row);
  }

  const cgpa = totalHours > 0 ? Number((totalPoints / totalHours).toFixed(2)) : 0.0;
  const maxCreditHours = totalHours > 0 && cgpa < 2.0 ? 15 : cgpa >= 3.0 ? 21 : 18;
  const terms = Array.from(termMap.values()).map((t) => ({
    semester: t.semester,
    termGpa: t.hours > 0 ? Number((t.points / t.hours).toFixed(2)) : 0.0,
    hours: t.hours,
    courses: t.courses,
  }));

  return { cgpa, totalHours, earnedHours, maxCreditHours, grades, terms };
}

function getSuggestedCohort(db, studentId) {
  const students = db.prepare("SELECT id FROM users WHERE role='student' ORDER BY id").all();
  const idx = students.findIndex((s) => s.id === studentId);
  const order = idx >= 0 ? idx : Math.max(0, studentId - 1);
  const slot = order % 45;
  const letter = 'ABCDEFGHIJKLMNO'[Math.floor(slot / 3)];
  const section = (slot % 3) + 1;
  return `Group ${letter}${section}`;
}

function initAcademicFeatures({ app, db, auth }) {
  db.exec(`
    CREATE TABLE IF NOT EXISTS student_grades (
      id INTEGER PRIMARY KEY,
      student_id INTEGER NOT NULL,
      course_id INTEGER NOT NULL,
      coursework REAL NOT NULL DEFAULT 0,
      practical REAL NOT NULL DEFAULT 0,
      final_exam REAL NOT NULL DEFAULT 0,
      total REAL NOT NULL DEFAULT 0,
      letter_grade TEXT NOT NULL DEFAULT 'F',
      gpa_points REAL NOT NULL DEFAULT 0,
      status TEXT NOT NULL CHECK(status IN ('passed','failed','withdrawn')),
      updated_by INTEGER,
      updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(student_id, course_id),
      FOREIGN KEY(student_id) REFERENCES users(id),
      FOREIGN KEY(course_id) REFERENCES courses(id)
    );
    CREATE TABLE IF NOT EXISTS attendance_records (
      id INTEGER PRIMARY KEY,
      student_id INTEGER NOT NULL,
      course_id INTEGER NOT NULL,
      group_id INTEGER NOT NULL,
      session_date TEXT NOT NULL,
      status TEXT NOT NULL CHECK(status IN ('present','absent','excused')),
      recorded_by INTEGER,
      created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(student_id, course_id, session_date),
      FOREIGN KEY(student_id) REFERENCES users(id),
      FOREIGN KEY(course_id) REFERENCES courses(id),
      FOREIGN KEY(group_id) REFERENCES course_groups(id)
    );
    CREATE TABLE IF NOT EXISTS ta_assignments (
      id INTEGER PRIMARY KEY,
      instructor_id INTEGER NOT NULL,
      group_id INTEGER NOT NULL,
      role TEXT NOT NULL DEFAULT 'TA',
      UNIQUE(instructor_id, group_id),
      FOREIGN KEY(instructor_id) REFERENCES users(id),
      FOREIGN KEY(group_id) REFERENCES course_groups(id)
    );
    CREATE TABLE IF NOT EXISTS office_hours (
      id INTEGER PRIMARY KEY,
      instructor_id INTEGER NOT NULL,
      day TEXT NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      room TEXT NOT NULL,
      capacity INTEGER NOT NULL DEFAULT 3,
      FOREIGN KEY(instructor_id) REFERENCES users(id)
    );
    CREATE TABLE IF NOT EXISTS office_hour_bookings (
      id INTEGER PRIMARY KEY,
      office_hour_id INTEGER NOT NULL,
      student_id INTEGER NOT NULL,
      topic TEXT NOT NULL,
      booking_date TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected','cancelled')),
      created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY(office_hour_id) REFERENCES office_hours(id),
      FOREIGN KEY(student_id) REFERENCES users(id)
    );
    CREATE TABLE IF NOT EXISTS withdrawal_excuse_requests (
      id INTEGER PRIMARY KEY,
      student_id INTEGER NOT NULL,
      course_id INTEGER NOT NULL,
      request_type TEXT NOT NULL CHECK(request_type IN ('withdraw','excuse')),
      session_date TEXT,
      reason TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
      decided_by INTEGER,
      created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      decided_at TEXT,
      FOREIGN KEY(student_id) REFERENCES users(id),
      FOREIGN KEY(course_id) REFERENCES courses(id)
    );
    CREATE TABLE IF NOT EXISTS exam_schedules (
      id INTEGER PRIMARY KEY,
      course_id INTEGER NOT NULL,
      exam_type TEXT NOT NULL CHECK(exam_type IN ('midterm','practical','final')),
      exam_date TEXT NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      room TEXT NOT NULL,
      seat_prefix TEXT NOT NULL DEFAULT 'S',
      UNIQUE(course_id, exam_type),
      FOREIGN KEY(course_id) REFERENCES courses(id)
    );
    CREATE TABLE IF NOT EXISTS proctoring_assignments (
      id INTEGER PRIMARY KEY,
      exam_id INTEGER NOT NULL,
      instructor_id INTEGER NOT NULL,
      room TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'assigned' CHECK(status IN ('assigned','confirmed','swap_requested')),
      notes TEXT,
      UNIQUE(exam_id, instructor_id),
      FOREIGN KEY(exam_id) REFERENCES exam_schedules(id),
      FOREIGN KEY(instructor_id) REFERENCES users(id)
    );
    CREATE TABLE IF NOT EXISTS advising_notes (
      id INTEGER PRIMARY KEY,
      student_id INTEGER NOT NULL,
      advisor_id INTEGER NOT NULL,
      note TEXT NOT NULL,
      recommended_courses TEXT,
      created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY(student_id) REFERENCES users(id),
      FOREIGN KEY(advisor_id) REFERENCES users(id)
    );
  `);

  // Seed initial grades from student_course_results if empty
  if (db.prepare('SELECT COUNT(*) AS n FROM student_grades').get().n === 0) {
    const results = db.prepare('SELECT student_id, course_id, status FROM student_course_results').all();
    const ins = db.prepare(`
      INSERT OR IGNORE INTO student_grades
      (student_id,course_id,coursework,practical,final_exam,total,letter_grade,gpa_points,status)
      VALUES (?,?,?,?,?,?,?,?,?)
    `);
    results.forEach((r, idx) => {
      if (r.status === 'passed') {
        const cw = 24 + (idx % 5);
        const pr = 16 + (idx % 4);
        const fn = 38 + (idx % 10);
        const g = computeGrade(cw, pr, fn, 'passed');
        ins.run(r.student_id, r.course_id, cw, pr, fn, g.total, g.letter, g.points, 'passed');
      } else if (r.status === 'failed') {
        const g = computeGrade(12, 8, 22, 'failed');
        ins.run(r.student_id, r.course_id, 12, 8, 22, g.total, g.letter, g.points, 'failed');
      } else {
        ins.run(r.student_id, r.course_id, 0, 0, 0, 0, 'W', 0, 'withdrawn');
      }
    });
  }

  const inst = db.prepare("SELECT id FROM users WHERE role='instructor' ORDER BY id LIMIT 1").get();
  if (inst) {
    if (db.prepare('SELECT COUNT(*) AS n FROM ta_assignments').get().n === 0) {
      const groups = db.prepare("SELECT id FROM course_groups WHERE name IN ('Group A1','Group B1') LIMIT 6").all();
      const insTa = db.prepare('INSERT OR IGNORE INTO ta_assignments (instructor_id,group_id,role) VALUES (?,?,?)');
      groups.forEach((g) => insTa.run(inst.id, g.id, 'TA'));
    }
    if (db.prepare('SELECT COUNT(*) AS n FROM office_hours').get().n === 0) {
      const insOh = db.prepare('INSERT INTO office_hours (instructor_id,day,start_time,end_time,room,capacity) VALUES (?,?,?,?,?,?)');
      insOh.run(inst.id, 'Monday', '12:30', '14:30', 'B-204', 4);
      insOh.run(inst.id, 'Wednesday', '10:30', '12:30', 'B-204', 4);
    }
  }

  if (db.prepare('SELECT COUNT(*) AS n FROM exam_schedules').get().n === 0) {
    const lvl2Courses = db.prepare('SELECT id, code FROM courses WHERE level=2 ORDER BY code LIMIT 6').all();
    const insExam = db.prepare(
      'INSERT OR IGNORE INTO exam_schedules (course_id,exam_type,exam_date,start_time,end_time,room,seat_prefix) VALUES (?,?,?,?,?,?,?)'
    );
    lvl2Courses.forEach((c, idx) => {
      const day = 10 + idx * 2;
      insExam.run(c.id, 'midterm', `2026-11-${day}`, '10:00', '11:30', `Hall ${String.fromCharCode(65 + (idx % 3))}`, `M${idx + 1}`);
      insExam.run(c.id, 'final', `2027-01-${10 + idx * 2}`, '09:00', '12:00', `Hall ${String.fromCharCode(65 + (idx % 3))}`, `F${idx + 1}`);
    });
    if (inst) {
      const exams = db.prepare('SELECT id, room FROM exam_schedules LIMIT 4').all();
      const insProc = db.prepare('INSERT OR IGNORE INTO proctoring_assignments (exam_id,instructor_id,room,status) VALUES (?,?,?,?)');
      exams.forEach((ex) => insProc.run(ex.id, inst.id, ex.room, 'assigned'));
    }
  }

  // 1. Grades & GPA (Student + Instructor)
  app.get('/api/student/grades', auth('student'), (req, res) => {
    const summary = getStudentAcademicSummary(db, req.user.sub);
    res.json(summary);
  });

  app.get('/api/instructor/grades', auth('instructor'), (req, res) => {
    const courseId = Number(req.query.courseId);
    const students = db.prepare(`
      SELECT u.id AS student_id, u.national_id, u.name, u.level, u.current_semester,
             g.coursework, g.practical, g.final_exam, g.total, g.letter_grade, g.gpa_points, g.status
      FROM users u
      LEFT JOIN student_grades g ON g.student_id = u.id AND g.course_id = ?
      WHERE u.role = 'student'
      ORDER BY u.national_id
    `).all(Number.isInteger(courseId) ? courseId : -1);
    res.json({ students });
  });

  app.post('/api/instructor/grades', auth('instructor'), (req, res) => {
    const studentId = Number(req.body?.studentId);
    const courseId = Number(req.body?.courseId);
    const coursework = Number(req.body?.coursework ?? 0);
    const practical = Number(req.body?.practical ?? 0);
    const finalExam = Number(req.body?.finalExam ?? 0);
    const explicitStatus = req.body?.status;

    if (!Number.isInteger(studentId) || !Number.isInteger(courseId)) {
      return res.status(400).json({ error: 'Student and course are required' });
    }
    if (explicitStatus && !['passed', 'failed', 'withdrawn'].includes(explicitStatus)) {
      return res.status(400).json({ error: 'Invalid grade status' });
    }
    const computed = computeGrade(coursework, practical, finalExam, explicitStatus);

    db.transaction(() => {
      db.prepare(`
        INSERT INTO student_grades (student_id,course_id,coursework,practical,final_exam,total,letter_grade,gpa_points,status,updated_by,updated_at)
        VALUES (?,?,?,?,?,?,?,?,?,?,CURRENT_TIMESTAMP)
        ON CONFLICT(student_id,course_id) DO UPDATE SET
          coursework=excluded.coursework,
          practical=excluded.practical,
          final_exam=excluded.final_exam,
          total=excluded.total,
          letter_grade=excluded.letter_grade,
          gpa_points=excluded.gpa_points,
          status=excluded.status,
          updated_by=excluded.updated_by,
          updated_at=CURRENT_TIMESTAMP
      `).run(studentId, courseId, coursework, practical, finalExam, computed.total, computed.letter, computed.points, computed.status, req.user.sub);

      db.prepare(`
        INSERT INTO student_course_results (student_id,course_id,status) VALUES (?,?,?)
        ON CONFLICT(student_id,course_id) DO UPDATE SET status=excluded.status
      `).run(studentId, courseId, computed.status);
    })();

    res.json({ ok: true, grade: computed });
  });

  // 2. Attendance (Student + Instructor)
  app.get('/api/student/attendance', auth('student'), (req, res) => {
    const records = db.prepare(`
      SELECT a.*, c.code, c.name, g.name AS group_name
      FROM attendance_records a
      JOIN courses c ON c.id = a.course_id
      JOIN course_groups g ON g.id = a.group_id
      WHERE a.student_id = ?
      ORDER BY a.session_date DESC, c.code
    `).all(req.user.sub);

    const byCourse = new Map();
    for (const r of records) {
      if (!byCourse.has(r.course_id)) {
        byCourse.set(r.course_id, { courseId: r.course_id, code: r.code, name: r.name, total: 0, present: 0, absent: 0, excused: 0 });
      }
      const b = byCourse.get(r.course_id);
      b.total += 1;
      b[r.status] += 1;
    }
    const summary = Array.from(byCourse.values()).map((b) => ({
      ...b,
      absenceRate: b.total > 0 ? Math.round((b.absent / b.total) * 100) : 0,
      atRisk: b.total > 0 && (b.absent / b.total) >= 0.25,
    }));
    res.json({ records, summary });
  });

  app.post('/api/instructor/attendance', auth('instructor'), (req, res) => {
    const groupId = Number(req.body?.groupId);
    const sessionDate = String(req.body?.sessionDate || '').trim();
    const entries = Array.isArray(req.body?.entries) ? req.body.entries : [];
    if (!Number.isInteger(groupId) || !/^\d{4}-\d{2}-\d{2}$/.test(sessionDate) || !entries.length) {
      return res.status(400).json({ error: 'Group, YYYY-MM-DD date, and entries are required' });
    }
    const group = db.prepare('SELECT id, course_id FROM course_groups WHERE id=?').get(groupId);
    if (!group) return res.status(404).json({ error: 'Group not found' });

    const upsert = db.prepare(`
      INSERT INTO attendance_records (student_id,course_id,group_id,session_date,status,recorded_by)
      VALUES (?,?,?,?,?,?)
      ON CONFLICT(student_id,course_id,session_date) DO UPDATE SET
        status=excluded.status, group_id=excluded.group_id, recorded_by=excluded.recorded_by
    `);
    db.transaction(() => {
      for (const e of entries) {
        if (!['present', 'absent', 'excused'].includes(e.status)) continue;
        upsert.run(Number(e.studentId), group.course_id, groupId, sessionDate, e.status, req.user.sub);
      }
    })();
    res.json({ ok: true, count: entries.length });
  });

  // 3. TA Teaching Schedule & Workload
  app.get('/api/instructor/teaching-schedule', auth('instructor'), (req, res) => {
    const assignments = db.prepare(`
      SELECT ta.id, ta.role, g.id AS group_id, g.name AS group_name, g.day, g.start_time, g.end_time, g.room,
             c.id AS course_id, c.code, c.name AS course_name, c.level,
             (SELECT COUNT(*) FROM registrations r WHERE r.group_id = g.id) AS student_count
      FROM ta_assignments ta
      JOIN course_groups g ON g.id = ta.group_id
      JOIN courses c ON c.id = g.course_id
      WHERE ta.instructor_id = ?
      ORDER BY CASE g.day WHEN 'Sunday' THEN 1 WHEN 'Monday' THEN 2 WHEN 'Tuesday' THEN 3 WHEN 'Wednesday' THEN 4 ELSE 5 END, g.start_time
    `).all(req.user.sub);
    res.json({ assignments, weeklyHours: assignments.length * 2 });
  });

  // 4. Office Hours & Bookings
  app.get('/api/office-hours', auth(), (req, res) => {
    const slots = db.prepare(`
      SELECT oh.*, u.name AS instructor_name
      FROM office_hours oh
      JOIN users u ON u.id = oh.instructor_id
      ORDER BY oh.id
    `).all();
    const bookings = req.user.role === 'student'
      ? db.prepare(`
          SELECT b.*, oh.day, oh.start_time, oh.end_time, oh.room, u.name AS instructor_name
          FROM office_hour_bookings b
          JOIN office_hours oh ON oh.id = b.office_hour_id
          JOIN users u ON u.id = oh.instructor_id
          WHERE b.student_id = ?
          ORDER BY b.created_at DESC
        `).all(req.user.sub)
      : db.prepare(`
          SELECT b.*, oh.day, oh.start_time, oh.end_time, oh.room, s.name AS student_name, s.national_id
          FROM office_hour_bookings b
          JOIN office_hours oh ON oh.id = b.office_hour_id
          JOIN users s ON s.id = b.student_id
          WHERE oh.instructor_id = ?
          ORDER BY b.created_at DESC
        `).all(req.user.sub);
    res.json({ slots, bookings });
  });

  app.post('/api/instructor/office-hours', auth('instructor'), (req, res) => {
    const day = String(req.body?.day || '').trim();
    const startTime = String(req.body?.startTime || '').trim();
    const endTime = String(req.body?.endTime || '').trim();
    const room = String(req.body?.room || '').trim();
    if (!day || !startTime || !endTime || !room) {
      return res.status(400).json({ error: 'Day, startTime, endTime, and room are required' });
    }
    const result = db.prepare(
      'INSERT INTO office_hours (instructor_id,day,start_time,end_time,room,capacity) VALUES (?,?,?,?,?,?)'
    ).run(req.user.sub, day, startTime, endTime, room, Number(req.body?.capacity || 3));
    res.status(201).json({ ok: true, id: result.lastInsertRowid });
  });

  app.post('/api/student/office-hours/book', auth('student'), (req, res) => {
    const officeHourId = Number(req.body?.officeHourId);
    const topic = String(req.body?.topic || '').trim().slice(0, 200);
    const bookingDate = String(req.body?.bookingDate || '').trim();
    if (!Number.isInteger(officeHourId) || !topic || !/^\d{4}-\d{2}-\d{2}$/.test(bookingDate)) {
      return res.status(400).json({ error: 'Slot, YYYY-MM-DD date, and topic are required' });
    }
    const slot = db.prepare('SELECT * FROM office_hours WHERE id=?').get(officeHourId);
    if (!slot) return res.status(404).json({ error: 'Office hour slot not found' });
    const result = db.prepare(
      'INSERT INTO office_hour_bookings (office_hour_id,student_id,topic,booking_date) VALUES (?,?,?,?)'
    ).run(officeHourId, req.user.sub, topic, bookingDate);
    res.status(201).json({ ok: true, id: result.lastInsertRowid });
  });

  app.post('/api/instructor/office-hours/bookings/:id/:decision', auth('instructor'), (req, res) => {
    const decision = req.params.decision === 'approve' ? 'approved' : req.params.decision === 'reject' ? 'rejected' : null;
    if (!decision) return res.status(400).json({ error: 'Invalid decision' });
    const updated = db.prepare("UPDATE office_hour_bookings SET status=? WHERE id=? AND status='pending'")
      .run(decision, Number(req.params.id));
    if (!updated.changes) return res.status(404).json({ error: 'Pending booking not found' });
    res.json({ ok: true, status: decision });
  });

  // 5. Section Rosters & CSV Export
  app.get('/api/instructor/roster/:groupId', auth('instructor'), (req, res) => {
    const groupId = Number(req.params.groupId);
    const group = db.prepare(`
      SELECT g.*, c.code, c.name AS course_name
      FROM course_groups g JOIN courses c ON c.id = g.course_id
      WHERE g.id = ?
    `).get(groupId);
    if (!group) return res.status(404).json({ error: 'Group not found' });

    const students = db.prepare(`
      SELECT u.id, u.national_id, u.name, u.level, u.current_semester, u.paid, u.cohort_group
      FROM registrations r
      JOIN users u ON u.id = r.student_id
      WHERE r.group_id = ?
      ORDER BY u.national_id
    `).all(groupId);

    if (req.query.format === 'csv') {
      const header = 'National ID,Name,Level,Semester,Cohort,Paid\n';
      const lines = students.map((s) =>
        `"${s.national_id}","${String(s.name).replace(/"/g, '""')}",${s.level || ''},${s.current_semester},"${s.cohort_group || ''}",${s.paid ? 'Paid' : 'Unpaid'}`
      ).join('\n');
      res.setHeader('Content-Type', 'text/csv; charset=utf-8');
      return res.send(header + lines);
    }
    res.json({ group, students });
  });

  // 7. Withdrawal & Excuse Requests
  app.get('/api/student/requests', auth('student'), (req, res) => {
    const requests = db.prepare(`
      SELECT r.*, c.code, c.name AS course_name
      FROM withdrawal_excuse_requests r
      JOIN courses c ON c.id = r.course_id
      WHERE r.student_id = ?
      ORDER BY r.created_at DESC
    `).all(req.user.sub);
    res.json({ requests });
  });

  app.post('/api/student/requests', auth('student'), (req, res) => {
    const student = db.prepare('SELECT paid FROM users WHERE id=?').get(req.user.sub);
    if (!student || !student.paid) return res.status(402).json({ error: 'Fees are not paid' });
    const courseId = Number(req.body?.courseId);
    const requestType = req.body?.requestType;
    const sessionDate = req.body?.sessionDate ? String(req.body.sessionDate).trim() : null;
    const reason = String(req.body?.reason || '').trim().slice(0, 300);
    if (!Number.isInteger(courseId) || !['withdraw', 'excuse'].includes(requestType) || !reason) {
      return res.status(400).json({ error: 'Course, request type, and reason are required' });
    }
    const result = db.prepare(
      'INSERT INTO withdrawal_excuse_requests (student_id,course_id,request_type,session_date,reason) VALUES (?,?,?,?,?)'
    ).run(req.user.sub, courseId, requestType, sessionDate, reason);
    res.status(201).json({ ok: true, id: result.lastInsertRowid });
  });

  app.get('/api/instructor/student-requests', auth('instructor'), (req, res) => {
    const requests = db.prepare(`
      SELECT r.*, u.name AS student_name, u.national_id, c.code AS course_code, c.name AS course_name
      FROM withdrawal_excuse_requests r
      JOIN users u ON u.id = r.student_id
      JOIN courses c ON c.id = r.course_id
      WHERE r.status = 'pending'
      ORDER BY r.created_at
    `).all();
    res.json({ requests });
  });

  app.post('/api/instructor/student-requests/:id/:decision', auth('instructor'), (req, res) => {
    const decision = req.params.decision === 'approve' ? 'approved' : req.params.decision === 'reject' ? 'rejected' : null;
    if (!decision) return res.status(400).json({ error: 'Invalid decision' });
    const request = db.prepare("SELECT * FROM withdrawal_excuse_requests WHERE id=? AND status='pending'").get(Number(req.params.id));
    if (!request) return res.status(404).json({ error: 'Pending request not found' });

    db.transaction(() => {
      db.prepare('UPDATE withdrawal_excuse_requests SET status=?,decided_by=?,decided_at=CURRENT_TIMESTAMP WHERE id=?')
        .run(decision, req.user.sub, request.id);
      if (decision === 'approved') {
        if (request.request_type === 'withdraw') {
          db.prepare('DELETE FROM registrations WHERE student_id=? AND course_id=?').run(request.student_id, request.course_id);
          db.prepare(`
            INSERT INTO student_course_results (student_id,course_id,status) VALUES (?,?,'withdrawn')
            ON CONFLICT(student_id,course_id) DO UPDATE SET status='withdrawn'
          `).run(request.student_id, request.course_id);
          db.prepare(`
            INSERT INTO student_grades (student_id,course_id,coursework,practical,final_exam,total,letter_grade,gpa_points,status,updated_by)
            VALUES (?,?,0,0,0,0,'W',0,'withdrawn',?)
            ON CONFLICT(student_id,course_id) DO UPDATE SET letter_grade='W',gpa_points=0,status='withdrawn',updated_by=excluded.updated_by
          `).run(request.student_id, request.course_id, req.user.sub);
        } else if (request.request_type === 'excuse' && request.session_date) {
          db.prepare("UPDATE attendance_records SET status='excused' WHERE student_id=? AND course_id=? AND session_date=?")
            .run(request.student_id, request.course_id, request.session_date);
        }
      }
    })();

    res.json({ ok: true, status: decision });
  });

  // 8. Exam Schedules & Seating
  app.get('/api/student/exams', auth('student'), (req, res) => {
    const exams = db.prepare(`
      SELECT e.*, c.code, c.name AS course_name, g.name AS group_name
      FROM registrations r
      JOIN courses c ON c.id = r.course_id
      JOIN course_groups g ON g.id = r.group_id
      JOIN exam_schedules e ON e.course_id = r.course_id
      WHERE r.student_id = ?
      ORDER BY e.exam_date, e.start_time
    `).all(req.user.sub).map((ex) => ({
      ...ex,
      seatNumber: `${ex.seat_prefix}-${String(req.user.sub).padStart(3, '0')}`,
    }));
    res.json({ exams });
  });

  app.get('/api/instructor/exams', auth('instructor'), (req, res) => {
    const exams = db.prepare(`
      SELECT e.*, c.code, c.name AS course_name
      FROM exam_schedules e
      JOIN courses c ON c.id = e.course_id
      ORDER BY e.exam_date, e.start_time
    `).all();
    res.json({ exams });
  });

  app.post('/api/instructor/exams', auth('instructor'), (req, res) => {
    const courseId = Number(req.body?.courseId);
    const examType = req.body?.examType;
    const examDate = String(req.body?.examDate || '').trim();
    const startTime = String(req.body?.startTime || '').trim();
    const endTime = String(req.body?.endTime || '').trim();
    const room = String(req.body?.room || '').trim();
    if (!Number.isInteger(courseId) || !['midterm', 'practical', 'final'].includes(examType) || !examDate || !startTime || !endTime || !room) {
      return res.status(400).json({ error: 'All exam fields are required' });
    }
    db.prepare(`
      INSERT INTO exam_schedules (course_id,exam_type,exam_date,start_time,end_time,room,seat_prefix)
      VALUES (?,?,?,?,?,?,?)
      ON CONFLICT(course_id,exam_type) DO UPDATE SET
        exam_date=excluded.exam_date, start_time=excluded.start_time, end_time=excluded.end_time, room=excluded.room
    `).run(courseId, examType, examDate, startTime, endTime, room, examType[0].toUpperCase());
    res.status(201).json({ ok: true });
  });

  // 9. Exam Proctoring Assignments
  app.get('/api/instructor/proctoring', auth('instructor'), (req, res) => {
    const assignments = db.prepare(`
      SELECT p.*, e.exam_type, e.exam_date, e.start_time, e.end_time, c.code, c.name AS course_name
      FROM proctoring_assignments p
      JOIN exam_schedules e ON e.id = p.exam_id
      JOIN courses c ON c.id = e.course_id
      WHERE p.instructor_id = ?
      ORDER BY e.exam_date, e.start_time
    `).all(req.user.sub);
    res.json({ assignments });
  });

  app.post('/api/instructor/proctoring/:id/status', auth('instructor'), (req, res) => {
    const status = req.body?.status;
    if (!['confirmed', 'swap_requested'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }
    const updated = db.prepare('UPDATE proctoring_assignments SET status=?,notes=? WHERE id=? AND instructor_id=?')
      .run(status, String(req.body?.notes || '').trim().slice(0, 200), Number(req.params.id), req.user.sub);
    if (!updated.changes) return res.status(404).json({ error: 'Assignment not found' });
    res.json({ ok: true, status });
  });

  // 10. Academic Advising & At-Risk Alerts
  app.get('/api/instructor/advising', auth('instructor'), (req, res) => {
    const students = db.prepare("SELECT id, national_id, name, level, current_semester FROM users WHERE role='student' ORDER BY national_id").all();
    const list = students.map((s) => {
      const summary = getStudentAcademicSummary(db, s.id);
      const failedCount = summary.grades.filter((g) => g.status === 'failed').length;
      const notes = db.prepare(`
        SELECT n.*, u.name AS advisor_name
        FROM advising_notes n JOIN users u ON u.id = n.advisor_id
        WHERE n.student_id = ?
        ORDER BY n.created_at DESC LIMIT 5
      `).all(s.id);
      return {
        ...s,
        cgpa: summary.cgpa,
        earnedHours: summary.earnedHours,
        maxCreditHours: summary.maxCreditHours,
        failedCount,
        atRisk: (summary.totalHours > 0 && summary.cgpa < 2.0) || failedCount > 0,
        notes,
      };
    });
    res.json({ students: list });
  });

  app.post('/api/instructor/advising/:studentId', auth('instructor'), (req, res) => {
    const studentId = Number(req.params.studentId);
    const note = String(req.body?.note || '').trim().slice(0, 500);
    const recommended = String(req.body?.recommendedCourses || '').trim().slice(0, 200);
    if (!Number.isInteger(studentId) || !note) {
      return res.status(400).json({ error: 'Student and note are required' });
    }
    const result = db.prepare(
      'INSERT INTO advising_notes (student_id,advisor_id,note,recommended_courses) VALUES (?,?,?,?)'
    ).run(studentId, req.user.sub, note, recommended);
    res.status(201).json({ ok: true, id: result.lastInsertRowid });
  });
}

module.exports = {
  initAcademicFeatures,
  getStudentAcademicSummary,
  getSuggestedCohort,
  computeGrade,
};
