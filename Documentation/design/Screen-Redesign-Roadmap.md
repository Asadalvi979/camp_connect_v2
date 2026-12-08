# CampConnect ki baqi screens ka redesign plan

Student Home, shared theme aur Phase 1 ki Communities directory aur discussions tayyar hain. Agla phase Messages aur Notifications hai. [Home ki pehle aur baad ki guide](../../output/pdf/CampConnect-UX-Guide.pdf)

## Kaam ki tarteeb

Checkbox tab mark karein jab screen ka bunyadi kaam demo account se chal jaye aur neeche di hui phase ki jaanch poori ho. Har phase ko alag review aur test kiya ja sakega.

### Phase 1 · Communities aur discussions

- [x] **Directory.** Joined student ka pehla tab **My groups** hai. Naya student **Discover** se shuru karta hai. Dono tabs mein naam, department aur category se search hoti hai. Blank directory aur search mein koi match na milne ke alag messages hain.
- [x] **Discussion.** Joined student **Open discussion** se post aur reply kholta hai. Naya student group preview karke join kar sakta hai. Post ke menu mein report aur membership menu mein leave ka action hai.
- [x] **Aapka manzoor kiya hua feature.** **New post → Start with a prompt** mein teen editable sawaal hain. Prompt maujooda draft ke neeche judta hai. Student **Publish** daba kar share karta hai. [Prompt picker](../../output/phase-1/post-prompts.png)
- [x] **Jaanch.** Do local demo students se Home aur directory se discussion kholna, preview, join, reply, Helpful, prompt edit karke publish karna aur leave verify hua. Test writes aarzi Postgres database mein ki gayin. Hosted demo data ke saath local web build 320, 390, 768 aur 1440 px par check kiya gaya. Saare 18 Flutter tests pass hue. 320 px par 180% text size ke saath prompt chunna aur Publish karna bhi test hua.

| Screen | Phone par pehle aur ab | Desktop par pehle aur ab |
| --- | --- | --- |
| Communities directory | [Pehle](../../output/phase-1/before-mobile-directory.png) · [Ab](../../output/phase-1/after-mobile-directory.png) | [Pehle](../../output/phase-1/before-desktop-directory.png) · [Ab](../../output/phase-1/after-desktop-directory.png) |
| Discussion | [Pehle](../../output/phase-1/before-mobile-discussion.png) · [Ab](../../output/phase-1/after-mobile-discussion.png) | [Pehle](../../output/phase-1/before-desktop-discussion.png) · [Ab](../../output/phase-1/after-desktop-discussion.png) |

### Phase 2 · Messages aur Notifications

- [ ] **Inbox aur chat.** All, Unread, Requests aur Blocked ke counts aur selected filter ko samajhna aasaan banayein. New message, request accept ya decline, conversation, reply aur send ki screens isi tarteeb mein badlein. Keyboard khulne par latest message aur Send button dikhte rahein.
- [ ] **Notifications.** Alert ki pehli line bataye ke kya hua, doosri kis shakhs ya item se mutalliq hai. Read aur unread, list khaali hone aur purana item ab dastiyab na hone ki halat cover karein.
- [ ] **Jaanch.** Home ka **Review request** seedha Requests khole. Demo recipient request accept kare aur reply bheje. Bell se doosra alert kholne par sahi detail khule aur read count update ho. Blocked conversation ke controls bhi check karein.

### Phase 3 · Explore aur profiles

- [ ] **For you aur People.** Suggestions, interests editor aur People directory ko ek tarteeb dein. Person card par naam, department aur role pehle aayen. Filter lagane, hatane aur search ka daira samajhne ka raasta saaf ho.
- [ ] **Profiles.** Doosre member ka public profile aur apna Profile alag maqsad nibhayein. Public profile par agla rabta, apne profile par edit aur account shortcuts numayan hon.
- [ ] **Jaanch.** Explore se department ke zariye member dhoondein, public profile kholein aur wapas usi filter par aayein. Apni profile edit karne aur interests save karne ke baad nayi values dobara khol kar dekhein.

### Phase 4 · Mentorship aur sessions

- [ ] **Mentor tak rasai.** Mentor directory, profile, availability/settings aur request form ko jorein. Request bhejne ke baad student ko status aur agla qadam nazar aaye. Mentor ko incoming request par faisla karne ka raasta mile.
- [ ] **Session.** Accepted mentorship se proposal, waqt ki tasdeeq, upcoming sessions aur history tak ka flow badlein. Date, local time, time zone, mode aur status chhote phone par bhi poore parhe ja sakein.
- [ ] **Jaanch.** Do demo members ke saath request bhejein, accept karein, session propose aur confirm karein. Home se wahi session khule. Cancelled session ki status aur list mein jagah bhi check karein.

