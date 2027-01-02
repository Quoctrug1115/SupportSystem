# MessageSafe

A decision support system that screens messages for spam and warns about signs of a scam.
Course project for Decision Support Systems, topic A09.

MessageSafe reports two separate results: **how likely a message is spam** and **which scam warning
signs it contains**. It never concludes that a message is a scam, and it never reads or sends SMS.

| Document | What is in it |
|---|---|
| [Run guide](docs/RUN_GUIDE.md) ([tiếng Việt](docs/RUN_GUIDE.vi.md)) | How to start MessageSafe on Windows, macOS or Linux, and the Android app |
| [Data](docs/DATA.md) ([tiếng Việt](docs/DATA.vi.md)) | Where the messages come from, how they were prepared, files, database |
| [API](docs/API.md) ([tiếng Việt](docs/API.vi.md)) | All functions of the API, sign-in, errors |
| [Test scenarios](docs/TEST_SCENARIOS.md) ([tiếng Việt](docs/TEST_SCENARIOS.vi.md)) | What was tested, how to repeat it, timed tasks |
| [Demo script](docs/DEMO_SCRIPT.md) ([tiếng Việt](docs/DEMO_SCRIPT.vi.md)) | The presentation step by step, likely questions and answers |
| [Plan](docs/PLAN.md) | What is finished, how to check it, what is left |

## Run the system

**On Windows, macOS or Linux:** follow [docs/RUN_GUIDE.md](docs/RUN_GUIDE.md) ([tiếng Việt](docs/RUN_GUIDE.vi.md)).
MessageSafe runs with Docker, or without it. The guide explains both, how to install Docker, the Android app and common
problems. In short:

