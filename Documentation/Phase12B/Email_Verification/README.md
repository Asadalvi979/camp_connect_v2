# Registration email verification

## Trying the local build

1. Start CampConnect on the emulator and register with a test address appropriate to the selected role. The app shows a masked version of that address.
2. Open [the local inbox on the development computer](http://127.0.0.1:31809) while this checkout’s disposable Supabase stack is running. Open **Your CampConnect signup code** for the address you registered.
3. Enter or paste all six digits in the app and choose **Verify email**. If the email is old, wait for **Resend code**, then open the newest message.

The local Auth configuration allows five minutes per code and one minute between sends. The timer uses the signup confirmation timestamp or a successful resend. Returning through login with an unconfirmed address shows the expiry guidance when the original send time is unknown. Returning to registration clears the password and code.

## Verification

The profile Web build and Flutter analysis passed. Ten focused Flutter tests passed, covering compact layouts at standard and 200% text size, code formatting, submission, resend availability and existing account behavior. Chromium used the real Flutter entry and the named disposable Auth and Mailpit services. A real signup code could be pasted and submitted with Enter. Auth rejected an invalid signup code. Password recovery and login with the replacement password also passed. [Flutter tests](widgets-20261215T155245Z.json) · [Analysis](analyze-20261215T155736Z.json) · [Web build](web-20261215T155446Z.json) · [Local Auth and email](auth-recovery-20261215T155643Z.json) · [Invalid code](auth-challenge-20261215T155734Z.json)

The complete student form reached S03 after signup. After the real resend interval elapsed, the browser requested another code, read the new message from the recipient’s local inbox, pasted it and received HTTP 200 from Auth verification. Earlier browser runs stopped at the registration-number focus step and the resend-feedback locator. The passing run exercised both steps. [Full registration and resend check](registration-otp-20261215T160031Z.json) · [Mobile screenshot](screenshots/verify-email-390.png) · [Desktop screenshot](screenshots/verify-email-1440.png)

Hosted Brevo delivery and on-device OS autofill require separate verification. Mobile captures use a Chromium viewport. [Hosted SMTP setup](../../DEPLOYMENT.md#registration-email-delivery)
