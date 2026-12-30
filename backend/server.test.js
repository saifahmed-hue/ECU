const test = require('node:test');
const { after } = require('node:test');
const assert = require('node:assert/strict');

process.env.JWT_SECRET = 'test-secret';
process.env.PORT = '3101';
process.env.DATABASE_PATH = ':memory:';
const { db, server } = require('./server');
const baseUrl = 'http://127.0.0.1:3101';

after(async () => {
  await new Promise((resolve) => server.close(resolve));
  db.close();
});

async function login(nationalId, password) {
  const response = await fetch(`${baseUrl}/api/auth/login`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ nationalId, password }),
  });
  assert.equal(response.status, 200);
  return response.json();
}

async function getCatalog(token, semester) {
  const query = semester == null ? '' : `?semester=${semester}`;
  return fetch(`${baseUrl}/api/student/catalog${query}`, {
    headers: { authorization: `Bearer ${token}` },
  });
}

test('health endpoint is available', async () => {
  const response = await fetch(`${baseUrl}/api/health`);
  assert.equal(response.status, 200);
  assert.equal((await response.json()).ok, true);
});

test('student selects one semester and sees demo progress and room data', async () => {
  const student = await login('2026001', 'Student123!');
  assert.equal(student.user.role, 'student');

  const initialCatalog = await getCatalog(student.token);
  assert.equal(initialCatalog.status, 200);
  const initialData = await initialCatalog.json();
  assert.equal(initialData.paid, true);
  assert.equal(initialData.canSelectSemester, true);
  assert.equal(initialData.courses.length, 6);
  assert.equal(initialData.registrations.length, 0);
  assert.ok(initialData.courseResults.some(
    (result) => result.code === 'CS101' && result.status === 'passed',
  ));

  const dataStructures = initialData.courses.find(
    (course) => course.code === 'CS201',
  );
  assert.ok(dataStructures.prerequisites.some(
    (course) => course.code === 'CS107',
  ));
  assert.equal(
    dataStructures.groups.find((group) => group.name === 'Group A1').room,
    'A-101',
  );
  assert.equal(
    dataStructures.groups.find((group) => group.name === 'Group E1').room,
    'A-201',
  );
  assert.ok(dataStructures.unlocks.some((course) => course.code === 'CS207'));

  const selection = await fetch(`${baseUrl}/api/student/select-cohort`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${student.token}`,
    },
    body: JSON.stringify({
      semester: initialData.currentSemester,
      cohort: 'Group A1',
    }),
  });
  assert.equal(selection.status, 200);

  const selectedCatalog = await getCatalog(student.token);
  const selectedData = await selectedCatalog.json();
  assert.equal(selectedData.semesterSelectedThisTerm, true);
  assert.equal(selectedData.registrations.length, 6);

  const changedSemester = await getCatalog(
    student.token,
    initialData.currentSemester + 1,
  );
  assert.equal(changedSemester.status, 409);
});

test('student can request a group change and instructor can correct semester', async () => {
  const student = await login('2026002', 'Student123!');
  let catalog = await getCatalog(student.token);
  let data = await catalog.json();
  const currentSemester = data.currentSemester;
  const currentCohort = data.cohort || 'Group A1';
  if (!data.semesterSelectedThisTerm) {
    const selection = await fetch(`${baseUrl}/api/student/select-cohort`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: `Bearer ${student.token}`,
      },
      body: JSON.stringify({ semester: currentSemester, cohort: currentCohort }),
    });
    assert.equal(selection.status, 200);
    catalog = await getCatalog(student.token);
    data = await catalog.json();
  }
  const course = data.courses[0];
  const current = data.registrations.find((row) => row.course_id === course.id);
  let pendingRequestBody;
  for (const target of course.groups) {
    if (target.id === current.group_id) continue;
    const request = await fetch(`${baseUrl}/api/student/request-change`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: `Bearer ${student.token}`,
      },
      body: JSON.stringify({
        courseId: course.id,
        groupId: target.id,
        reason: 'Preferred timetable',
      }),
    });
    if (request.status === 201) {
      pendingRequestBody = await request.json();
      break;
    }
  }
  assert.ok(pendingRequestBody);

  const instructor = await login('inst1', 'Instructor123!');
  const overview = await fetch(`${baseUrl}/api/instructor/overview`, {
    headers: { authorization: `Bearer ${instructor.token}` },
  });
  const overviewData = await overview.json();
  const pending = overviewData.changeRequests.find(
    (row) => row.student_id === student.user.id,
  );
  assert.ok(pending);
  const approval = await fetch(
    `${baseUrl}/api/instructor/change-request/${pending.id}/approve`,
    {
      method: 'POST',
      headers: { authorization: `Bearer ${instructor.token}` },
    },
  );
  assert.equal(approval.status, 200);

  const correction = await fetch(
    `${baseUrl}/api/instructor/student/${student.user.id}/semester`,
    {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: `Bearer ${instructor.token}`,
      },
      body: JSON.stringify({ semester: 4 }),
    },
  );
  assert.equal(correction.status, 200);
  const correctedCatalog = await getCatalog(student.token);
  const correctedData = await correctedCatalog.json();
  assert.equal(correctedData.currentSemester, 4);
  assert.equal(correctedData.semesterSelectedThisTerm, true);
});

test('ending a term advances students who passed every course', async () => {
  const student = await login('2026001', 'Student123!');
  const catalog = await getCatalog(student.token);
  const data = await catalog.json();
  const selection = await fetch(`${baseUrl}/api/student/select-cohort`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${student.token}`,
    },
    body: JSON.stringify({
      semester: data.currentSemester,
      cohort: 'Group A1',
    }),
  });
  assert.equal(selection.status, 200);

  const level = Math.ceil(data.currentSemester / 2);
  const semesterInLevel = ((data.currentSemester - 1) % 2) + 1;
  const courses = db.prepare(
    'SELECT id FROM courses WHERE level=? AND semester=?',
  ).all(level, semesterInLevel);
  const passedResult = db.prepare(`
    INSERT OR REPLACE INTO student_course_results (student_id,course_id,status)
    VALUES (?,?,?)
  `);
  courses.forEach((course) => passedResult.run(student.user.id, course.id, 'passed'));

  const instructor = await login('inst1', 'Instructor123!');
  const start = await fetch(`${baseUrl}/api/instructor/period`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${instructor.token}`,
    },
    body: JSON.stringify({ registrationOpen: false, termStarted: true }),
  });
  assert.equal(start.status, 200);
  const end = await fetch(`${baseUrl}/api/instructor/period`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${instructor.token}`,
    },
    body: JSON.stringify({ registrationOpen: true, termStarted: false }),
  });
  assert.equal(end.status, 200);

  const nextTermCatalog = await getCatalog(student.token);
  const nextTermData = await nextTermCatalog.json();
  assert.equal(nextTermData.currentSemester, data.currentSemester + 1);
  assert.equal(nextTermData.semesterSelectedThisTerm, false);
  assert.equal(nextTermData.canSelectSemester, true);
});

