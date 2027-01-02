# Running MessageSafe on your computer

*Bản tiếng Việt: [RUN_GUIDE.vi.md](RUN_GUIDE.vi.md)*

This guide is for Windows, macOS and Linux. Parts 1 and 2 need no programming knowledge.

**Do I have to run the backend?** Yes, the web app and the Android app get everything from it. But you never
start it on its own: one command starts the database, the backend and the web app together.

| I want to | Read |
|---|---|
| Use the web app | Part 1 |
| Use the Android app | Parts 1 and 2 |
| Change the code | Part 3 |

## 1. Web app

### Step 1. Install Docker and Git (once)

**Windows** 10 (22H2) or 11 (23H2 or newer), Home edition included, with 8 GB of RAM

1. Right-click PowerShell, choose **Run as administrator**, and run `wsl --install --no-distribution`.
   Then restart the computer.
2. Install [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/). If it asks for a
   backend, choose **WSL 2**.
3. Install [Git](https://git-scm.com/downloads/win) with the default answers.

**macOS**, one of the three newest versions

1. Open **About This Mac** to see your chip. Install
   [Docker Desktop](https://docs.docker.com/desktop/setup/install/mac-install/) for **Apple silicon** (M1 or newer)
   or for **Intel chip**.
2. Open Terminal and run `git --version`. If Git is missing, macOS offers to install it.

**Ubuntu or Linux Mint**. If `docker compose version` already works, you only need Git.

```bash
sudo apt install git docker.io docker-compose-v2 docker-buildx
sudo usermod -aG docker $USER
```

Then restart the computer.

On Windows and macOS, open **Docker Desktop** every time before you start MessageSafe, and wait until it is
running. The first time, accept its terms. You can skip the sign-in.

### Step 2. Download the project (once)

Open PowerShell on Windows, or Terminal on macOS and Linux:

```bash
git clone https://github.com/Quoctrug1115/SupportSystem.git
cd SupportSystem
```

Run all commands below in this folder.

### Step 3. Create the passwords (once)

```bash
docker compose -f setup.yml run --rm setup
```

This creates the file `.env` with random passwords for your computer. The last line shows the password of the
demo accounts. Do not send this file to anyone and do not commit it.

### Step 4. Start

```bash
docker compose up -d --build --wait
```

The first start downloads about 400 MB and takes a few minutes. MessageSafe is ready when you see `Healthy` three
times and can type again.

### Step 5. Open

Open <http://localhost:5173> in Chrome, Edge or Firefox. Sign in as `viewer`, `analyst` or `admin`. All three use
the password from step 3. To see it again:

| Windows | macOS, Linux |
|---|---|
| `Select-String DEMO_PASSWORD .env` | `grep DEMO_PASSWORD .env` |

### Later

| To | Run |
|---|---|
| Stop, and keep the saved cases | `docker compose stop` |
| Start again | the command from step 4, this time it takes seconds |
| Get the newest version | `git pull`, then the command from step 4 |
| Delete all saved cases and start from zero | `docker compose down -v`, then the command from step 4 |

## 2. Android app

There is no iPhone version. Start the system first (part 1), because the app uses the same backend. You also need
the file `app-release.apk`. It is not on GitHub, ask the main developer for it.

1. Install `adb`, the tool that connects the computer to the phone:

   | Windows | macOS | Linux |
   |---|---|---|
   | `winget install Google.PlatformTools`, then open a new PowerShell | `brew install --cask android-platform-tools` (needs [Homebrew](https://brew.sh)) | `sudo apt install adb` |

2. On the phone, turn on **Developer options** and **USB debugging**
   ([how to](https://developer.android.com/studio/debug/dev-options)).
3. Connect the phone by USB and accept the question on its screen.
4. Run these commands in the folder with the APK file. The first one must show your phone with the word `device`.

   ```bash
   adb devices
   adb install -r app-release.apk
   adb reverse tcp:8000 tcp:8000
   ```

5. Open MessageSafe on the phone and sign in with the same accounts.

Run the `adb reverse` line again each time you reconnect the cable. An Android emulator works the same way,
without steps 2 and 3.

## 3. Changing the code

This way, the backend and the web app update as soon as you save a file. Besides Docker, you need:

| | macOS | Ubuntu 24.04, Linux Mint 22 |
|---|---|---|
| make | `xcode-select --install` | `sudo apt install make` |
| Python 3.12 | `brew install python@3.12` | `sudo apt install python3.12-venv` |
| Node 24 | [nodejs.org](https://nodejs.org/en/download), choose version 24 | [nodejs.org](https://nodejs.org/en/download), choose version 24 |

**Windows:** run `wsl --install -d Ubuntu-24.04`. In Docker Desktop, open Settings > Resources > WSL Integration and
turn on Ubuntu-24.04. Then work inside Ubuntu, exactly as on Linux, and download the project there again.

If you used part 1 before, stop it first, because both ways use the same ports:

- macOS, Linux: `docker compose stop`. Your saved cases stay.
- Windows: `docker compose down -v` in the folder from part 1. This deletes the cases saved there.

Then run in the project folder:

```bash
make setup     # once
make dev       # starts everything, stop with Ctrl+C
```

`make help` lists all other commands, for example the tests. The [README](../README.md) explains the project.

## Problems

| What you see | What to do |
|---|---|
| `Cannot connect to the Docker daemon` or `error during connect` | Docker is not running. Open Docker Desktop, wait until it is running, try again. |
| Docker Desktop reports a problem with WSL or virtualization | Run `wsl --update`. If that does not help, turn on virtualization in the BIOS ([Docker help](https://docs.docker.com/desktop/troubleshoot-and-support/troubleshoot/topics/)). |
| `Repository not found` | Your GitHub account has no access to the project yet. Ask its owner to add you. |
| `no configuration file provided` | You are in the wrong folder. Go to the folder `SupportSystem`. |
| `Create the file .env first` | Do step 3. |
| `address already in use`, `port is already allocated` or `ports are not available` | Another program uses port 5173, 8000 or 5434. Close it. It is often `make dev` in another window. |
| `container messagesafe-api-1 exited (1)` | Run `docker compose logs api` to see the reason. |
| `password authentication failed` | The database was created with the passwords of another `.env`. Run `docker compose down -v`, which deletes all saved cases, then start again. |
| You have to sign in again after reloading the page | Safari does not keep the sign-in on `localhost`. Use Chrome, Edge or Firefox. |
| The app says `The server cannot be reached` | Check that <http://localhost:5173> works on the computer, then run `adb reverse tcp:8000 tcp:8000` again. |
| `adb devices` shows no phone, or `unauthorized` | Unlock the phone and accept the question. On Windows, some phones need a [USB driver](https://developer.android.com/studio/run/oem-usb). |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Remove the old MessageSafe app from the phone, then install again. |
