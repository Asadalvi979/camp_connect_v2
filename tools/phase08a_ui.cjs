// The shared renderer enforces the workspace owner marker and loopback network.
const { randomBytes } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

module.exports = async function ({ group, launch, shot, label, click, input, work, page }) {
  if (group === 'cms-admin') {
    await launch('p03-admin@campconnect.invalid');
    await click('Academic management');
    await click('Admission sessions');
    await shot('admin-sessions', page().getByRole('group', { name: /Test · Fall 2024/ }));
    return;
  }

  if (group === 'cms-owner') {
    await launch('p03-student@student.riphahsahiwal.edu.pk');
    await click('Profile');
    await shot('private-legacy-cms', label('Edit profile'));
    return;
  }

  async function scrollTo(control) {
    await control.first().scrollIntoViewIfNeeded();
    await page().waitForTimeout(250);
  }

  async function fill(name, value) {
    const control = page().getByRole('textbox', { name: new RegExp(name, 'i') }).first();
    await scrollTo(control);
    await input(name, value);
    await page().keyboard.press('Tab');
  }

  function option(name) {
    return page().getByRole('button', { name })
      .or(page().getByText(name, { exact: true })).first();
  }

  const { number } = JSON.parse(fs.readFileSync(path.join(work, 'phase08a-render.json')));
  await launch();
  await click('New here? Create an account');
  if (group === 'cms-duplicate') await fill('Full name', 'Synthetic duplicate check');
  if (group === 'cms-alumni') await click('Alumni');

  await click('Select department');
  await click('Test · Computing');
  await click('Select degree program');
  const program = option('Test · Software Engineering');
  if (group === 'cms-student') await shot('degree-selection', program);
  await program.click();

  await click('Select admission session');
  const fall = option('Test · Fall 2024');
  if (group === 'cms-student') await shot('admission-session-selector', fall);
  await fall.click();

  if (group === 'cms-student') {
    await fill('Four-digit registration number', '044');
    await shot('invalid-number', page().getByText(/Enter exactly four digits/));
  }
  await fill('Four-digit registration number', group === 'cms-duplicate' ? number : '0044');

  if (group === 'cms-alumni') {
    await fill('Graduation year', '2024');
  } else {
    await click('Select semester');
    await click('Term 4');
  }

  if (group !== 'cms-duplicate') {
    const preview = page().getByText('F24-BSSE-0044', { exact: false }).first();
    await scrollTo(preview);
    await shot(group === 'cms-student' ? 'student-registration' : 'alumni-registration', preview);
    if (group === 'cms-student') {
      await scrollTo(preview);
      await shot('number-and-generated-id', preview);
    }
    return;
  }

  await page().mouse.move(720, 780);
  await page().mouse.wheel(0, 1700);
  await page().waitForTimeout(500);
  await fill('University email', 'cms-shot-' + Date.now() + '@student.riphahsahiwal.edu.pk');

  // Obscured Flutter Web inputs have a label but no implicit ARIA textbox role.
  const passwordFields = page().locator('input[type=password],textarea[aria-label*="assword"]');
  const password = randomBytes(18).toString('base64url') + 'a9!';
  for (const [index, field] of ['Password', 'Confirm password'].entries()) {
    const name = new RegExp('^' + field + '(?:\\s|,|$)', 'i');
    const control = page().getByLabel(name).or(passwordFields.nth(index)).first();
    await scrollTo(control);
    await control.click();
    await page().keyboard.insertText(password);
    await page().keyboard.press('Tab');
  }
  const consent = page().getByRole('checkbox', { name: /I agree/ });
  await consent.evaluate((el) => el.click());

  const response = page().waitForResponse((r) => r.url().includes('/auth/v1/signup'), { timeout: 20000 });
  await label('Continue').evaluate((el) => el.click());
  const result = await response;
  if (result.status() < 400) throw Error('Expected the existing claim to reject signup');
  console.log('Duplicate signup HTTP', result.status());

  const feedback = page().getByText(/CMS ID may already be reserved|CMS identifier already reserved/).first();
  await shot('duplicate-registration', feedback, async (width, height) => {
    await page().mouse.move(Math.floor(width / 2), Math.floor(height * 0.75));
    await page().mouse.wheel(0, 2200);
    await page().waitForTimeout(350);
  });
};
