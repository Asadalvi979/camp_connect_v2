import { actions } from './functions/campus/actions.mjs';
import { db, Timestamp } from './functions/campus/database.mjs';

export const people = [
  {
    key: 'student',
    name: 'Areeba Khan',
    category: 'Student',
    semester: 2,
    cmsId: 'F24-BSSE-9001',
    department: 'Software Engineering',
    bio: 'Learning Flutter and looking for a friendly study group.',
    skills: 'Flutter, Dart, UI design',
  },
  {
    key: 'senior',
    name: 'Hamza Ahmed',
    category: 'Student',
    semester: 6,
    cmsId: 'F22-BSCS-9002',
    department: 'Computer Science',
    bio: 'Happy to help juniors with programming and project planning.',
    skills: 'Python, Supabase, mentoring',
  },
  {
    key: 'alumni',
    name: 'Sara Malik',
    category: 'Alumni',
    semester: null,
    cmsId: 'F19-BSSE-9003',
    department: 'Software Engineering',
    degree: 'BSSE',
    graduationYear: '2023',
    bio: 'Graduate software engineer offering career and portfolio advice.',
    skills: 'Flutter, interviews, portfolios',
    company: 'Demo Software Studio',
    jobTitle: 'Software Engineer',
  },
  {
    key: 'pending',
    name: 'Bilal Hassan',
    category: 'Alumni',
    semester: null,
    cmsId: 'F20-BSCS-9004',
    department: 'Computer Science',
    degree: 'BSCS',
    graduationYear: '2024',
    status: 'Pending Admin Review',
    bio: 'Demo alumni application awaiting administrator approval.',
    skills: 'Web development',
  },
  {
    key: 'suspended',
    name: 'Zain Ali',
    category: 'Student',
    semester: 3,
    cmsId: 'F24-BSAI-9005',
    department: 'Artificial Intelligence',
    bio: 'Demo account for reviewing restricted access.',
    skills: 'Python',
  },
  { key: 'admin', name: 'Demo Administrator', admin: true },
].map((p, i) => ({
  ...p,
  uid: '00000000-0000-4000-8000-' + String(i + 1).padStart(12, '0'),
  email: `${p.key}@${p.category==='Student'?'student.riphahsahiwal.edu.pk':'campconnect.test'}`,
}));
const person = (key) => people.find((p) => p.key === key);