### Phase 5 · Resources

- [ ] **Library aur detail.** Resource card par title, subject aur resource type rakhein. Detail par external file kholne aur bookmark karne ka farq wazeh ho. Library, Saved resources aur My uploads ke darmiyan filter aur khaali halat check karein.
- [ ] **Share aur edit.** Resource editor, Drive link ki validation aur report form ko usi theme mein laayein. Jahan link maujood nahin, student ko wajah parhne ko mile.
- [ ] **Jaanch.** Demo resource save karein, Home ke **Your work → Saved** se kholein aur bookmark hata kar list dobara dekhein. Owner edit kar sake. Link ke baghair listing par file kholne ka button ghalat umeed na dilaye.

### Phase 6 · Projects aur applications

- [ ] **Project dhoondhna aur apply karna.** Directory, project detail, create/edit aur application form par title, team ki zaroorat, open/closed status aur deadline pehle dikhayein.
- [ ] **Team ka kaam.** Applicant ke liye **My applications**, owner ke liye incoming applications aur accepted member ke liye team discussion ka raasta wazeh karein.
- [ ] **Jaanch.** Ek member apply kare, owner Home ki pending request se usi project par pahunche aur application accept kare. Applicant naya status aur private team discussion dekh sake. Closed project par apply ka control sahi halat mein ho.

### Phase 7 · Login aur account access

- [ ] **Sign in aur registration.** Login, role ke mutabiq registration aur CMS ID ki validation ko chhote steps mein rakhein. Error par pehle bhari hui valid fields mehfooz rahein.
- [ ] **Email verification aur recovery.** OTP kis email par bheja gaya, resend kab mumkin hai aur password reset ke baad kahan jana hai, yeh har screen par wazeh ho. Alumni review, mazeed maloomat ki darkhwast aur suspended account ke liye wajah aur dastiyab action dikhayein.
- [ ] **Jaanch.** Test mailbox ke saath signup, invalid OTP, resend aur password reset azmaein. Pending alumni ko apna status aur active student ko Home mile. Chhote phone par keyboard submit button tak pahunchne mein rukawat na bane.

### Phase 8 · Web administration aur announcements

- [ ] **Admin ka rozmarra ka kaam.** Overview se Verification, Users, Communities aur Reports tak jaane ka raasta saaf karein. Queue mein pehle case ki wajah aur status, phir faisle ke controls dikhayein. Community create/edit wizard aur member detail bhi yahin cover honge.
- [ ] **Announcements aur audit.** Admin editor mein audience, priority, expiry aur publish se pehle preview wazeh ho. Member ki announcement list aur detail mein wohi title aur zaroori maloomat mile. Audit activity mein actor, action aur waqt saath parhe ja sakein.
- [ ] **Jaanch.** Demo admin ek alumni case review kare aur test announcement publish kare. Mutalliq member ke Home ya bell se sahi announcement khule. Doosri audience, ordinary member aur restricted account ke access ko bhi check karein.

## Har phase par kaam kaise hoga

1. **Pehle maujooda flow record karein.** Ek asal task aur demo role chunein. Phone aur desktop par uski starting screen, taps aur jahan uljhan hoti hai note karein.
2. **Phir screen ka saadah naqsha banayein.** Mobile par sab se upar kya dikhega, primary button kya karega aur Back dabane par user kahan aayega, yeh tay karein. Desktop par doosra column tab dein jab list aur detail saath dekhne ka faida ho.
3. **Ek poora flow Flutter mein banayein.** App ke Inter font, indigo action, warm background, maujooda routes aur Supabase permissions ko bunyaad banayein. Pehle list se detail aur action ke natije tak kaam poora karein, phir agla flow uthayein.
4. **Badalti halat azmaein.** Loading, khaali list, error ke baad retry aur role ke mutabiq controls dekhein. List par wapas aane par search aur filter, aur dobara tap karne par duplicate action ka rawayya check karein.
5. **Phase band karne se pehle.** 320 aur 390 px phone, 768 px tablet aur 1440 px desktop par relevant screen dekhein. Bara text, keyboard focus, controls ke labels aur contrast check karein. Flutter analyzer aur tests chala kar phase ki upar wali jaanch demo data se karein. Badli hui screen ki pehle/baad ki tasveer aur test ka natija saath rakhein.
