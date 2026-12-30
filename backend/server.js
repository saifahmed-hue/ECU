const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');
const {
  initAcademicFeatures,
  getStudentAcademicSummary,
  getSuggestedCohort,
} = require('./academic_features');

const app = express();
const PORT = Number(process.env.PORT || 3000);
const JWT_SECRET = process.env.JWT_SECRET || 'development-only-change-this-secret';

const databaseDir = path.join(__dirname, '..', 'database');
fs.mkdirSync(databaseDir, { recursive: true });
const db = new Database(process.env.DATABASE_PATH || path.join(databaseDir, 'ecu_registration.sqlite'));
db.pragma('journal_mode = WAL');
db.pragma('foreign_keys = ON');

db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY,
    national_id TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL CHECK(role IN ('student','instructor','admin')),
    level INTEGER CHECK(level BETWEEN 1 AND 4),
    paid INTEGER NOT NULL DEFAULT 0,
    cohort_group TEXT,
    current_semester INTEGER NOT NULL DEFAULT 1,
    semester_selected_term INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  );
  CREATE TABLE IF NOT EXISTS courses (
    id INTEGER PRIMARY KEY,
    code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    level INTEGER NOT NULL,
    hours INTEGER NOT NULL DEFAULT 3,
    semester INTEGER NOT NULL DEFAULT 1
  );
  CREATE TABLE IF NOT EXISTS course_groups (
    id INTEGER PRIMARY KEY,
    course_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    instructor_name TEXT NOT NULL,
    day TEXT NOT NULL,
    start_time TEXT NOT NULL,
    end_time TEXT NOT NULL,
    room TEXT NOT NULL,
    capacity INTEGER NOT NULL,
    FOREIGN KEY(course_id) REFERENCES courses(id)
  );
  CREATE TABLE IF NOT EXISTS registrations (
    id INTEGER PRIMARY KEY,
    student_id INTEGER NOT NULL,
    course_id INTEGER NOT NULL,
    group_id INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'registered',
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(student_id, course_id),
    FOREIGN KEY(student_id) REFERENCES users(id),
    FOREIGN KEY(course_id) REFERENCES courses(id),
    FOREIGN KEY(group_id) REFERENCES course_groups(id)
  );
  CREATE TABLE IF NOT EXISTS group_change_requests (
    id INTEGER PRIMARY KEY,
    student_id INTEGER NOT NULL,
    course_id INTEGER NOT NULL,
    from_group_id INTEGER NOT NULL,
    to_group_id INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
    reason TEXT,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    decided_at TEXT,
    FOREIGN KEY(student_id) REFERENCES users(id),
    FOREIGN KEY(course_id) REFERENCES courses(id),
    FOREIGN KEY(from_group_id) REFERENCES course_groups(id),
    FOREIGN KEY(to_group_id) REFERENCES course_groups(id)
  );
  CREATE TABLE IF NOT EXISTS cohort_change_requests (
    id INTEGER PRIMARY KEY,
    student_id INTEGER NOT NULL,
    semester INTEGER NOT NULL,
    from_cohort TEXT NOT NULL,
    to_cohort TEXT NOT NULL,
    reason TEXT,
    status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    decided_at TEXT,
    FOREIGN KEY(student_id) REFERENCES users(id)
  );
  CREATE TABLE IF NOT EXISTS academic_period (
    id INTEGER PRIMARY KEY CHECK(id=1),
    registration_open INTEGER NOT NULL DEFAULT 1,
    term_started INTEGER NOT NULL DEFAULT 0,
    term_number INTEGER NOT NULL DEFAULT 1
  );
  INSERT OR IGNORE INTO academic_period (id,registration_open,term_started) VALUES (1,1,0);
  CREATE TABLE IF NOT EXISTS course_prerequisites (
    course_id INTEGER NOT NULL,
    prerequisite_course_id INTEGER NOT NULL,
    PRIMARY KEY(course_id,prerequisite_course_id),
    FOREIGN KEY(course_id) REFERENCES courses(id),
    FOREIGN KEY(prerequisite_course_id) REFERENCES courses(id)
  );
  CREATE TABLE IF NOT EXISTS student_course_results (
    student_id INTEGER NOT NULL,
    course_id INTEGER NOT NULL,
    status TEXT NOT NULL CHECK(status IN ('passed','failed','withdrawn')),
    PRIMARY KEY(student_id,course_id),
    FOREIGN KEY(student_id) REFERENCES users(id),
    FOREIGN KEY(course_id) REFERENCES courses(id)
  );