test('backend rejects unpaid or missing-cohort change requests and closed-period register', async () => {
  const unpaid = await login('2026003', 'Student123!');
  const unpaidChange = await fetch(`${baseUrl}/api/student/request-cohort-change`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${unpaid.token}`,
    },
    body: JSON.stringify({ semester: 5, cohort: 'Group A1', reason: 'test' }),
  });
  assert.equal(unpaidChange.status, 402);

  const student = await login('2026001', 'Student123!');
  db.prepare('UPDATE users SET cohort_group=NULL WHERE id=?').run(student.user.id);
  const noCohortChange = await fetch(`${baseUrl}/api/student/request-cohort-change`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${student.token}`,
    },
    body: JSON.stringify({ semester: 3, cohort: 'Group B1', reason: 'test' }),
  });
  assert.equal(noCohortChange.status, 409);

  const instructor = await login('inst1', 'Instructor123!');
  const closePeriod = await fetch(`${baseUrl}/api/instructor/period`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${instructor.token}`,
    },
    body: JSON.stringify({ registrationOpen: false, termStarted: false }),
  });
  assert.equal(closePeriod.status, 200);

  const closedRegister = await fetch(`${baseUrl}/api/student/register`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${student.token}`,
    },
    body: JSON.stringify({ courseId: 1, groupId: 1 }),
  });
  assert.equal(closedRegister.status, 403);

  // Re-open registration for remaining tests
  await fetch(`${baseUrl}/api/instructor/period`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${instructor.token}`,
    },
    body: JSON.stringify({ registrationOpen: true, termStarted: false }),
  });
});

test('academic features: grades, attendance, TA schedule, office hours, roster, requests, exams, proctoring, advising', async () => {
  const instructor = await login('inst1', 'Instructor123!');
  const student = await login('2026001', 'Student123!');

  // Suggested cohort & catalog GPA fields
  const catRes = await getCatalog(student.token);
  assert.equal(catRes.status, 200);
  const cat = await catRes.json();
  assert.ok(cat.suggestedCohort && cat.suggestedCohort.startsWith('Group '));
  assert.ok(typeof cat.cgpa === 'number');
  assert.ok(cat.maxCreditHours >= 15);

  // 1. Grades & GPA
  const courseId = cat.courses[0].id;
  const gradeRes = await fetch(`${baseUrl}/api/instructor/grades`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${instructor.token}` },
    body: JSON.stringify({ studentId: student.user.id, courseId, coursework: 28, practical: 18, finalExam: 45 }),
  });
  assert.equal(gradeRes.status, 200);
  const studentGrades = await fetch(`${baseUrl}/api/student/grades`, {
    headers: { authorization: `Bearer ${student.token}` },
  });
  assert.equal(studentGrades.status, 200);
  const gradesJson = await studentGrades.json();
  assert.ok(gradesJson.cgpa > 0);

  // 2. Attendance
  const groupId = cat.courses[0].groups[0].id;
  const attRes = await fetch(`${baseUrl}/api/instructor/attendance`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${instructor.token}` },
    body: JSON.stringify({
      groupId,
      sessionDate: '2026-10-15',
      entries: [{ studentId: student.user.id, status: 'absent' }],
    }),
  });
  assert.equal(attRes.status, 200);
  const studentAtt = await fetch(`${baseUrl}/api/student/attendance`, {
    headers: { authorization: `Bearer ${student.token}` },
  });
  assert.equal(studentAtt.status, 200);
  assert.equal((await studentAtt.json()).summary[0].absent, 1);

  // 3. TA Teaching Schedule
  const taSched = await fetch(`${baseUrl}/api/instructor/teaching-schedule`, {
    headers: { authorization: `Bearer ${instructor.token}` },
  });
  assert.equal(taSched.status, 200);
  assert.ok((await taSched.json()).assignments.length > 0);

  // 4. Office hours & booking
  const ohRes = await fetch(`${baseUrl}/api/office-hours`, {
    headers: { authorization: `Bearer ${student.token}` },
  });
  const ohData = await ohRes.json();
  assert.ok(ohData.slots.length > 0);
  const bookRes = await fetch(`${baseUrl}/api/student/office-hours/book`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${student.token}` },
    body: JSON.stringify({ officeHourId: ohData.slots[0].id, bookingDate: '2026-10-20', topic: 'Lab 2 help' }),
  });
  assert.equal(bookRes.status, 201);

  // 5. Roster CSV
  const rosterCsv = await fetch(`${baseUrl}/api/instructor/roster/${groupId}?format=csv`, {
    headers: { authorization: `Bearer ${instructor.token}` },
  });
  assert.equal(rosterCsv.status, 200);
  assert.ok((await rosterCsv.text()).startsWith('National ID,Name'));

  // 7. Excuse request -> approve updates attendance
  const reqRes = await fetch(`${baseUrl}/api/student/requests`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${student.token}` },
    body: JSON.stringify({ courseId, requestType: 'excuse', sessionDate: '2026-10-15', reason: 'Medical' }),
  });
  assert.equal(reqRes.status, 201);
  const reqId = (await reqRes.json()).id;
  const appReq = await fetch(`${baseUrl}/api/instructor/student-requests/${reqId}/approve`, {
    method: 'POST',
    headers: { authorization: `Bearer ${instructor.token}` },
  });
  assert.equal(appReq.status, 200);

  // 8 & 9. Exams & Proctoring
  const examsRes = await fetch(`${baseUrl}/api/student/exams`, {
    headers: { authorization: `Bearer ${student.token}` },
  });
  assert.equal(examsRes.status, 200);
  const procRes = await fetch(`${baseUrl}/api/instructor/proctoring`, {
    headers: { authorization: `Bearer ${instructor.token}` },
  });
  assert.equal(procRes.status, 200);
  assert.ok((await procRes.json()).assignments.length > 0);

  // 10. Advising
  const advRes = await fetch(`${baseUrl}/api/instructor/advising`, {
    headers: { authorization: `Bearer ${instructor.token}` },
  });
  assert.equal(advRes.status, 200);
  const noteRes = await fetch(`${baseUrl}/api/instructor/advising/${student.user.id}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${instructor.token}` },
    body: JSON.stringify({ note: 'Good progress', recommendedCourses: 'CS201' }),
  });
  assert.equal(noteRes.status, 201);
});
