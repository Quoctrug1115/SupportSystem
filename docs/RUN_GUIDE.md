# Running MessageSafe on your computer

*Bản tiếng Việt: [RUN_GUIDE.vi.md](RUN_GUIDE.vi.md)*

This guide is for Windows, macOS and Linux. You can run MessageSafe **with Docker** or **without Docker**. Both ways
start the same web app at the same addresses. Parts 1 to 5 need no programming knowledge.

**Do I have to run the backend?** Yes, the web app and the Android app get everything from it. But you never
start it on its own: one command starts the database, the backend and the web app together.

## Choose a way

| | With Docker | Without Docker |
|---|---|---|
| Choose it if | Docker already works on your computer, or you want to install it | You have no Docker, or it does not start |
| Windows | 10 (22H2) or 11 (23H2 or newer) | 10 or 11 |
| macOS | One of the three newest versions | 13.5 or newer |
| Linux | Ubuntu 22.04 or newer, Linux Mint 21 or newer | The same |
| Memory (RAM) | 8 GB | 4 GB |
| Download for the first start | 400 MB, and 600 MB for Docker Desktop | 200 MB |
| Read | Parts 1, 2 and 4 | Parts 1, 3 and 4 |

- If one way does not work on your computer, use the other one.
- Do not run both at the same time, because they use the same addresses.
- Each way has its own database, so you do not see the cases that you saved the other way.

The Android app is in part 5, changing the code in part 6.

## 1. Download the project (once)

