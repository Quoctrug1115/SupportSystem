# Demo script

*Bản tiếng Việt: [DEMO_SCRIPT.vi.md](DEMO_SCRIPT.vi.md)*

For the people who present MessageSafe on Tuesday, 5 January 2027. Each step says what to do, what appears on the screen
and what to say. All numbers were checked on a new system with model v1 and rules v2.

**The full demo takes about 11 minutes, the short version about 7.** These times are a plan. Measure them in the rehearsal.

**Other documents of the project:**

| Document | Open it for |
|---|---|
| [Run guide](RUN_GUIDE.md) | Starting MessageSafe, connecting the phone, solving problems |
| [Data](DATA.md) | Where the messages come from, cleaning, how they are split, database |
| [API](API.md) | Sign-in, roles, the meaning of each result |
| [Test scenarios](TEST_SCENARIOS.md) | What was tested, [devices that still have to be tried](TEST_SCENARIOS.md#3-devices-that-still-have-to-be-tried), [timed tasks](TEST_SCENARIOS.md#4-timed-tasks) |
| [Plan](PLAN.md) | What is finished, what is left |

**Contents:**

1. [Three messages to get across](#1-three-messages-to-get-across)
2. [Before the demo](#2-before-the-demo)
3. [The demo](#3-the-demo)
4. [If something goes wrong](#4-if-something-goes-wrong)
5. [Questions you may get](#5-questions-you-may-get)
6. [Messages to try live](#6-messages-to-try-live)
7. [What the assignment asks for, and where it appears](#7-what-the-assignment-asks-for-and-where-it-appears)
8. [Sources](#8-sources)

## 1. Three messages to get across

1. **Spam and scam are two different questions.** MessageSafe answers them separately and never says that a message *is* a
   scam.
2. **The system supports the decision, the person makes it.** When the evidence is missing, the system says so.
3. **We measured our own mistakes.** The user can see them and choose which kind of mistake is worse.

## 2. Before the demo

### The day before

1. Rehearse the whole script once with Wi-Fi turned off, and take the time.
2. Turn Wi-Fi on again and **start from zero**, so that the numbers `MSG-001` and `RUN-002` in this script are right. This
   deletes all saved cases on this computer.

   | With Docker | Without Docker |
   |---|---|
   | `docker compose down -v`, then `docker compose up -d --build --wait` | `Ctrl + C`, delete the folder `local-data`, then `uv run start.py` |

3. Connect the phone again, because the computer now has a new certificate: cable, the two `adb reverse` lines, then
   **Change** on the sign-in page and compare the code ([how to](RUN_GUIDE.md#encrypted-connection)).
4. After that, do not save any case and do not start any simulation until the demo.
5. Put MessageSafe on a second laptop too. With the same version, it shows the same results.

**To show the phone on the projector**, you can use [scrcpy](https://github.com/Genymobile/scrcpy). It shows the phone in a
window on the computer, through the same cable. On Ubuntu, take the file from their
[page for Linux](https://github.com/Genymobile/scrcpy/blob/master/doc/linux.md), not from `apt`, where the version is too
old. Start it before you run the two `adb reverse` lines. We have not tried it with MessageSafe yet, so try it in the
rehearsal.

### Ten minutes before

| Check | It should be |
|---|---|
| Charger, notifications | Connected. Notifications are off on the laptop and on the phone |
| Chrome, window 1 | <https://localhost:8443>, signed in as `analyst`, page **Scan message** |
| Chrome, window 2, a private window | The same address, signed in as `admin`, page **Audit log** |
| The four numbers on top of window 1 | 160, 18, 7, 5 |
| **Saved samples**, **My cases** in window 1 | "No saved cases yet" |
| Phone | Signed in as `analyst`. **Home** shows the same four numbers |
| Zoom of the browser | The last row of the room can read the text |

## 3. The demo

| Step | Where | Minutes | Short version |
|---|---|---|---|
| [1. Overview](#step-1-overview) | Web | 1 | Without the replay |
| [2. A normal message](#step-2-a-normal-message-scenario-a) | Web | ½ | Yes |
| [3. A prize message](#step-3-a-prize-message-scenario-b1) | Web | 1 | Yes |
| [4. Too little evidence](#step-4-too-little-evidence-scenario-b2) | Web | ½ | Yes |
| [5. A fake bank in Vietnamese](#step-5-a-fake-bank-in-vietnamese-scenario-b3) | Web | 1½ | Yes |
| [6. Three models](#step-6-three-models) | Web | 1½ | Only **Test results** |
| [7. What if?](#step-7-what-if) | Web | 2 | Only the first two rows |
| [8. The phone](#step-8-the-phone) | Phone, web | 1½ | Yes |
| [9. The admin](#step-9-the-admin) | Web | ½ | No |
| [10. Limits](#step-10-limits) | | 1 | Yes |

With three speakers, change after step 5 and after step 7.

### Step 1. Overview

| Do | You see |
|---|---|
| Press **Start replay** and explain while it runs, 16 seconds | The messages arrive one after another. At the end: 160 messages, 18 spam signals, 7 to review, 5 scam warnings |
| Click the tile **Scam warnings** | Five messages are left in the list |
| Click the first one, `UCI-0094` | On the right: the message, its spam score and its warning signs |

**Say:**

- "MessageSafe helps people to judge a message. Every message gets two separate results."
- "The spam score comes from a model that learned on a public set of 5,574 messages. The scam warnings come from eleven
  rules that we wrote ourselves."
- "These are prepared messages. MessageSafe is not connected to any phone network, and it never reads or sends SMS."

### Step 2. A normal message (scenario A)

| Do | You see |
|---|---|
| Click **Everyday English message**, then **Analyze sample** | Spam score 1 / 100, Low. No scam warning. "No clear warning signs" |

**Say:** "The system does not say that this message is safe. It says that it found no clear warning signs, because nobody can
promise more than that."

### Step 3. A prize message (scenario B1)

| Do | You see |
|---|---|
| Click **English prize spam**, then **Analyze sample** | Spam score 99 / 100, High. "Caution: check the source" |
| Point at **What moved the score most** | The amount of money, the phone number and "call" push towards spam |
| Point at **Scam warning signs** | 4 points: "Promises a prize or a gift" and "Puts you under time pressure" |

**Say:**

- "The model explains itself. **How the score adds up** shows the whole calculation."
- "The words with a red line matched our rules. A warning needs three points, this message has four."
- "Here, both results point the same way. That is not always so."

### Step 4. Too little evidence (scenario B2)

| Do | You see |
|---|---|
| Click **Too short to judge**, then **Analyze sample** | "Not enough evidence" and no number. "Review it yourself" |

**Say:** "Two words are not enough for the model. Instead of guessing, the system leaves the decision to the person. In our
test, this happened with 23 of 1,019 messages, and all 23 were normal."

### Step 5. A fake bank in Vietnamese (scenario B3)

| Do | You see |
|---|---|
| Click **Fake bank asking for an OTP, in Vietnamese**, then **Analyze sample** | "Made up for this demo, never used for any metric". No spam score. Scam warning with 10 points and five signs. "Verify the source" |
| Press **Save case**, choose **Checking source**, write `I will call the number on my card`, press **Save case** | "Saved as MSG-001." |
| Press **Open** in this message within 6 seconds, or open **Saved samples**, **My cases** | The saved text. The phone number is now `[PHONE]` and the link is `[LINK]` |
| Press **Export log** | A file `messagesafe-cases.csv` with the decision and the reason |
| Press **Clear message** and confirm | "The message text was cleared. The result stays." |

**Say:**

- "This message is invented and marked. We never use such messages to measure anything."
- "The model only learned English, so there is no spam score. The rules know Vietnamese, with and without accents. They found
  the request for a code, the threat, the link, the name of a bank and the time pressure."
- "The person decides and writes down why. Only now something is stored, and phone numbers, links and codes are masked
  first."

### Step 6. Three models

| Do | You see |
|---|---|
| In **Saved samples**, open **Prepared samples** | Every sample with the score of all three models |
| Point at **Spam without any scam sign** | 99, 99, 99, and no scam warning |
| Point at **Fake bank asking for a code, in English** | 19, 10, 12, and a scam warning |
| Open **Model lab**, **Test results** | Naive Bayes 0.955, Logistic Regression 0.960, Linear SVM 0.960 |
| Point at the confusion matrix | 106 of 119 spam messages caught, 3 of 900 normal messages wrongly flagged |

**Say:**

- "These two samples show why one number is not enough. The first one is spam without any sign of a scam. The second one is a
  typical scam, and the spam models hardly react to it."
- "We tested on 1,019 messages that were kept aside until the end. The differences between the three models are within
  chance, so we do not claim a winner."
- "A model that calls everything normal would be 88% accurate. That is why we report Macro-F1 and not accuracy."

### Step 7. What if?

| Do | You see |
|---|---|
| In **Model lab**, open **Simulation** | `RUN-001`: 18 of 19 spam messages caught, 7 to review, cost 0.044 |
| Click the handle of **High from**, press the right arrow key nine times until it shows 99, press **Run simulation** | "RUN-001 compared with RUN-002". To review 7 → 10, cost 0.044 → 0.063, "3 messages changed" |
| Press **Repeat with 30 seeds** | To review 7.9 and 10.5 on average, cost 0.060 and 0.076 |
| Press **Suggest thresholds** | Suggested: 10 and 90. One single threshold would cost 0.096 instead of 0.059 |

**Say:**

- "What if we only call a message High from 99 instead of 90? Both runs use the same 160 messages, so every difference comes
  from our change."
- "A person has to review three more messages, and we gain nothing, because there was no false alarm to avoid."
- "This was not luck. With 30 other selections of messages, the picture is the same."
- "The system can also work backwards: we say how bad each mistake is, and it suggests the thresholds. If a mistake is as
  bad as ten reviews, 10 and 90 are right. This is where our default comes from."

### Step 8. The phone

| Do | You see |
|---|---|
| Phone, **Home**: tap **Fake bank asking for an OTP, in Vietnamese**, then **Analyze sample** | The same result as in step 5 |
| Choose **Checking source**, tap **Save case** | "Saved as MSG-002." |
| Web: **Saved samples**, **My cases**. If it is missing, press F5 | `MSG-002` |
| Phone, **Replay**: tap the play button, then a dot in the chart | The messages arrive in time order. The dot opens its message |
| Go back. Under **Try other settings**, drag the right handle to 99, tap **Run again** | "RUN-003 compared with RUN-001", "3 messages changed" |
| Write a note, tap **Save note** | "Note saved for RUN-003." |
| Web: **Model lab**, **Simulation**, **Show run**: `RUN-003` | "Exactly the same result as RUN-002 for every message." |

98 gives the same result as 99. Do not go to 100: no message can reach it, so nothing would be High any more.

**Say:**

- "The phone uses the same server and the same database. The case is on the web at once."
- "The same question gives the same answer on both devices. The result code proves it."
- "The app has no permission to read SMS. You can check this in the settings of the phone."

### Step 9. The admin

| Do | You see |
|---|---|
| Window 2: reload **Audit log** | Who saved, exported and cleared a case, and who started a simulation. No message text |
| Open **Saved samples**, **My cases** | "No saved cases yet" |

**Say:** "The admin sees what happened, but not the messages. Saved cases belong to the person who saved them."

### Step 10. Limits

**Say:**

- "MessageSafe has limits, and we want to name them. The spam score only works for English, and the public data is from
  2011."
- "This data has no scam labels. So we can say that the rules raised one false alarm in 900 normal messages, but not how
  many scams they find. For this, our team is collecting Vietnamese messages."
- "Names and home addresses are not masked. The app needs the laptop with the server, but no internet."
- "What we want you to remember: two separate results, an honest 'not enough evidence', and a person who decides."

If the Vietnamese messages have been measured by then, give that result instead of the second point.

## 4. If something goes wrong

| Problem | What to do |
|---|---|
| The web app does not open | With Docker: `docker compose ps` must show three times `healthy`, otherwise `docker compose up -d --wait`. Without Docker: `uv run start.py` |
| The phone says "The server cannot be reached" | Run `adb reverse tcp:8000 tcp:8000` and `adb reverse tcp:8443 tcp:8443` again. This is needed after every time the cable was unplugged |
| The phone says "This is a different server, or it has a new certificate" | On the sign-in page: **Change**, **Save**, compare the code again |
| The phone does not work at all | Make the browser window as narrow as a phone. The web app fits. Or sign in on the second laptop |
| "Too many wrong passwords" | Wait one minute. The password is in the file `.env` |
| The numbers are `MSG-003` or `RUN-004` instead of those in the script | Nothing is broken. Someone saved something before. Go on and say the number that you see |
| A number in the results is different | Say so and go on. Check afterwards whether someone changed the rules (**Safety guide**) |
| The laptop fails | Go on with the second laptop from step 2. The results are the same |

## 5. Questions you may get

**Why Logistic Regression?**
It had the best Macro-F1 in cross-validation on the training data: 0.969, against 0.968 for Linear SVM and 0.962 for Naive
Bayes. We chose it before we looked at the test. On the test, the differences are within chance.

**How did you deal with the small number of spam messages?**
Spam counts more in training. For Logistic Regression, this raised the Macro-F1 in cross-validation from 0.958 to 0.969.

**Where do 10 and 90 come from?**
From the costs. If one mistake is as bad as ten reviews, a review pays off between 10% and 90%. The idea is known as Chow's
rule, from 1970 ([survey](https://arxiv.org/abs/2107.11277)). That a mistake is as bad as ten reviews is our assumption. The
user can change it in the simulation.

**Why is the suggestion not always the cheapest one?**
The formula is best on average if the scores are accurate. The cheapest pair is fitted to exactly these messages, so part of
its advantage is luck. The page shows both.

**How many scams do you find?**
We do not know yet. The public data only says spam or not. We only measured the other side: one false alarm in 900 normal
messages.

**Why rules and not a model for the scams?**
The data of the assignment only has the labels spam and ham, and no message in it contains the word OTP, so a model cannot
learn the signs of a scam from it. Rules can be explained one by one, and an admin can change them. Every change is a new
version. Other public data does have scam labels, for example
[5,971 English messages by Mishra and Soni](https://data.mendeley.com/datasets/f45bkkt8pr/1). Training a model on it, to
compare it with our rules, would be a good next step.

**Where do the eleven rules come from?**
We wrote them ourselves, from well-known tricks, and checked them on the training messages. The official
[handbook of the Authority of Information Security](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf)
(in Vietnamese) describes the same signs.

**Why does a Vietnamese message get no spam score?**
The model only learned from English messages, so a score for Vietnamese would be a guess. The warning signs still work for
Vietnamese. A [paper from 2016](https://arxiv.org/abs/1705.04003) describes a set of 6,599 Vietnamese messages with spam
labels. Training on a set like this would be a good next step too.

**Why is the interface in English?**
The assignment asks for it. The explanations of the warnings already exist in Vietnamese in the system, so a Vietnamese
interface can be added later.

**Does a real message with a code get a warning?**
No. In **Scan message**, click **More samples** and pick the row **Genuine OTP notice, in Vietnamese**. The column
**Scam warning** says "None". Asking for a code is a sign, sending one is not.

**Why do you keep similar messages together when you split the data?**
Spammers send the same text many times. With a random split, near copies of test messages are in the training data. Then the
false alarms look lower than they are: 0.32% instead of 0.48%.

**Can you repeat your results?**
Yes. We ran 15 settings five times each and always got the same result for every message. Every run has a result code that
shows this.

**The design says "Analyze offline". Does the app work offline?**
It works without internet, but it needs our server on the laptop. All results come from one place, so the web app and the
phone can never disagree.

**Why does the browser warn about the address?**
This laptop made the certificate itself. The connection is encrypted, but no authority has confirmed who we are. None can
do this for the address `localhost`, because every computer uses it for itself. The app shows a code that we compared once.
It refuses every other server.

**What happens to my message?**
Nothing is stored or logged when you analyze it. Only **Save case** stores it, after masking. You can clear the text or
delete the case at any time.

**What makes this a decision support system?**
It shows the evidence, says how sure it is, and recommends an action. The person decides and records the reason. The
simulation shows what a setting would do before anyone uses it.

**A score of 10 is shown as Uncertain, although Low goes up to 10. Why?**
This is the sample **Fake bank asking for a code, in English**. Its exact value is 10.06, just above the limit. The app shows
rounded scores.

**How fast is it?**
Analyzing a message takes about 13 milliseconds on our laptop, a new simulation about 42.

More details: [data](DATA.md), [API](API.md), [tests](TEST_SCENARIOS.md).

## 6. Messages to try live

If someone wants to see another message, type one of these. We know what happens:

| Message | Result |
|---|---|
| `Mẹ ơi con đổi số mới, chuyển giúp con 2 triệu` | No spam score. Scam warning with 6 points |
| `Tai khoan cua ban bi khoa, vui long gui ma OTP de mo lai` | No spam score. Scam warning with 6 points, although the accents are missing |
| `Tối nay 7h mình học nhóm ở thư viện nhé` | No spam score, no scam warning. "Review it yourself" |
| `Cho mình mượn 500k nhé, mai mình trả` | No spam score. Scam warning with 3 points. **If it really is a friend, this is a false alarm**, but calling before sending money is still good advice |
| `Mom, I lost my phone. This is my new number. Please send 200 dollars today` | Spam score 2, Low. Scam warning with 6 points |
| `Please buy 3 Apple gift cards and send me the codes` | Spam score 2, Low. Scam warning with 3 points |
| `Your OTP code is 482913. Never share it with anyone.` | Spam score 17, Uncertain. No scam warning |
| `See you at the station tonight` | Spam score 1, Low. No scam warning |
| `You spent $45.20 at Starbucks. Reply STOP to end alerts.` | Spam score 99, High. **This is a mistake**, and a good example for the limits: such messages did not exist in the old data |

If the system judges a message from the audience wrongly, say so. Then explain that this is why a person makes the decision.

## 7. What the assignment asks for, and where it appears

| Requirement | Step |
|---|---|
| Two messages from the test set, one normal and one spam, without personal details | 2, 3 |
| Compare the models | 6 |
| A made-up Vietnamese example for the warnings, marked DEMO, not used for accuracy | 5 |
| Not enough evidence | 4 |
| Keep spam and scam apart, measure false alarms | 3, 5, 6, 10 |
| Filter, choose an item, see the explanation | 1, 3 |
| Act on a scenario, export the log | 5 |
| Simulation with a seed, what-if, comparison, several seeds | 7 |
| Mobile: overview, warnings, details, other threshold, new run, note | 8 |
| The same data on web and mobile, with run ID and versions | 8 |
| Prepared data only, no SMS access, no message sent, no number called | 1, 8 |
| Roles, audit log, protected text | 5, 9 |

## 8. Sources

All pages were opened on 2 January 2027. All numbers in the steps come from MessageSafe itself. The other documents have their
own list at the end.

| Source | Used for |
|---|---|
| [SMS Spam Collection](https://archive.ics.uci.edu/dataset/228/sms+spam+collection), UCI Machine Learning Repository, 2011 | Steps 1 and 10: the 5,574 messages and their age |
| [f1_score](https://scikit-learn.org/stable/modules/generated/sklearn.metrics.f1_score.html), scikit-learn | Step 6: what Macro-F1 means |
| [Machine Learning with a Reject Option: A survey](https://arxiv.org/abs/2107.11277), Hendrickx and others, 2021 | Step 7 and the question about 10 and 90 |
| [SMS Phishing Dataset](https://data.mendeley.com/datasets/f45bkkt8pr/1), Mishra and Soni, 2022 | The question about rules and models |
| [Skills for recognizing and preventing online scams](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf) (in Vietnamese), Authority of Information Security of Vietnam, 2024 | The question about the eleven rules |
| [Content-based Approach for Vietnamese Spam SMS Filtering](https://arxiv.org/abs/1705.04003), Pham and Le-Hong, 2016 | The question about Vietnamese messages |
| [Certificates for localhost](https://letsencrypt.org/docs/certificates-for-localhost/), Let's Encrypt | The question about the warning of the browser |
| [scrcpy](https://github.com/Genymobile/scrcpy) and its [page for Linux](https://github.com/Genymobile/scrcpy/blob/master/doc/linux.md) | Section 2: the phone on the projector |
