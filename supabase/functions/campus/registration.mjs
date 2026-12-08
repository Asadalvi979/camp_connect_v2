import { CampusError, db, Timestamp } from './database.mjs';

export async function registerAccount({ auth, data }) {
  if (!auth.emailConfirmed || !auth.email) {
    throw new CampusError('failed-precondition', 'Verify your email first.');
  }
  const name = String(data.name ?? '').trim();
  const cmsId = String(data.cmsId ?? '').trim().toUpperCase();
  const alumni = data.category === 'Alumni';
  const semester = data.semester;
  const degree = String(data.degree ?? '').trim();
  const graduationYear = String(data.graduationYear ?? '');
  if (!name || name.length > 100 || !/^[FS]\d{2}-[A-Z]{2,10}-\d{4}$/.test(cmsId)) {
    throw new CampusError('invalid-argument', 'Enter your name and a valid CMS ID.');
  }
  if (
    alumni
      ? (!degree || degree.length > 100 || !/^\d{4}$/.test(graduationYear))
      : (!Number.isInteger(semester) || semester < 1 || semester > 8 ||
        !auth.email.toLowerCase().endsWith('@student.riphahsahiwal.edu.pk'))
  ) {
    throw new CampusError(
      'invalid-argument',
      alumni ? 'Check your graduation details.' : 'Use your university email and semester 1–8.',
    );
  }
  if (auth.token.admin) {
    throw new CampusError('permission-denied', 'Administrator accounts are provisioned separately.');
  }
  return db.runTransaction(async (tx) => {
    const account = db.doc('accounts/' + auth.uid);
    const reservation = db.doc('cmsReservations/' + cmsId);
    const [existing, reserved] = await tx.getAll(account, reservation);
    if (existing.exists) {
      if (existing.data().cmsId !== cmsId) {
        throw new CampusError('failed-precondition', 'Your campus identity is already registered.');
      }
      return { status: existing.data().status };
    }
    if (reserved.exists && reserved.data().uid !== auth.uid) {
      throw new CampusError('already-exists', 'This CMS ID is already registered.');
    }
    const category = alumni ? 'Alumni' : semester <= 4 ? 'Junior Student' : 'Senior Student';
    const status = alumni ? 'Pending Admin Review' : 'Active';
    tx.set(reservation, { uid: auth.uid });
    tx.create(account, {
      name,
      cmsId,
      email: auth.email,
      category,
      semester: alumni ? null : semester,
      degree: alumni ? degree : '',
      graduationYear: alumni ? graduationYear : null,
      status,
      createdAt: Timestamp.now(),
    });
    return { status };
  });
}