`);

try {
  db.prepare("SELECT semester FROM courses LIMIT 1").get();
} catch {
  db.exec('ALTER TABLE courses ADD COLUMN semester INTEGER NOT NULL DEFAULT 1');
}

try {
  db.prepare("SELECT cohort_group FROM users LIMIT 1").get();
} catch {
  db.exec('ALTER TABLE users ADD COLUMN cohort_group TEXT');
}

try {
  db.prepare("SELECT current_semester FROM users LIMIT 1").get();
} catch {
  db.exec('ALTER TABLE users ADD COLUMN current_semester INTEGER NOT NULL DEFAULT 1');
}

try {
  db.prepare("SELECT semester_selected_term FROM users LIMIT 1").get();
} catch {
  db.exec('ALTER TABLE users ADD COLUMN semester_selected_term INTEGER NOT NULL DEFAULT 0');
}

try {
  db.prepare("SELECT term_number FROM academic_period LIMIT 1").get();
} catch {
  db.exec('ALTER TABLE academic_period ADD COLUMN term_number INTEGER NOT NULL DEFAULT 1');
}

const seed = db.transaction(() => {
  if (db.prepare('SELECT COUNT(*) AS n FROM users').get().n === 0) {
    const insertUser = db.prepare(
      'INSERT INTO users (national_id,password_hash,name,role,level,paid) VALUES (?,?,?,?,?,?)'
    );
    insertUser.run('2026001', bcrypt.hashSync('Student123!', 10), 'Ahmed Mohamed Ali', 'student', 2, 1);
    insertUser.run('2026002', bcrypt.hashSync('Student123!', 10), 'Sara Ahmed Hassan', 'student', 2, 1);
    insertUser.run('2026003', bcrypt.hashSync('Student123!', 10), 'Youssef Mahmoud', 'student', 3, 0);
    insertUser.run('inst1', bcrypt.hashSync('Instructor123!', 10), 'Dr. Mariam Khaled', 'instructor', null, 1);
  }
  db.prepare('UPDATE users SET current_semester=CASE level WHEN 1 THEN 1 WHEN 2 THEN 3 WHEN 3 THEN 5 WHEN 4 THEN 7 ELSE 1 END WHERE role=? AND current_semester=1')
    .run('student');
  const insertCourse = db.prepare(
    'INSERT OR IGNORE INTO courses (code,name,level,hours,semester) VALUES (?,?,?,?,?)'
  );
  const courseRows = [
    ['CS101','Introduction to Programming',1,3,1], ['CS102','Discrete Mathematics',1,3,1],
    ['CS103','Digital Logic',1,3,1], ['CS104','English for Computing',1,2,1],
    ['CS105','Physics',1,3,1], ['CS106','Electronics',1,3,1],
    ['CS107','Object-Oriented Programming',1,3,2], ['CS108','Linear Algebra',1,3,2],
    ['CS109','Computer Organization',1,3,2], ['CS110','Web Development',1,3,2],
    ['CS111','Technical Writing',1,2,2], ['CS112','Probability',1,3,2],
    ['CS201','Data Structures',2,3,1], ['CS202','Database Systems',2,3,1],
    ['CS203','Computer Networks',2,3,1], ['CS204','Operating Systems',2,3,1],
    ['CS205','Software Engineering',2,3,1], ['CS206','Algorithms',2,3,1],
    ['CS207','Mobile Application Development',2,3,2], ['CS208','Artificial Intelligence',2,3,2],
    ['CS209','Cybersecurity Fundamentals',2,3,2], ['CS210','Cloud Computing Basics',2,3,2],
    ['CS211','Project Management',2,3,2], ['CS212','Professional Seminar',2,2,2],
    ['CS301','Advanced Artificial Intelligence',3,3,1], ['CS302','Human Computer Interaction',3,3,1],
    ['CS303','Information Security',3,3,1], ['CS304','Software Project',3,3,1],
    ['CS305','Compiler Design',3,3,1], ['CS306','Distributed Systems',3,3,1],
    ['CS307','Big Data',3,3,2], ['CS308','Computer Graphics',3,3,2],
    ['CS309','Natural Language Processing',3,3,2], ['CS310','IoT Systems',3,3,2],
    ['CS311','Research Methods',3,2,2], ['CS312','Blockchain Technology',3,3,2],
    ['CS401','Machine Learning',4,3,1], ['CS402','Cloud Computing',4,3,1],
    ['CS403','Graduation Project',4,6,1], ['CS404','Professional Ethics',4,2,1],
    ['CS405','Advanced Networks',4,3,1], ['CS406','Entrepreneurship',4,2,1],
    ['CS407','Deep Learning',4,3,2], ['CS408','Graduation Project II',4,6,2],
    ['CS409','Robotics',4,3,2], ['CS410','Data Privacy',4,3,2],
    ['CS411','Technology Innovation',4,2,2], ['CS412','Industry Internship',4,3,2],
  ];
  courseRows.forEach((row) => insertCourse.run(...row));

  const insertGroup = db.prepare(
    'INSERT OR IGNORE INTO course_groups (id,course_id,name,instructor_name,day,start_time,end_time,room,capacity) VALUES (?,?,?,?,?,?,?,?,?)'
  );
  const updateGroupRoom = db.prepare(
    'UPDATE course_groups SET room=? WHERE course_id=? AND name=?'
  );
  const courseId = (code) => db.prepare('SELECT id FROM courses WHERE code=?').get(code)?.id;
  const insertPrerequisite = db.prepare(
    'INSERT OR IGNORE INTO course_prerequisites (course_id,prerequisite_course_id) VALUES (?,?)'
  );
  const prerequisiteRows = [
    ['CS101','CS107'], ['CS102','CS108'], ['CS103','CS109'],
    ['CS107','CS201'], ['CS108','CS202'], ['CS109','CS203'],
    ['CS110','CS204'], ['CS112','CS206'],
    ['CS201','CS207'], ['CS202','CS208'], ['CS203','CS209'],
    ['CS204','CS210'], ['CS205','CS211'], ['CS206','CS212'],
    ['CS207','CS301'], ['CS208','CS302'], ['CS209','CS303'],
    ['CS210','CS304'], ['CS211','CS305'], ['CS212','CS306'],
    ['CS301','CS307'], ['CS302','CS308'], ['CS303','CS309'],
    ['CS304','CS310'], ['CS305','CS311'], ['CS306','CS312'],
    ['CS307','CS407'], ['CS308','CS409'], ['CS309','CS410'],
    ['CS310','CS411'], ['CS311','CS412'], ['CS312','CS408'],
  ];
  prerequisiteRows.forEach(([prerequisite, course]) => {
    const prerequisiteId = courseId(prerequisite);
    const courseIdValue = courseId(course);
    if (prerequisiteId && courseIdValue) {
      insertPrerequisite.run(courseIdValue, prerequisiteId);
    }
  });

  const insertResult = db.prepare(
    'INSERT OR IGNORE INTO student_course_results (student_id,course_id,status) VALUES (?,?,?)'
  );
  const demoResults = [
    ['2026001', 'CS101', 'passed'], ['2026001', 'CS102', 'passed'],
    ['2026001', 'CS103', 'passed'], ['2026001', 'CS104', 'passed'],
    ['2026001', 'CS105', 'passed'], ['2026001', 'CS106', 'passed'],
    ['2026001', 'CS107', 'passed'], ['2026001', 'CS108', 'passed'],
    ['2026001', 'CS109', 'passed'], ['2026001', 'CS110', 'passed'],
    ['2026001', 'CS111', 'passed'], ['2026001', 'CS112', 'passed'],
    ['2026002', 'CS101', 'failed'], ['2026002', 'CS102', 'passed'],
    ['2026002', 'CS103', 'passed'], ['2026002', 'CS104', 'passed'],
    ['2026002', 'CS105', 'passed'], ['2026002', 'CS106', 'passed'],
    ['2026002', 'CS107', 'passed'], ['2026002', 'CS108', 'passed'],
    ['2026002', 'CS109', 'passed'], ['2026002', 'CS110', 'passed'],
    ['2026002', 'CS111', 'passed'], ['2026002', 'CS112', 'passed'],
  ];
  demoResults.forEach(([nationalId, code, status]) => {
    const student = db.prepare('SELECT id FROM users WHERE national_id=?').get(nationalId);
    const id = courseId(code);
    if (student && id) insertResult.run(student.id, id, status);
  });

  db.prepare('SELECT * FROM courses').all().forEach((course, courseIndex) => {
    const letters = 'ABCDEFGHIJKLMNO'.split('');
    const periods = [
      ['08:30', '10:30'],
      ['10:30', '12:30'],
      ['12:30', '14:30'],
      ['14:30', '16:30'],
    ];
    const days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday'];
    letters.forEach((letter, letterIndex) => {
      for (let section = 1; section <= 3; section++) {
        const groupIndex = letterIndex * 3 + section;
        const period = periods[(courseIndex + letterIndex + section) % periods.length];
        const day = days[(courseIndex + letterIndex) % days.length];
        const building = 'ABCD'[letterIndex % 4];
        const floor = Math.floor(letterIndex / 4) + 1;
        const room = `${building}-${floor}0${section}`;
        insertGroup.run(
          course.id * 1000 + groupIndex,
          course.id,
          `Group ${letter}${section}`,
          `Dr. ${letter}-${section}`,
          day,
          period[0],
          period[1],
          room,
          35
        );
        updateGroupRoom.run(room, course.id, `Group ${letter}${section}`);
      }
    });
  });
});
seed();

const currentTerm = db.prepare(
  'SELECT term_number FROM academic_period WHERE id=1'
).get().term_number;
const unmarkedStudents = db.prepare(
  'SELECT id,current_semester FROM users WHERE role=? AND semester_selected_term=0'
).all('student');
for (const student of unmarkedStudents) {
  const level = Math.ceil(student.current_semester / 2);
  const semesterInLevel = ((student.current_semester - 1) % 2) + 1;
  const existingRegistrations = db.prepare(`
    SELECT COUNT(*) AS count
    FROM registrations r JOIN courses c ON c.id=r.course_id
    WHERE r.student_id=? AND c.level=? AND c.semester=?
  `).get(student.id, level, semesterInLevel).count;
  if (existingRegistrations > 0) {
    db.prepare('UPDATE users SET semester_selected_term=? WHERE id=?')
      .run(currentTerm, student.id);
  }
}

app.use(helmet());
app.use(cors({ origin: process.env.CORS_ORIGIN || true }));
app.use(express.json({ limit: '100kb' }));

const loginLimiter = rateLimit({ windowMs: 15 * 60 * 1000, limit: 10, standardHeaders: true, legacyHeaders: false });

function auth(requiredRole) {
  return (req, res, next) => {
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : null;
    if (!token) return res.status(401).json({ error: 'يجب تسجيل الدخول' });
    try {
      req.user = jwt.verify(token, JWT_SECRET);
      if (requiredRole && req.user.role !== requiredRole) return res.status(403).json({ error: 'ليس لديك صلاحية' });
      next();
    } catch {
      res.status(401).json({ error: 'الجلسة غير صالحة أو منتهية' });
    }
  };
}

app.get('/api/health', (req, res) => res.json({ ok: true, service: 'ecu-registration-api' }));

app.post('/api/auth/login', loginLimiter, (req, res) => {
  const { nationalId, password } = req.body || {};
  if (!nationalId || !password) return res.status(400).json({ error: 'الرقم القومي وكلمة المرور مطلوبان' });
  const user = db.prepare('SELECT * FROM users WHERE national_id = ?').get(String(nationalId).trim());
  if (!user || !bcrypt.compareSync(String(password), user.password_hash)) {
    return res.status(401).json({ error: 'بيانات الدخول غير صحيحة' });
  }
  const token = jwt.sign({ sub: user.id, role: user.role, name: user.name }, JWT_SECRET, { expiresIn: '8h' });
  res.json({
    token,
    user: {
      id: user.id,
      name: user.name,
      role: user.role,
      level: user.level,
      currentSemester: user.current_semester,
      paid: Boolean(user.paid)
    }
  });
});

app.get('/api/student/catalog', auth('student'), (req, res) => {
  const user = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.sub);
  if (!user.paid) return res.status(402).json({ error: 'المصاريف غير مسددة', paid: false });
  const period = db.prepare('SELECT * FROM academic_period WHERE id=1').get();
  const semesterSelectedThisTerm = user.semester_selected_term === period.term_number;
  const requestedSemester = Number(req.query.semester || user.current_semester || 1);
  if (!Number.isInteger(requestedSemester) || requestedSemester < 1 || requestedSemester > 8) {
    return res.status(400).json({ error: 'Choose a semester from 1 to 8' });
  }
  if (semesterSelectedThisTerm && requestedSemester !== user.current_semester) {
    return res.status(409).json({ error: 'Your semester is locked for this term' });
  }
  const semester = semesterSelectedThisTerm ? user.current_semester : requestedSemester;
  const level = Math.ceil(semester / 2);
  const semesterInLevel = ((semester - 1) % 2) + 1;
  const courses = db.prepare(
    'SELECT c.* FROM courses c WHERE c.level = ? AND c.semester = ? ORDER BY c.code'
  ).all(level, semesterInLevel);

  const rows = courses.map((course) => {
    const groups = db.prepare(
      'SELECT g.*, (SELECT COUNT(*) FROM registrations r WHERE r.group_id=g.id) AS registered_count FROM course_groups g WHERE g.course_id=? ORDER BY g.id'
    ).all(course.id);
    const prerequisites = db.prepare(`
      SELECT prerequisite.id,prerequisite.code,prerequisite.name
      FROM course_prerequisites p
      JOIN courses prerequisite ON prerequisite.id=p.prerequisite_course_id
      WHERE p.course_id=? ORDER BY prerequisite.code
    `).all(course.id);
    const passedIds = new Set(
      db.prepare("SELECT course_id FROM student_course_results WHERE student_id=? AND status='passed'")
        .all(user.id)
        .map((r) => r.course_id)
    );
    const missingPrerequisites = prerequisites
      .filter((p) => !passedIds.has(p.id))
      .map((p) => p.code);
    const unlocks = db.prepare(`
      SELECT unlocked.code,unlocked.name
      FROM course_prerequisites p
      JOIN courses unlocked ON unlocked.id=p.course_id
      WHERE p.prerequisite_course_id=? ORDER BY unlocked.code
    `).all(course.id);
    return {
      ...course,
      groups,
      prerequisites,
      prerequisitesMet: missingPrerequisites.length === 0,
      missingPrerequisites,
      unlocks,
    };
  });
  const registrations = db.prepare(`
    SELECT r.*, c.code,c.name,g.name AS group_name,g.day,g.start_time,g.end_time,g.room
    FROM registrations r JOIN courses c ON c.id=r.course_id JOIN course_groups g ON g.id=r.group_id
    WHERE r.student_id=? AND c.level=? AND c.semester=? ORDER BY c.code
  `).all(user.id, level, semesterInLevel);
  const changeRequests = db.prepare(`
    SELECT r.*, c.code AS course_code, fg.name AS from_group, tg.name AS to_group
    FROM group_change_requests r
    JOIN courses c ON c.id=r.course_id
    JOIN course_groups fg ON fg.id=r.from_group_id
    JOIN course_groups tg ON tg.id=r.to_group_id
    WHERE r.student_id=? ORDER BY r.created_at DESC
  `).all(user.id);
  const history = db.prepare(`
    SELECT c.level,c.semester,c.code,c.name,r.created_at,g.name AS group_name,g.day,g.start_time,g.end_time,g.room
    FROM registrations r
    JOIN courses c ON c.id=r.course_id
    JOIN course_groups g ON g.id=r.group_id
    WHERE r.student_id=? AND NOT (c.level=? AND c.semester=?)
    ORDER BY c.level,c.semester,c.code
  `).all(user.id, level, semesterInLevel);
  const cohortRequests = db.prepare(
    "SELECT * FROM cohort_change_requests WHERE student_id=? ORDER BY created_at DESC"
  ).all(user.id);
  const courseResults = db.prepare(`
    SELECT result.status,c.code,c.name,c.level,c.semester
    FROM student_course_results result JOIN courses c ON c.id=result.course_id
    WHERE result.student_id=?
    ORDER BY c.level,c.semester,c.code
  `).all(user.id);
  const academicSummary = getStudentAcademicSummary(db, user.id);
  const registeredHours = registrations.reduce((sum, r) => sum + Number(r.hours || 3), 0);
  res.json({
    paid: true,
    level,
    semester,
    currentSemester: user.current_semester,
    semesterSelectedThisTerm,
    canSelectSemester: !semesterSelectedThisTerm && Boolean(period.registration_open) && !Boolean(period.term_started),
    termNumber: period.term_number,
    cohort: user.cohort_group,
    suggestedCohort: getSuggestedCohort(db, user.id),
    cgpa: academicSummary.cgpa,
    earnedHours: academicSummary.earnedHours,
    maxCreditHours: academicSummary.maxCreditHours,
    registeredHours,
    courses: rows,
    registrations,
    courseResults,
    changeRequests,
    history,
    cohortRequests,
    registrationOpen: Boolean(period.registration_open),
    termStarted: Boolean(period.term_started)
  });
});

const register = db.transaction((studentId, courseId, groupId) => {
  const student = db.prepare('SELECT * FROM users WHERE id=?').get(studentId);
  if (!student.paid) throw Object.assign(new Error('المصاريف غير مسددة'), { status: 402 });
  const period = db.prepare('SELECT * FROM academic_period WHERE id=1').get();
  if (!period.registration_open || period.term_started) {
    throw Object.assign(new Error('Registration and editing period is closed'), { status: 403 });
  }
  const currentSemester = student.current_semester || 1;
  const studentLevel = Math.ceil(currentSemester / 2);
  const semesterInLevel = ((currentSemester - 1) % 2) + 1;
  const course = db.prepare('SELECT * FROM courses WHERE id=?').get(courseId);
  if (!course || course.level !== studentLevel || course.semester !== semesterInLevel) {
    throw Object.assign(new Error('المادة غير متاحة لمستواك'), { status: 400 });
  }
  const group = db.prepare('SELECT * FROM course_groups WHERE id=? AND course_id=?').get(groupId, courseId);
  if (!group) throw Object.assign(new Error('الجروب غير موجود'), { status: 404 });
  const count = db.prepare('SELECT COUNT(*) AS n FROM registrations WHERE group_id=?').get(groupId).n;
  if (count >= group.capacity) throw Object.assign(new Error('الجروب ممتلئ'), { status: 409 });
  const existing = db.prepare('SELECT id, group_id FROM registrations WHERE student_id=? AND course_id=?').get(studentId, courseId);
  const missingPrereqs = db.prepare(`
    SELECT c.code FROM course_prerequisites p
    JOIN courses c ON c.id = p.prerequisite_course_id
    WHERE p.course_id = ?
      AND p.prerequisite_course_id NOT IN (
        SELECT course_id FROM student_course_results WHERE student_id = ? AND status = 'passed'
      )
  `).all(courseId, studentId);
  if (missingPrereqs.length) {
    throw Object.assign(new Error(`Missing prerequisite: ${missingPrereqs.map((p) => p.code).join(', ')}`), { status: 409 });
  }
  if (!existing) {
    const summary = getStudentAcademicSummary(db, studentId);
    const currentHours = db.prepare(`
      SELECT COALESCE(SUM(c.hours), 0) AS total
      FROM registrations r JOIN courses c ON c.id = r.course_id
      WHERE r.student_id = ? AND c.level = ? AND c.semester = ?
    `).get(studentId, studentLevel, semesterInLevel).total;
    if (currentHours + (course.hours || 3) > summary.maxCreditHours) {
      throw Object.assign(new Error(`Credit hour limit (${summary.maxCreditHours} hrs) exceeded`), { status: 409 });
    }
    const conflicts = db.prepare(`
      SELECT c.code,g.day,g.start_time,g.end_time
      FROM registrations r
      JOIN courses c ON c.id=r.course_id
      JOIN course_groups g ON g.id=r.group_id
      WHERE r.student_id=? AND r.course_id<>? AND g.day=? AND g.start_time < ? AND g.end_time > ?
    `).all(studentId, courseId, group.day, group.end_time, group.start_time);
    if (conflicts.length) throw Object.assign(new Error(`Schedule conflict with ${conflicts[0].code}`), { status: 409 });
    db.prepare('INSERT INTO registrations (student_id,course_id,group_id) VALUES (?,?,?)').run(studentId, courseId, groupId);
  } else {
    const conflicts = db.prepare(`
      SELECT c.code,g.day,g.start_time,g.end_time
      FROM registrations r
      JOIN courses c ON c.id=r.course_id
      JOIN course_groups g ON g.id=r.group_id
      WHERE r.student_id=? AND r.course_id<>? AND g.day=? AND g.start_time < ? AND g.end_time > ?
    `).all(studentId, courseId, group.day, group.end_time, group.start_time);
    if (conflicts.length) throw Object.assign(new Error(`Schedule conflict with ${conflicts[0].code}`), { status: 409 });
    db.prepare('UPDATE registrations SET group_id=? WHERE id=?').run(groupId, existing.id);
  }
  return db.prepare(`
    SELECT r.*, g.name AS group_name,g.day,g.start_time,g.end_time,g.room
    FROM registrations r JOIN course_groups g ON g.id=r.group_id WHERE r.student_id=? AND r.course_id=?`
  ).get(studentId, courseId);
});

app.post('/api/student/register', auth('student'), (req, res) => {
  const courseId = Number(req.body?.courseId);
  const groupId = Number(req.body?.groupId);
  if (!Number.isInteger(courseId) || !Number.isInteger(groupId)) return res.status(400).json({ error: 'بيانات التسجيل غير مكتملة' });
  try { res.json({ ok: true, registration: register(req.user.sub, courseId, groupId) }); }
  catch (error) { res.status(error.status || 500).json({ error: error.message }); }
});

app.post('/api/student/select-cohort', auth('student'), (req, res) => {
  const student = db.prepare('SELECT * FROM users WHERE id=?').get(req.user.sub);
  if (!student.paid) return res.status(402).json({ error: 'Fees are not paid' });
  const period = db.prepare('SELECT * FROM academic_period WHERE id=1').get();
  if (!period.registration_open || period.term_started) {
    return res.status(403).json({ error: 'Registration and editing period is closed' });
  }
  const semester = Number(req.body?.semester || student.current_semester);
  if (!Number.isInteger(semester) || semester < 1 || semester > 8) {
    return res.status(400).json({ error: 'Choose a semester from 1 to 8' });
  }
  if (
    student.semester_selected_term === period.term_number &&
    semester !== student.current_semester
  ) {
    return res.status(409).json({ error: 'Your semester is locked for this term' });
  }
  const level = Math.ceil(semester / 2);
  const semesterInLevel = ((semester - 1) % 2) + 1;
  const cohort = String(req.body?.cohort || '').trim();
  if (!/^Group [A-O][1-3]$/.test(cohort)) {
    return res.status(400).json({ error: 'Choose a group from A1 to O3' });
  }
  const courses = db.prepare(
    'SELECT id FROM courses WHERE level=? AND semester=?'
  ).all(level, semesterInLevel);
  if (!courses.length) return res.status(404).json({ error: 'No courses found for this semester' });

  const selectedGroups = courses.map((course) => db.prepare(
    'SELECT * FROM course_groups WHERE course_id=? AND name=?'
  ).get(course.id, cohort)).filter(Boolean);

  if (selectedGroups.length !== courses.length) {
    return res.status(409).json({ error: 'Group is not fully configured for this semester' });
  }

  db.transaction(() => {
    db.prepare('DELETE FROM registrations WHERE student_id=? AND course_id IN (SELECT id FROM courses WHERE level=? AND semester=?)')
      .run(student.id, level, semesterInLevel);
    db.prepare(`
      UPDATE users
      SET cohort_group=?,current_semester=?,level=?,semester_selected_term=?
      WHERE id=?
    `).run(cohort, semester, level, period.term_number, student.id);
    const insert = db.prepare(
      'INSERT INTO registrations (student_id,course_id,group_id) VALUES (?,?,?)'
    );
    selectedGroups.forEach((group) => insert.run(student.id, group.course_id, group.id));
  })();

  res.json({
    ok: true,
    cohort,
    semester,
    termNumber: period.term_number,
    registeredCourses: selectedGroups.length
  });
});

app.post('/api/student/request-cohort-change', auth('student'), (req, res) => {
  const student = db.prepare('SELECT * FROM users WHERE id=?').get(req.user.sub);
  if (!student.paid) return res.status(402).json({ error: 'Fees are not paid' });
  if (!student.cohort_group) {
    return res.status(409).json({ error: 'Select a group before requesting a cohort change' });
  }
  const period = db.prepare('SELECT * FROM academic_period WHERE id=1').get();
  const semester = Number(req.body?.semester || student.current_semester);
  if (!Number.isInteger(semester) || semester < 1 || semester > 8) {
    return res.status(400).json({ error: 'Choose a semester from 1 to 8' });
  }
  if (
    student.semester_selected_term === period.term_number &&
    semester !== student.current_semester
  ) {
    return res.status(409).json({ error: 'Your semester is locked for this term' });
  }
  const cohort = String(req.body?.cohort || '').trim();
  if (!/^Group [A-O][1-3]$/.test(cohort)) {
    return res.status(400).json({ error: 'Choose a valid cohort' });
  }
  if (cohort === student.cohort_group) {
    return res.status(409).json({ error: 'You are already assigned to this cohort' });
  }
  const pending = db.prepare(
    "SELECT id FROM cohort_change_requests WHERE student_id=? AND semester=? AND status='pending'"
  ).get(student.id, semester);
  if (pending) return res.status(409).json({ error: 'A cohort change request is already pending' });
  const result = db.prepare(`
    INSERT INTO cohort_change_requests (student_id,semester,from_cohort,to_cohort,reason)
    VALUES (?,?,?,?,?)
  `).run(student.id, semester, student.cohort_group, cohort, String(req.body?.reason || '').trim().slice(0,300));
  res.status(201).json({ ok: true, requestId: result.lastInsertRowid });
});

app.post('/api/instructor/cohort-change/:id/approve', auth('instructor'), (req, res) => {
  const request = db.prepare(
    "SELECT * FROM cohort_change_requests WHERE id=? AND status='pending'"
  ).get(Number(req.params.id));
  if (!request) return res.status(404).json({ error: 'Pending cohort request not found' });
  const level = Math.ceil(request.semester / 2);
  const semesterInLevel = ((request.semester - 1) % 2) + 1;
  const courses = db.prepare(
    'SELECT id FROM courses WHERE level=? AND semester=?'
  ).all(level, semesterInLevel);
  db.transaction(() => {
    db.prepare('DELETE FROM registrations WHERE student_id=? AND course_id IN (SELECT id FROM courses WHERE level=? AND semester=?)')
      .run(request.student_id, level, semesterInLevel);
    const insert = db.prepare(
      'INSERT INTO registrations (student_id,course_id,group_id) VALUES (?,?,?)'
    );
    courses.forEach((course) => {
      const group = db.prepare(
        'SELECT * FROM course_groups WHERE course_id=? AND name=?'
      ).get(course.id, request.to_cohort);
      if (group) insert.run(request.student_id, course.id, group.id);
    });
    db.prepare('UPDATE users SET cohort_group=? WHERE id=?').run(request.to_cohort, request.student_id);
    db.prepare(
      "UPDATE cohort_change_requests SET status='approved',decided_at=CURRENT_TIMESTAMP WHERE id=?"
    ).run(request.id);
  })();
  res.json({ ok: true, approved: true });
});

app.post('/api/instructor/cohort-change/:id/reject', auth('instructor'), (req, res) => {
  const request = db.prepare(
    "SELECT * FROM cohort_change_requests WHERE id=? AND status='pending'"
  ).get(Number(req.params.id));
  if (!request) return res.status(404).json({ error: 'Pending cohort request not found' });
  db.prepare(
    "UPDATE cohort_change_requests SET status='rejected',decided_at=CURRENT_TIMESTAMP WHERE id=?"
  ).run(request.id);
  res.json({ ok: true, rejected: true });
});

app.post('/api/instructor/period', auth('instructor'), (req, res) => {
  const registrationOpen = Boolean(req.body?.registrationOpen);
  const termStarted = Boolean(req.body?.termStarted);
  const period = db.prepare('SELECT * FROM academic_period WHERE id=1').get();
  const endedTerm = period.term_started && !termStarted;

  if (endedTerm) {
    db.transaction(() => {
      const students = db.prepare(
        'SELECT id,current_semester FROM users WHERE role=?'
      ).all('student');
      for (const student of students) {
        const level = Math.ceil(student.current_semester / 2);
        const semesterInLevel = ((student.current_semester - 1) % 2) + 1;
        const courseCount = db.prepare(
          'SELECT COUNT(*) AS count FROM courses WHERE level=? AND semester=?'
        ).get(level, semesterInLevel).count;
        const passedCount = db.prepare(`
          SELECT COUNT(*) AS count
          FROM student_course_results result
          JOIN courses c ON c.id=result.course_id
          WHERE result.student_id=? AND result.status='passed'
            AND c.level=? AND c.semester=?
        `).get(student.id, level, semesterInLevel).count;
        const nextSemester = courseCount > 0 && passedCount === courseCount
          ? Math.min(student.current_semester + 1, 8)
          : student.current_semester;
        db.prepare('UPDATE users SET current_semester=?,level=? WHERE id=?')
          .run(nextSemester, Math.ceil(nextSemester / 2), student.id);
      }
      db.prepare(`
        UPDATE academic_period
        SET registration_open=?,term_started=0,term_number=term_number+1
        WHERE id=1
      `).run(registrationOpen ? 1 : 0);
    })();
  } else {
    db.prepare(
      'UPDATE academic_period SET registration_open=?,term_started=? WHERE id=1'
    ).run(registrationOpen ? 1 : 0, termStarted ? 1 : 0);
  }
  const updatedPeriod = db.prepare('SELECT * FROM academic_period WHERE id=1').get();
  res.json({
    ok: true,
    registrationOpen: Boolean(updatedPeriod.registration_open),
    termStarted: Boolean(updatedPeriod.term_started),
    termNumber: updatedPeriod.term_number
  });
});

app.post('/api/instructor/student/:id/semester', auth('instructor'), (req, res) => {
  const studentId = Number(req.params.id);
  const semester = Number(req.body?.semester);
  if (!Number.isInteger(studentId) || !Number.isInteger(semester) || semester < 1 || semester > 8) {
    return res.status(400).json({ error: 'Choose a student and semester from 1 to 8' });
  }
  const student = db.prepare(
    'SELECT id FROM users WHERE id=? AND role=?'
  ).get(studentId, 'student');
  if (!student) return res.status(404).json({ error: 'Student not found' });
  const period = db.prepare('SELECT term_number FROM academic_period WHERE id=1').get();
  db.prepare(`
    UPDATE users
    SET current_semester=?,level=?,semester_selected_term=?
    WHERE id=?
  `).run(semester, Math.ceil(semester / 2), period.term_number, studentId);
  res.json({ ok: true, studentId, semester, termNumber: period.term_number });
});

app.post('/api/student/request-change', auth('student'), (req, res) => {
  const student = db.prepare('SELECT paid FROM users WHERE id=?').get(req.user.sub);
  if (!student || !student.paid) return res.status(402).json({ error: 'Fees are not paid' });
  const courseId = Number(req.body?.courseId);
  const groupId = Number(req.body?.groupId);
  const reason = String(req.body?.reason || '').trim().slice(0, 300);
  if (!Number.isInteger(courseId) || !Number.isInteger(groupId)) {
    return res.status(400).json({ error: 'Course and group are required' });
  }
  const existing = db.prepare(
    'SELECT * FROM registrations WHERE student_id=? AND course_id=?'
  ).get(req.user.sub, courseId);
  if (!existing) return res.status(404).json({ error: 'The course is not registered' });
  if (existing.group_id === groupId) return res.status(409).json({ error: 'This is already your assigned group' });
  const target = db.prepare(
    'SELECT * FROM course_groups WHERE id=? AND course_id=?'
  ).get(groupId, courseId);
  if (!target) return res.status(404).json({ error: 'Group not found' });
  const count = db.prepare('SELECT COUNT(*) AS n FROM registrations WHERE group_id=?').get(groupId).n;
  if (count >= target.capacity) return res.status(409).json({ error: 'Group is full' });
  const pending = db.prepare(
    "SELECT id FROM group_change_requests WHERE student_id=? AND course_id=? AND status='pending'"
  ).get(req.user.sub, courseId);
  if (pending) return res.status(409).json({ error: 'A change request is already pending for this course' });
  const conflicts = db.prepare(`
    SELECT c.code
    FROM registrations r
    JOIN courses c ON c.id=r.course_id
    JOIN course_groups g ON g.id=r.group_id
    WHERE r.student_id=? AND r.course_id<>? AND g.day=? AND g.start_time < ? AND g.end_time > ?
  `).all(req.user.sub, courseId, target.day, target.end_time, target.start_time);
  if (conflicts.length) return res.status(409).json({ error: `Schedule conflict with ${conflicts[0].code}` });
  const result = db.prepare(`
    INSERT INTO group_change_requests (student_id,course_id,from_group_id,to_group_id,reason)
    VALUES (?,?,?,?,?)
  `).run(req.user.sub, courseId, existing.group_id, groupId, reason);
  res.status(201).json({ ok: true, requestId: result.lastInsertRowid });
});

app.post('/api/instructor/change-request/:id/approve', auth('instructor'), (req, res) => {
  const requestId = Number(req.params.id);
  const request = db.prepare(
    "SELECT * FROM group_change_requests WHERE id=? AND status='pending'"
  ).get(requestId);
  if (!request) return res.status(404).json({ error: 'Pending request not found' });
  const targetCount = db.prepare(
    'SELECT COUNT(*) AS n FROM registrations WHERE group_id=?'
  ).get(request.to_group_id).n;
  const target = db.prepare('SELECT * FROM course_groups WHERE id=?').get(request.to_group_id);
  if (!target) return res.status(404).json({ error: 'Target group not found' });
  if (targetCount >= target.capacity) return res.status(409).json({ error: 'Target group is full' });
  const conflicts = db.prepare(`
    SELECT c.code
    FROM registrations r
    JOIN courses c ON c.id=r.course_id
    JOIN course_groups g ON g.id=r.group_id
    WHERE r.student_id=? AND r.course_id<>? AND g.day=? AND g.start_time < ? AND g.end_time > ?
  `).all(request.student_id, request.course_id, target.day, target.end_time, target.start_time);
  if (conflicts.length) return res.status(409).json({ error: `Schedule conflict with ${conflicts[0].code}` });
  db.transaction(() => {
    db.prepare(
      'UPDATE registrations SET group_id=? WHERE student_id=? AND course_id=?'
    ).run(request.to_group_id, request.student_id, request.course_id);
    db.prepare(
      "UPDATE group_change_requests SET status='approved',decided_at=CURRENT_TIMESTAMP WHERE id=?"
    ).run(requestId);
  })();
  res.json({ ok: true, approved: true });
});

app.post('/api/instructor/change-request/:id/reject', auth('instructor'), (req, res) => {
  const requestId = Number(req.params.id);
  const request = db.prepare(
    "SELECT * FROM group_change_requests WHERE id=? AND status='pending'"
  ).get(requestId);
  if (!request) return res.status(404).json({ error: 'Pending request not found' });
  db.prepare(
    "UPDATE group_change_requests SET status='rejected',decided_at=CURRENT_TIMESTAMP WHERE id=?"
  ).run(requestId);
  res.json({ ok: true, rejected: true });
});

app.get('/api/instructor/overview', auth('instructor'), (req, res) => {
  const courses = db.prepare(`
    SELECT c.id,c.code,c.name,c.level,g.id AS group_id,g.name AS group_name,g.day,g.start_time,g.end_time,g.room,g.capacity,
      COUNT(r.id) AS registered_count
    FROM courses c JOIN course_groups g ON g.course_id=c.id LEFT JOIN registrations r ON r.group_id=g.id
    GROUP BY c.id,g.id ORDER BY c.level,c.code,g.id
  `).all();
  const students = db.prepare(
    'SELECT id,national_id,name,level,paid,current_semester,semester_selected_term FROM users WHERE role=? ORDER BY level,name'
  ).all('student');
  const changeRequests = db.prepare(`
    SELECT r.*, u.name AS student_name,u.national_id,c.code AS course_code,
           fg.name AS from_group,tg.name AS to_group
    FROM group_change_requests r
    JOIN users u ON u.id=r.student_id
    JOIN courses c ON c.id=r.course_id
    JOIN course_groups fg ON fg.id=r.from_group_id
    JOIN course_groups tg ON tg.id=r.to_group_id
    WHERE r.status='pending'
    ORDER BY r.created_at
  `).all();
  const cohortRequests = db.prepare(`
    SELECT r.*,u.name AS student_name,u.national_id
    FROM cohort_change_requests r
    JOIN users u ON u.id=r.student_id
    WHERE r.status='pending'
    ORDER BY r.created_at
  `).all();
  const period = db.prepare('SELECT * FROM academic_period WHERE id=1').get();
  res.json({
    courses,
    students,
    changeRequests,
    cohortRequests,
    registrationOpen: Boolean(period.registration_open),
    termStarted: Boolean(period.term_started),
    termNumber: period.term_number
  });
});

initAcademicFeatures({ app, db, auth });

const server = app.listen(PORT, '0.0.0.0', () => console.log(`ECU API listening on http://0.0.0.0:${PORT}`));

module.exports = { app, db, server };