| With Docker | Without Docker, only with [uv](https://docs.astral.sh/uv/) |
|---|---|
| `docker compose -f setup.yml run --rm setup` (once), then `docker compose up -d --build --wait` | `uv run start.py` |

**To change the code, on Linux or macOS:** you need `make`, Python 3.12, Node 24.15 or newer, and Docker.

```bash
make setup     # install the Python and web packages (once)
make dev       # start the database, the API and the web app, stop with Ctrl+C
```

Open <http://localhost:5173>. The API documentation is at <http://localhost:8000/docs>. All ways except `make dev` also
have the encrypted address <https://localhost:8443>.

The first start creates a file `.env` with random passwords. Three demo accounts share the password
`DEMO_PASSWORD` from that file:

| Account | Can do |
|---|---|
| `viewer` | Check messages, save own cases, look at the model lab and replay runs |
| `analyst` | Also start simulations with other settings |
| `admin` | Also change the warning rules and read the audit log |

## Run the Android app

You also need Flutter 3.47 with the Android SDK, and a phone with USB debugging or an emulator.

```bash
make apk       # build the app
make dev       # in a second terminal
make phone     # install and open the app on the connected phone
```

- The phone reaches the API through the USB cable, so no Wi-Fi is needed. Run `make phone` again after
  unplugging the cable.
- Build first and start an emulator afterwards. Each needs several GB of memory.
- The app asks for no SMS permission. Web and app show the same cases, runs and versions.

## Data and model

```bash
make data      # download the UCI SMS Spam Collection, remove duplicates, split it
make train     # train and compare three models
```

The results are part of the project, so this is only needed to reproduce them. To try the model without the apps:

```bash
make scenarios                       # the four demo scenarios: A, B1, B2, B3
make analyze TEXT="your message"     # any message you like
make rules                           # how often the scam rules fire on UCI messages
```

`make studies` runs three extra experiments for the report. `make help` lists every command.

## Tests

```bash
make test         # Python, API, web and app (needs `make data` once)
make e2e          # the demo scenarios in Chrome
make e2e-mobile   # the demo scenarios on a phone or emulator
make measure      # response times, and that the same seed gives the same result
```

The tests create their own databases and never touch your data.

## How a message is judged

1. **Spam score, 1-99.** A calibrated probability from a model trained on English messages. Up to 10 is
   Low, 90 and above is High, anything between is Uncertain. Other languages and very short messages get
   no score, only "Not enough evidence".
2. **Scam warning signs.** Eleven hand-written rules for English and Vietnamese. A strong sign is enough for a
   warning. A link needs one more sign. The three weak signs (an organization, a problem, time pressure) are only enough
   together.

The two results never change each other. Only the recommendation looks at both:

| Spam score | No warning | Scam warning |
|---|---|---|
| Low | No clear warning signs | Verify the source |
| Uncertain | Review it yourself | Verify the source |
| High | Caution: looks like spam | Caution: check the source |
| Not enough evidence | Review it yourself | Verify the source |

## Simulation

A run takes messages from the validation set by seed and judges them with a model and two thresholds. The same
seed always gives the same messages and results, so two runs differ only because of their settings. The cost of a
mistake and of checking a message yourself can be changed, and the system suggests the thresholds with the lowest
cost. Every result carries its run ID and the versions of data, model and rules.

## Privacy and security

- A checked message is not stored or logged. Saving a case keeps a copy with phone numbers, links, emails, codes and most
  passwords masked. Names and home addresses are not recognized.
- "Clear" removes the text of a case, "Delete" removes the whole case.
- Sign-in tokens are valid for 15 minutes. The token that renews them changes with every use and ends with sign-out.
- Saving, changing and deleting are written to an audit log, without message text.
- The browser only runs code and loads files from MessageSafe itself, and no other site can show the web app in a frame.
- Every address without encryption works only on the computer itself. Other devices can only connect over https, and only
  if `.env` allows it. Each computer makes its own certificate. The app accepts it after the user has compared its code,
  and refuses every other one.

## Folders

| Path | Contents |
|---|---|
| `backend/messagesafe/textnorm.py` | Normalization, shared tokens for phone numbers/URLs/money, masking of personal details |
| `backend/messagesafe/dataset.py` | Download, quality checks, duplicate removal |
| `backend/messagesafe/split.py` | Clusters of near-duplicates, train/validation/test split by cluster |
| `backend/messagesafe/train.py` | Comparison of Naive Bayes, Logistic Regression and Linear SVM |
| `backend/messagesafe/model.py` | Scoring and explanation from one table of weights |
| `backend/messagesafe/decision.py` | Thresholds derived from the cost of mistakes, and the recommendation table |
| `backend/messagesafe/rules.py` | Engine that finds the scam warning signs |
| `backend/messagesafe/resources/` | The rules and the recommendation texts, in English and Vietnamese. A change to the rules gets a new file, so old results keep the rules they were made with |
| `backend/messagesafe/analyze.py` | Puts everything together for one message |
| `backend/messagesafe/evaluate.py` | Metrics, confidence intervals, calibration error |
| `backend/messagesafe/simulation.py` | Runs by seed, comparison, cost of thresholds |
| `backend/messagesafe/api/` | FastAPI application: sign-in, cases, runs, rules, audit log |
| `backend/alembic/` | Versions of the database structure |
| `web/` | React app. Pages are in `web/src/pages`, all texts in `web/src/locales`, what the browser may load in `web/headers.json` |
| `mobile/` | Flutter app. Screens are in `mobile/lib/screens`, all texts in `mobile/lib/texts.dart` |
| `database/` | The database as a file for PostgreSQL, and how to load it |
| `docs/` | The documents listed at the top |
| `docker-compose.yml`, `setup.yml` | The whole system in Docker, and the creation of `.env` without Python |
| `start.py`, `start.py.lock` | The whole system without Docker, and the exact versions of its packages. The code is in `backend/messagesafe/api/local.py` |
| `data/processed/` | Processed data and a manifest describing its version |
| `data/samples/` | Demo messages. Made-up ones are marked and never used for metrics |
| `data/vi_labeled/` | Templates and a guide (English and Vietnamese) for labeling Vietnamese messages |
| `artifacts/v1/` | The three models, metrics, rule report, and predictions on validation and test |
| `artifacts/measurements/` | Response times, and the result code of each measured seed |

## Data source

UCI SMS Spam Collection, 5,574 English messages labeled ham or spam:
<https://archive.ics.uci.edu/dataset/228/sms+spam+collection>.
Authors: Tiago A. Almeida and José María Gómez Hidalgo. These labels are not financial fraud labels.