export async function seedCampus(createIdentity) {
  const marker = db.doc('demoSeeds/supabase-v1');
  if ((await marker.get()).exists) return false;
  const sessions=new Map();
  for (const p of people) {
    sessions.set(p.uid,await createIdentity(p));
    if (p.admin) continue;
    const fields = {
      name: p.name,
      category: p.category,
      semester: p.semester,
      degree: p.degree || '',
      graduationYear: p.graduationYear || null,
      department: p.department,
      bio: p.bio,
      skills: p.skills,
      company: p.company || '',
      jobTitle: p.jobTitle || '',
    };
    await db.doc('accounts/' + p.uid).update({...fields,mentorshipAvailable:true});
    await db.doc('profiles/' + p.uid).set(fields);
  }
  const call = (name, key, data) => {
    const p = person(key);
    return actions.get(name)({
      auth: { uid: p.uid, sessionId:sessions.get(p.uid), email: p.email, emailConfirmed: true, token: { admin: !!p.admin } },
      data,
    });
  };
  const communities = [];
  for (const [i, name] of ['Demo Flutter Lab', 'Demo Career Circle', 'Demo Campus Life'].entries()) {
    const c = await call('createCommunity', 'admin', {
      rules:'Follow the Community Guidelines.',categoryId:'08000000-0000-4000-8000-000000000052',audience:'Campus',privacy:'General',
      name,
      description: [
        'Build Flutter apps, ask questions and join study sessions.',
        'Discuss portfolios, internships and career preparation.',
        'Share campus activities and meet other students.',
      ][i],
      operationId: `demo-review-community-${i}`,
    });
    communities.push(c.id);
    for (const who of ['student', 'senior', 'alumni']) {
      await call('setCommunityMembership', who, { communityId: c.id, join: true });
    }
  }
  const posts = [
    [
      'student',
      communities[0],
      'Weekly Flutter study circle',
      'Let’s review navigation and form validation together. Bring one question and a small example.',
    ],
    [
      'senior',
      communities[0],
      'How to structure your first project',
      'Start with a small working flow, then separate screens, state and data access. Share your progress here.',
    ],
    [
      'alumni',
      communities[1],
      'Portfolio review checklist',
      'Show the problem, your contribution, screenshots and a short README. A clear small project is a great start.',
    ],
    [
      'alumni',
      communities[2],
      'Demo moderation practice',
      'This harmless sample post is reported so administrators can practice reviewing and dismissing a report.',
    ],
  ];
  const postIds = [];
  for (const [i, [who, communityId, title, content]] of posts.entries()) {
    postIds.push(
      (await call('publishPost', who, { communityId, title, content, operationId: `demo-review-post-${i}` }))
        .postId,
    );
  }
  await call('addComment', 'senior', {
    communityId: communities[0],
    postId: postIds[0],
    content: 'I can help with Supabase setup and debugging. Count me in!',
    operationId: 'demo-review-comment',
  });
  await call('setPostReaction', 'alumni', { communityId: communities[0], postId: postIds[0], helpful: true });
  await call('reportPost', 'student', {
    communityId: communities[2],
    postId: postIds[3],
    reason: 'Demo review: practice dismissing a report.',
  });
  async function mentorship(from, to, accept = false) {
    const {id} = await call('requestMentorship', from, {
      mentorId: person(to).uid,
      categoryId:'08000000-0000-4000-8000-000000000053',subject:'Career preparation',
      purpose:'Plan my final-year project.',guidance:'Review my proposed milestones.',
    });
    if (accept) await call('respondMentorship', to, { id, revision:1, action: 'accept' });
  }
  await mentorship('student', 'alumni', true);
  await mentorship('senior', 'alumni');
  const chat = await call('openConversation', 'student', { peerId: person('alumni').uid });
  await call('sendMessage', 'student', {
    id: chat.id,
    content: 'Hello Sara! Could you review my project idea?',
    operationId: 'demo-review-hello',
  });
  await call('sendMessage', 'alumni', {
    id: chat.id,
    content: 'Of course. Start with the problem you want to solve and a small feature list.',
    operationId: 'demo-review-reply',
  });
  await call('openConversation', 'senior', {
    peerId: person('student').uid,
    intro: 'Hi! Would you like to join our Flutter study group?',
  });
  const project = {
    id: 'demo-review-planner',
    title: 'Campus study planner',
    description: 'Build a shared study planner for assignments, revision sessions and student study groups.',
    skills: 'Flutter, Supabase, UI design',
    roles: 'Mobile developer, Designer',
    outcome:'A working study planner', difficulty:'Intermediate',categoryId:'08000000-0000-4000-8000-000000000051',
    capacity: 4,
  };
  await call('saveProject', 'student', project);
  const application = await call('applyToProject', 'alumni', {
    id: project.id,
    preferredRole:'Designer',skills:'UI design',experience:'Designed a course planning tool.',reason:'I can help review the architecture and mentor the team.',
  });
  await call('reviewProjectApplication', 'student', { id: application.id, decision: 'accept', revision:1 });
  await call('applyToProject', 'senior', {
    id: project.id,
    preferredRole:'Mobile developer',skills:'Flutter',experience:'Built a study planner.',reason:'I can build the Supabase integration and write tests.',
  });
  await call('sendProjectMessage', 'alumni', {
    id: project.id,
    content: 'Let’s agree on the first three screens before building the backend.',
    operationId: 'demo-review-team-message',
  });
  await call('saveProject', 'senior', {
    id: 'demo-review-portfolio',
    title: 'Student portfolio starter',
    description: 'A sample closed project showing a team that is no longer accepting applications.',
    skills: 'HTML, CSS, writing',
    roles: 'Designer',
    capacity: 3,
    outcome:'A published portfolio',difficulty:'Beginner',categoryId:project.categoryId,
  });
  await call('projectLifecycle','senior',{id:'demo-review-portfolio',revision:1,action:'close'});
  // No invented Drive files: these review cards remain disabled until their owner adds a real link.
  for (
    const [slug, title, course, semester, who] of [[
      'notes',
      'Programming fundamentals — sample notes',
      'BSSE',
      2,
      'student',
    ], ['interviews', 'Interview preparation — sample checklist', 'BSCS', 6, 'alumni']]
  ) {
    await db.doc('resources/demo-review-' + slug).create({
      title,
      description:
        'Historical sample metadata. No managed document is attached.',
      course,
      semester,
      fileAvailable: false,
      authorId: person(who).uid,
      authorName: person(who).name,
      status: 'Published',
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
  }
  await call('saveAnnouncement', 'admin', {
    id: 'demo-review-welcome',
    title: 'Welcome to the CampConnect demo',
    body:
      'Explore communities, request guidance, review project applications and try private messaging. All accounts and content in this demo are fictional review fixtures. Sign in with the admin account to review the pending alumni application and reported post.',
    audience: ['Student', 'Student', 'Alumni'],
    status: 'Published',
    version: 0,
    operationId: 'demo-review-publish',
  });
  await call('saveAnnouncement', 'admin', {
    id: 'demo-review-draft',
    title: 'Draft: campus workshop',
    body:
      'This draft is visible only to administrators. Preview it, choose an audience and publish when you are ready to test delivery.',
    audience: ['Student'],
    status: 'Draft',
    version: 0,
    operationId: 'demo-review-draft',
  });
  await call('setMemberStatus', 'admin', {
    uid: person('suspended').uid,
    status: 'Suspended',
    reason: 'Demo restriction only. Use the admin account to reactivate this member.',
    version: 1,
    operationId: 'demo-review-suspend',
  });
  await marker.create({ createdAt: Timestamp.now() });
  return true;
}