1. Install Git:
   - **Windows:** [Git for Windows](https://git-scm.com/downloads/win), with the default answers.
   - **macOS:** open Terminal and run `git --version`. If Git is missing, macOS offers to install it.
   - **Ubuntu or Linux Mint:** `sudo apt install git`
2. Open PowerShell on Windows (not as administrator), or Terminal on macOS and Linux, and run:

   ```bash
   git clone https://github.com/Quoctrug1115/SupportSystem.git
   cd SupportSystem
   ```

Run all commands below in this folder. In a new window, run `cd SupportSystem` first.

On Windows, do not move the folder to the Desktop or to Documents. OneDrive often copies these two to the internet, which
disturbs the database.

## 2. With Docker

### Install Docker (once)

Run `docker compose version`. If it shows a version, Docker is installed and you can go on with
[Start with Docker](#start-with-docker).

**Windows** 10 (22H2) or 11 (23H2 or newer), Home edition included

1. Check the version: press `Windows + R`, enter `winver`. If it is older, install the Windows updates first.
2. Check virtualization: press `Ctrl + Shift + Esc`, choose **Performance**, then **CPU**. It must say
   **Virtualization: Enabled**. If not,
   [turn it on](https://support.microsoft.com/windows/enable-virtualization-on-windows-c5578302-6e43-4b4b-a449-8ced115f58e1).
3. In the Start menu, right-click PowerShell, choose **Run as administrator**, and run
   `wsl --install --no-distribution`. Then restart the computer.
4. Install [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/), the version for x86_64. Keep
   the answers it recommends: **Per-user** installation and **WSL 2**.
5. Open **Docker Desktop** from the Start menu and accept the terms. You can skip the sign-in. Wait until it says that
   the engine is running.

**macOS**, one of the three newest versions

1. Open the Apple menu, then **About This Mac**, to see the version and the chip.
2. Download [Docker Desktop](https://docs.docker.com/desktop/setup/install/mac-install/) for **Apple silicon** (M1 or
   newer) or for **Intel chip**. Open the file and drag Docker to **Applications**.
3. Open **Docker** in Applications and accept the terms. You can skip the sign-in. Wait until it says that the engine is
   running.

**Ubuntu or Linux Mint**

```bash
sudo apt install docker.io docker-compose-v2 docker-buildx
sudo usermod -aG docker $USER
```

Then restart the computer.

**Check it** on every system: open a new PowerShell or Terminal window and run

```bash
docker run --rm hello-world
```

Docker works if you see `Hello from Docker!`.

On Windows and macOS, open Docker Desktop every time before you start MessageSafe.

### Start with Docker

Create the passwords, only the first time:

```bash
docker compose -f setup.yml run --rm setup
```

The last line shows the password of the demo accounts. Then start MessageSafe:

```bash
docker compose up -d --build --wait
```

The first start takes a few minutes. MessageSafe is ready when you see `Healthy` three times and can type again. Go on
with [part 4](#4-open-the-web-app).

### Later, with Docker

| To | Run |
|---|---|
| Stop, and keep the saved cases | `docker compose stop` |
| Start again, also without internet | `docker compose up -d --wait` |
| Get the newest version | `git pull`, then `docker compose up -d --build --wait` |
| Delete all saved cases and start from zero | `docker compose down -v`, then `docker compose up -d --build --wait` |

## 3. Without Docker

### Install uv (once)

[uv](https://docs.astral.sh/uv/) is a small tool. It downloads everything else that MessageSafe needs, such as Python and
the database PostgreSQL, into your user folder. You do not need administrator rights.

**Windows**, in PowerShell (not as administrator):

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

**macOS, Ubuntu or Linux Mint**, in Terminal. If Linux has no `curl`, run `sudo apt install curl` first.

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

**Check it** on every system: open a new PowerShell or Terminal window and run

```bash
uv --version
```

uv works if you see a version number.

### Start without Docker

```bash
uv run start.py
```

The first start takes a few minutes. It also creates the passwords and shows the one of the demo accounts. MessageSafe
is ready when you see `MessageSafe is running`. Leave this window open and go on with [part 4](#4-open-the-web-app).

### Later, without Docker

| To | Do |
|---|---|
| Stop, and keep the saved cases | Press `Ctrl + C` in the window |
| Start again, also without internet | `uv run start.py` |
| Get the newest version | Stop, `git pull`, then `uv run start.py` |
| Delete all saved cases and start from zero | Stop, delete the folder `local-data`, then `uv run start.py` |

## 4. Open the web app

Open <http://localhost:5173> in Chrome, Edge or Firefox. Sign in as `viewer`, `analyst` or `admin`. All three use the
password that you saw at the first start. To see it again:

| Windows | macOS, Linux |
|---|---|
| `Select-String DEMO_PASSWORD .env` | `grep DEMO_PASSWORD .env` |

The passwords in the file `.env` are for your computer only. Do not send this file to anyone and do not commit it.

**Encrypted address:** <https://localhost:8443> opens the same web app over https. In Safari, always use this one.
The first time, the browser warns you, because your computer made the certificate itself. Choose **Advanced**
(in Safari **Show Details**) and continue to the page.

## 5. Android app

There is no iPhone version. Start MessageSafe on the computer first (part 2 or 3), because the app uses the same backend.
You also need the file `app-release.apk`. It is not on GitHub, ask the main developer for it.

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
   adb reverse tcp:8443 tcp:8443
   ```

5. Open MessageSafe on the phone and sign in with the same accounts.

Run the two `adb reverse` lines again each time you reconnect the cable. An Android emulator works the same way,
without steps 2 and 3.

### Encrypted connection

You set this up once. It also works without a cable.

1. On the sign-in page of the app, choose **Change**, enter `https://localhost:8443` and choose **Save**. The app shows
   a code.
2. On the computer, sign in to the web app and open **Privacy**. If you see the same code there, choose
   **It is the same** in the app.

**Without a cable:** the phone and the computer must be in the same Wi-Fi.

1. Add the line `HTTPS_BIND=0.0.0.0` to the file `.env` and start MessageSafe again, with `docker compose up -d --wait`,
   or without Docker with `Ctrl + C` and `uv run start.py`. If the computer asks whether to allow connections, allow them.
2. Find the address of the computer, for example `192.168.1.5`: `ipconfig` on Windows, `ipconfig getifaddr en0` on macOS,
   `hostname -I` on Linux.
3. In the app, enter `https://192.168.1.5:8443` with your address, and compare the code as above.

Everyone in this Wi-Fi can then open the sign-in page. When you no longer need it, remove the line and start MessageSafe
again. The Wi-Fi of a school often blocks such connections. Use the cable there.

## 6. Changing the code

**Without Docker:** change a file, press `Ctrl + C` and run `uv run start.py` again. This is enough for small changes.

**With Docker**, the backend and the web app update as soon as you save a file, and you can run the tests. You also need:

| | macOS | Ubuntu 24.04, Linux Mint 22 |
|---|---|---|
| make | `xcode-select --install` | `sudo apt install make` |
| Python 3.12 | `brew install python@3.12` | `sudo apt install python3.12-venv` |
| Node 24 | [nodejs.org](https://nodejs.org/en/download), choose version 24 | [nodejs.org](https://nodejs.org/en/download), choose version 24 |

**Windows:** run `wsl --install -d Ubuntu-24.04`. In Docker Desktop, open Settings > Resources > WSL Integration and
turn on Ubuntu-24.04. Then work inside Ubuntu, exactly as on Linux, and download the project there again.

Stop MessageSafe first if it is running, because all ways use the same ports:

- Started without Docker: press `Ctrl + C`.
- Started with Docker on macOS or Linux: `docker compose stop`. Your saved cases stay.
- Started with Docker on Windows: `docker compose down -v` in the folder from part 1. This deletes the cases saved there.

Then run in the project folder:

```bash
make setup     # once
make dev       # starts everything, stop with Ctrl+C
```

`make help` lists all other commands, for example the tests. The [README](../README.md) explains the project.

## Problems

### Both ways

| What you see | What to do |
|---|---|
| `Repository not found` | Your GitHub account has no access to the project yet. Ask its owner to add you. |
| `Cannot use port`, `address already in use`, `port is already allocated` or `ports are not available` | Another program uses port 5173, 8443, 8000 or 5434. Often it is MessageSafe itself, started the other way or in another window. Stop it. If you find nothing, restart the computer. |
| You have to sign in again after reloading the page | Safari does not keep the sign-in on <http://localhost:5173>. Use <https://localhost:8443>. |

### With Docker

| What you see | What to do |
|---|---|
| `failed to connect to the docker API`, `Cannot connect to the Docker daemon` or `error during connect` | Docker is not running. Open Docker Desktop, wait until the engine is running, try again. |
| `permission denied while trying to connect to the docker API` (Linux) | Run the two commands for Linux from part 2 again, then restart the computer. |
| Docker Desktop reports a problem with WSL or virtualization | Run `wsl --update` and restart the computer. If that does not help, check virtualization as in part 2 ([Docker help](https://docs.docker.com/desktop/troubleshoot-and-support/troubleshoot/topics/#docker-desktop-fails-due-to-virtualization-not-working)). |
| `no configuration file provided` | You are in the wrong folder. Go to the folder `SupportSystem`. |
| `Create the file .env first` | Create the passwords, see [Start with Docker](#start-with-docker). |
| `container messagesafe-api-1 exited (1)` | Run `docker compose logs api` to see the reason. |
| `password authentication failed` | The database was created with the passwords of another `.env`. Run `docker compose down -v`, which deletes all saved cases, then start again. |

### Without Docker

| What you see | What to do |
|---|---|
| `uv` is not recognized, or `command not found` | Open a new PowerShell or Terminal window. |
| `Failed to spawn: start.py` | You are in the wrong folder. Go to the folder `SupportSystem`. |
| A download fails, or `The web app could not be built` | Check the internet connection, then run `uv run start.py` again. It keeps what it already has. |
| `The database was created with the password of another .env file` | Put the old `.env` back. Or delete the folder `local-data`, which deletes all saved cases. |
| `initdb failed` or `pg_ctl failed` on Windows | Accents in the name of your Windows user can cause this. Download the project again into `C:\`, and run `$env:UV_CACHE_DIR = "C:\uv"` in PowerShell before each start. |
| `doesn't have a source distribution or wheel for the current platform` on Windows | Your computer has an ARM chip. Run `$env:UV_PYTHON_ARCH = "x86_64"` in PowerShell before each start. |

### Android app

| What you see | What to do |
|---|---|
| `The server cannot be reached` | Check that <http://localhost:5173> works on the computer, then run the two `adb reverse` lines again. |
| `This is a different server, or it has a new certificate` | You changed between with and without Docker, or started from zero. On the sign-in page, choose **Change**, **Save**, and compare the code again. |
| `adb devices` shows no phone, or `unauthorized` | Unlock the phone and accept the question. On Windows, some phones need a [USB driver](https://developer.android.com/studio/run/oem-usb). |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Remove the old MessageSafe app from the phone, then install again. |

## Sources

All pages were opened on 2 January 2027. The steps for Windows and macOS follow these pages. So far, we have tried this guide
only on Linux.

| Source | Used for |
|---|---|
| Docker: [Windows](https://docs.docker.com/desktop/setup/install/windows-install/), [macOS](https://docs.docker.com/desktop/setup/install/mac-install/), [Ubuntu](https://docs.docker.com/engine/install/ubuntu/), [after the installation on Linux](https://docs.docker.com/engine/install/linux-postinstall/), [troubleshooting](https://docs.docker.com/desktop/troubleshoot-and-support/troubleshoot/topics/) | Part 2: requirements and installation. Windows Home is enough, because MessageSafe only uses Linux containers |
| Microsoft: [virtualization](https://support.microsoft.com/windows/enable-virtualization-on-windows-c5578302-6e43-4b4b-a449-8ced115f58e1), [WSL commands](https://learn.microsoft.com/en-us/windows/wsl/basic-commands) | Parts 2 and 6: what Docker needs on Windows, and Ubuntu inside Windows |
| uv: [installation](https://docs.astral.sh/uv/getting-started/installation/), [running scripts](https://docs.astral.sh/uv/guides/scripts/) | Part 3: installing uv, and why `uv run start.py` is enough |
| [Certificates for localhost](https://letsencrypt.org/docs/certificates-for-localhost/), Let's Encrypt | Part 4: no authority can issue a certificate for this address, so the computer makes its own |
| [Bug 231035](https://bugs.webkit.org/show_bug.cgi?id=231035), WebKit | Part 4: why Safari does not keep the sign-in on <http://localhost:5173> |
| Android Developers: [adb](https://developer.android.com/tools/releases/platform-tools), [developer options](https://developer.android.com/studio/debug/dev-options), [USB drivers](https://developer.android.com/studio/run/oem-usb) | Part 5: connecting the phone |
| [winget](https://github.com/microsoft/winget-pkgs/tree/master/manifests/g/Google/PlatformTools), [Homebrew](https://formulae.brew.sh/cask/android-platform-tools) | Part 5: the commands that install `adb` |
| [Git for Windows](https://git-scm.com/downloads/win), [Node.js](https://nodejs.org/en/download), [Python 3.12 on Homebrew](https://formulae.brew.sh/formula/python@3.12) | Parts 1 and 6: other programs to install |
