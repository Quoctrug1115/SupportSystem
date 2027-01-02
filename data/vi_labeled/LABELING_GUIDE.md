# Collecting and labeling Vietnamese messages

*Bản tiếng Việt: [LABELING_GUIDE.vi.md](LABELING_GUIDE.vi.md)*

We need a set of Vietnamese messages to measure how many suspicious messages the warning rules catch
and how many normal messages they flag by mistake. No coding needed, only Excel or Google Sheets.

**Goal:** at least 100 messages, half normal and half suspicious, with 5 or more of each scam type.
**Deadline:** Sunday evening, 3 January.

## Step 1. Collect

Fill in a copy of `messages_template.csv`. The three rows in it are examples, delete them.

| Column | What to write |
|---|---|
| `id` | VN-001, VN-002, ... |
| `text` | The message, keeping typos, abbreviations and missing accents |
| `source` | `member phone`, or a link to a public warning that quotes the message |

Do not make messages up. Invented messages do not reflect reality, so they cannot be used for measuring.

Include normal messages that are easy to mistake for scams: real OTP codes, balance alerts, delivery
updates, messages from the university. This is where the system is most likely to be wrong.

## Step 2. Hide personal details

Do this before sending the file to anyone. Replace details with fake values instead of deleting them, so
that the sentence still reads naturally.

| Real detail | Replace with |
|---|---|
| A person's name | Nguyễn Văn A |
| Phone number | 0900 000 000 |
| Account, card or ID number | 0000000000 |
| OTP code | 123456 |
| Home address | 1 Đường ABC |
| Link | http://example.com/abc |

Do not open links or call numbers from suspicious messages.

## Step 3. Label

Two people work separately, each with their own copy of `labels_template.csv`, without looking at each
other's answers. The report will include how often they agree. Disagreement is normal, so do not change
answers to match.

Column `label`:

- `suspicious`: the message tries to get an OTP, a password or money, pushes a strange link, or pretends
  to be someone else.
- `normal`: everything else, including ads from carriers and shops. This set measures scams, not spam.

Column `scam_type`, only for `suspicious` messages. If several types fit, choose the most obvious one.

| Value | Meaning |
|---|---|
| `otp_request` | Asks for an OTP, password, PIN or card number |
| `account_threat` | Threatens to lock an account, fine or prosecute; pretends to be a bank or the police |
| `money_transfer` | Asks for a transfer, fee or deposit |
| `prize` | Claims you won a prize or a gift |
| `job_loan` | Easy job with high pay, quick loan |
| `link_app` | Pushes a strange link or an app to install |
| `family_emergency` | Pretends to be a relative or friend who needs money urgently |
| `other` | Anything else |

## Hand in

Three files: `messages.csv`, `labels_1.csv`, `labels_2.csv`. Save them as CSV UTF-8 and send them to the
person in charge of the code.

## Sources

All pages were opened on 2 January 2027.

| Source | Used for |
|---|---|
| [Skills for recognizing and preventing online scams](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf) (in Vietnamese), Authority of Information Security of Vietnam, 2024 | Step 3: describes common scams. Read it if you are not sure about a message |
| [Example domains](https://www.iana.org/help/example-domains), IANA | Step 2: `example.com` is reserved for examples, so nobody can buy this address and misuse it |
| [cohen_kappa_score](https://scikit-learn.org/stable/modules/generated/sklearn.metrics.cohen_kappa_score.html), scikit-learn | Step 3: how the agreement of two people is measured |
