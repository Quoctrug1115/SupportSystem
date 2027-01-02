# Chạy MessageSafe trên máy của bạn

*English version: [RUN_GUIDE.md](RUN_GUIDE.md)*

Hướng dẫn này dùng cho Windows, macOS và Linux. Có hai cách chạy MessageSafe: **có Docker** và **không có Docker**. Cả
hai đều mở cùng trang web, ở cùng địa chỉ. Phần 1 đến phần 5 không cần biết lập trình.

**Có phải chạy backend không?** Có, vì web và app Android đều lấy mọi thứ từ backend. Nhưng bạn không phải bật
riêng: một lệnh duy nhất bật cả database, backend và web.

## Chọn cách chạy

| | Có Docker | Không có Docker |
|---|---|---|
| Chọn khi | Máy đã chạy được Docker, hoặc bạn muốn cài Docker | Máy không có Docker, hoặc Docker không chạy được |
| Windows | 10 (bản 22H2) hoặc 11 (bản 23H2 trở lên) | 10 hoặc 11 |
| macOS | Một trong ba phiên bản mới nhất | 13.5 trở lên |
| Linux | Ubuntu 22.04 trở lên, Linux Mint 21 trở lên | Như bên trái |
| Bộ nhớ (RAM) | 8 GB | 4 GB |
| Dung lượng tải cho lần đầu | 400 MB, thêm 600 MB nếu cài Docker Desktop | 200 MB |
| Đọc | Phần 1, 2 và 4 | Phần 1, 3 và 4 |

- Nếu một cách không chạy được trên máy bạn, hãy dùng cách kia.
- Không chạy hai cách cùng lúc, vì chúng dùng chung địa chỉ.
- Mỗi cách có database riêng, nên hồ sơ lưu ở cách này không hiện ở cách kia.

App Android ở phần 5, sửa code ở phần 6.

## 1. Tải dự án về (chỉ làm một lần)

1. Cài Git:
   - **Windows:** [Git for Windows](https://git-scm.com/downloads/win), giữ nguyên các lựa chọn mặc định.
   - **macOS:** mở Terminal, chạy `git --version`. Nếu máy chưa có Git, macOS sẽ hỏi để cài.
   - **Ubuntu hoặc Linux Mint:** `sudo apt install git`
2. Mở PowerShell trên Windows (không mở bằng quyền administrator), hoặc Terminal trên macOS và Linux, rồi chạy:

   ```bash
   git clone https://github.com/Quoctrug1115/SupportSystem.git
   cd SupportSystem
   ```

Mọi lệnh bên dưới đều chạy trong thư mục này. Mỗi khi mở cửa sổ mới, chạy `cd SupportSystem` trước.

Trên Windows, đừng chuyển thư mục này ra Desktop hay vào Documents. OneDrive thường tự chép hai nơi đó lên mạng, làm
database bị lỗi.

## 2. Có Docker

### Cài Docker (chỉ làm một lần)

Chạy `docker compose version`. Nếu hiện số phiên bản thì máy đã có Docker, bạn sang luôn mục
[Bật bằng Docker](#bật-bằng-docker).

**Windows** 10 (bản 22H2) hoặc 11 (bản 23H2 trở lên), dùng được cả bản Home

1. Kiểm tra phiên bản: bấm `Windows + R`, nhập `winver`. Nếu máy cũ hơn, hãy cập nhật Windows trước.
2. Kiểm tra ảo hóa: bấm `Ctrl + Shift + Esc`, chọn **Performance** (Hiệu suất), rồi **CPU**. Phải thấy
   **Virtualization: Enabled** (ảo hóa đang bật). Nếu chưa bật,
   [làm theo hướng dẫn này](https://support.microsoft.com/windows/enable-virtualization-on-windows-c5578302-6e43-4b4b-a449-8ced115f58e1).
3. Trong menu Start, bấm chuột phải vào PowerShell, chọn **Run as administrator**, chạy lệnh
   `wsl --install --no-distribution`, rồi khởi động lại máy.
4. Cài [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/), bản x86_64. Giữ các lựa chọn
   được đề xuất: cài kiểu **Per-user** (chỉ cho tài khoản của bạn) và **WSL 2**.
5. Mở **Docker Desktop** từ menu Start, bấm đồng ý với điều khoản. Phần đăng nhập có thể bỏ qua. Chờ đến khi nó báo
   engine đang chạy.

**macOS**, một trong ba phiên bản mới nhất

1. Mở menu Apple, chọn **About This Mac** (Giới thiệu về máy Mac này) để xem phiên bản và loại chip.
2. Tải [Docker Desktop](https://docs.docker.com/desktop/setup/install/mac-install/) bản **Apple silicon** (chip M1 trở
   lên) hoặc bản **Intel chip**. Mở file vừa tải và kéo Docker vào **Applications** (Ứng dụng).
3. Mở **Docker** trong Applications, bấm đồng ý với điều khoản. Phần đăng nhập có thể bỏ qua. Chờ đến khi nó báo engine
   đang chạy.

**Ubuntu hoặc Linux Mint**

```bash
sudo apt install docker.io docker-compose-v2 docker-buildx
sudo usermod -aG docker $USER
```

Sau đó khởi động lại máy.

**Kiểm tra** trên mọi hệ điều hành: mở cửa sổ PowerShell hoặc Terminal mới và chạy

```bash
docker run --rm hello-world
```

Thấy dòng `Hello from Docker!` là Docker đã chạy được.

Trên Windows và macOS, mỗi lần dùng MessageSafe phải mở Docker Desktop trước.

### Bật bằng Docker

Tạo mật khẩu, chỉ làm lần đầu:

```bash
docker compose -f setup.yml run --rm setup
```

Dòng cuối cùng hiện mật khẩu của các tài khoản demo. Sau đó bật MessageSafe:

```bash
docker compose up -d --build --wait
```

Lần đầu mất vài phút. Khi thấy chữ `Healthy` ba lần và gõ lệnh tiếp được là đã xong. Sang [phần 4](#4-mở-web).

### Những lần sau, có Docker

| Bạn muốn | Chạy lệnh |
|---|---|
| Tắt, giữ lại các hồ sơ đã lưu | `docker compose stop` |
| Bật lại, không có internet cũng được | `docker compose up -d --wait` |
| Lấy bản mới nhất | `git pull`, rồi `docker compose up -d --build --wait` |
| Xóa hết hồ sơ đã lưu và làm lại từ đầu | `docker compose down -v`, rồi `docker compose up -d --build --wait` |

## 3. Không có Docker

### Cài uv (chỉ làm một lần)

[uv](https://docs.astral.sh/uv/) là một công cụ nhỏ. Nó tự tải mọi thứ MessageSafe cần, như Python và database PostgreSQL,
vào thư mục người dùng của bạn. Không cần quyền quản trị máy.

**Windows**, trong PowerShell (không mở bằng quyền administrator):

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

**macOS, Ubuntu hoặc Linux Mint**, trong Terminal. Nếu Linux chưa có `curl`, chạy `sudo apt install curl` trước.

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

**Kiểm tra** trên mọi hệ điều hành: mở cửa sổ PowerShell hoặc Terminal mới và chạy

```bash
uv --version
```

Thấy số phiên bản là uv đã chạy được.

### Bật không cần Docker

```bash
uv run start.py
```

Lần đầu mất vài phút. Lệnh này cũng tự tạo mật khẩu và hiện mật khẩu của các tài khoản demo. Khi thấy dòng
`MessageSafe is running` là đã xong. Để nguyên cửa sổ đó và sang [phần 4](#4-mở-web).

### Những lần sau, không có Docker

| Bạn muốn | Cách làm |
|---|---|
| Tắt, giữ lại các hồ sơ đã lưu | Bấm `Ctrl + C` trong cửa sổ đó |
| Bật lại, không có internet cũng được | `uv run start.py` |
| Lấy bản mới nhất | Tắt, `git pull`, rồi `uv run start.py` |
| Xóa hết hồ sơ đã lưu và làm lại từ đầu | Tắt, xóa thư mục `local-data`, rồi `uv run start.py` |

## 4. Mở web

Mở <http://localhost:5173> bằng Chrome, Edge hoặc Firefox. Đăng nhập bằng `viewer`, `analyst` hoặc `admin`. Cả ba
tài khoản dùng chung mật khẩu đã hiện ở lần bật đầu tiên. Muốn xem lại mật khẩu:

| Windows | macOS, Linux |
|---|---|
| `Select-String DEMO_PASSWORD .env` | `grep DEMO_PASSWORD .env` |

Mật khẩu trong file `.env` chỉ dùng cho máy của bạn. Không gửi file này cho ai và không commit nó.

**Địa chỉ có mã hóa:** <https://localhost:8443> mở cùng trang web đó qua https. Trên Safari, luôn dùng địa chỉ này.
Lần đầu trình duyệt sẽ cảnh báo, vì chứng chỉ do chính máy bạn tạo ra. Chọn **Advanced** (Nâng cao), trên Safari là
**Show Details** (Hiển thị chi tiết), rồi tiếp tục vào trang.

## 5. App Android

Không có bản cho iPhone. Phải bật MessageSafe trên máy tính trước (phần 2 hoặc 3), vì app dùng chung backend với web. Bạn
cũng cần file `app-release.apk`. File này không có trên GitHub, hãy xin người code chính.

1. Cài `adb`, công cụ nối máy tính với điện thoại:

   | Windows | macOS | Linux |
   |---|---|---|
   | `winget install Google.PlatformTools`, rồi mở PowerShell mới | `brew install --cask android-platform-tools` (cần có [Homebrew](https://brew.sh)) | `sudo apt install adb` |

2. Trên điện thoại, bật **Developer options** (Tùy chọn nhà phát triển) và **USB debugging** (Gỡ lỗi USB)
   ([cách bật](https://developer.android.com/studio/debug/dev-options)).
3. Cắm điện thoại vào máy tính bằng cáp USB, bấm đồng ý khi điện thoại hỏi.
4. Chạy các lệnh sau trong thư mục chứa file APK. Lệnh đầu tiên phải hiện điện thoại của bạn kèm chữ `device`.

   ```bash
   adb devices
   adb install -r app-release.apk
   adb reverse tcp:8000 tcp:8000
   adb reverse tcp:8443 tcp:8443
   ```

5. Mở MessageSafe trên điện thoại, đăng nhập bằng cùng tài khoản.

Mỗi lần cắm lại cáp, chạy lại hai dòng `adb reverse`. Máy ảo Android cũng làm như vậy, chỉ bỏ qua bước 2 và 3.

### Kết nối có mã hóa

Chỉ cần thiết lập một lần. Cách này dùng được cả khi không cắm cáp.

1. Ở trang đăng nhập của app, chọn **Change**, nhập `https://localhost:8443` rồi chọn **Save**. App hiện một mã.
2. Trên máy tính, đăng nhập vào web và mở trang **Privacy**. Nếu thấy đúng mã đó, chọn **It is the same** trong app.

**Không cắm cáp:** điện thoại và máy tính phải dùng chung một mạng Wi-Fi.

1. Thêm dòng `HTTPS_BIND=0.0.0.0` vào file `.env` rồi bật lại MessageSafe, bằng `docker compose up -d --wait`, hoặc nếu
   không có Docker thì bấm `Ctrl + C` và chạy `uv run start.py`. Nếu máy tính hỏi có cho phép kết nối không, chọn cho phép.
2. Xem địa chỉ của máy tính, ví dụ `192.168.1.5`: lệnh `ipconfig` trên Windows, `ipconfig getifaddr en0` trên macOS,
   `hostname -I` trên Linux.
3. Trong app, nhập `https://192.168.1.5:8443` với địa chỉ của máy bạn, rồi so mã như trên.

Khi đó ai trong mạng Wi-Fi này cũng mở được trang đăng nhập. Khi không cần nữa, hãy xóa dòng đó và bật lại MessageSafe.
Wi-Fi của trường thường chặn kiểu kết nối này, khi đó hãy dùng cáp.

## 6. Sửa code

**Không có Docker:** sửa file, bấm `Ctrl + C` rồi chạy lại `uv run start.py`. Cách này đủ cho các thay đổi nhỏ.

**Có Docker**, backend và web tự cập nhật ngay khi bạn lưu file, và bạn chạy được các bài test. Cần cài thêm:

| | macOS | Ubuntu 24.04, Linux Mint 22 |
|---|---|---|
| make | `xcode-select --install` | `sudo apt install make` |
| Python 3.12 | `brew install python@3.12` | `sudo apt install python3.12-venv` |
| Node 24 | [nodejs.org](https://nodejs.org/en/download), chọn phiên bản 24 | [nodejs.org](https://nodejs.org/en/download), chọn phiên bản 24 |

**Windows:** chạy `wsl --install -d Ubuntu-24.04`. Trong Docker Desktop, mở Settings > Resources > WSL Integration và
bật Ubuntu-24.04. Sau đó làm việc trong Ubuntu, giống hệt trên Linux, và tải lại dự án ở trong đó.

Nếu MessageSafe đang chạy thì tắt trước, vì các cách đều dùng chung cổng:

- Bật không cần Docker: bấm `Ctrl + C`.
- Bật bằng Docker trên macOS hoặc Linux: `docker compose stop`. Các hồ sơ đã lưu vẫn còn.
- Bật bằng Docker trên Windows: `docker compose down -v` trong thư mục của phần 1. Lệnh này xóa các hồ sơ đã lưu ở đó.

Rồi chạy trong thư mục dự án:

```bash
make setup     # chỉ chạy một lần
make dev       # bật tất cả, dừng bằng Ctrl+C
```

`make help` liệt kê các lệnh khác, ví dụ lệnh chạy test. [README](../README.md) (tiếng Anh) giải thích về dự án.

## Khi gặp lỗi

### Cả hai cách

| Bạn thấy | Cách xử lý |
|---|---|
| `Repository not found` | Tài khoản GitHub của bạn chưa có quyền vào dự án. Nhờ chủ dự án thêm bạn vào. |
| `Cannot use port`, `address already in use`, `port is already allocated` hoặc `ports are not available` | Chương trình khác đang dùng cổng 5173, 8443, 8000 hoặc 5434. Thường là chính MessageSafe, được bật bằng cách kia hoặc ở cửa sổ khác. Tắt nó đi. Nếu không tìm ra, khởi động lại máy. |
| Tải lại trang thì phải đăng nhập lại | Safari không giữ đăng nhập trên <http://localhost:5173>. Dùng <https://localhost:8443>. |

### Có Docker

| Bạn thấy | Cách xử lý |
|---|---|
| `failed to connect to the docker API`, `Cannot connect to the Docker daemon` hoặc `error during connect` | Docker chưa chạy. Mở Docker Desktop, chờ engine chạy xong rồi thử lại. |
| `permission denied while trying to connect to the docker API` (Linux) | Chạy lại hai lệnh dành cho Linux ở phần 2, rồi khởi động lại máy. |
| Docker Desktop báo lỗi về WSL hoặc virtualization | Chạy `wsl --update` rồi khởi động lại máy. Nếu chưa được, kiểm tra ảo hóa như ở phần 2 ([hướng dẫn của Docker](https://docs.docker.com/desktop/troubleshoot-and-support/troubleshoot/topics/#docker-desktop-fails-due-to-virtualization-not-working)). |
| `no configuration file provided` | Bạn đang ở sai thư mục. Chuyển vào thư mục `SupportSystem`. |
| `Create the file .env first` | Tạo mật khẩu, xem [Bật bằng Docker](#bật-bằng-docker). |
| `container messagesafe-api-1 exited (1)` | Chạy `docker compose logs api` để xem lý do. |
| `password authentication failed` | Database được tạo bằng mật khẩu của một file `.env` khác. Chạy `docker compose down -v`, lệnh này xóa hết hồ sơ đã lưu, rồi bật lại. |

### Không có Docker

| Bạn thấy | Cách xử lý |
|---|---|
| `uv` is not recognized, hoặc `command not found` | Mở cửa sổ PowerShell hoặc Terminal mới. |
| `Failed to spawn: start.py` | Bạn đang ở sai thư mục. Chuyển vào thư mục `SupportSystem`. |
| Tải về bị lỗi, hoặc `The web app could not be built` | Kiểm tra internet rồi chạy lại `uv run start.py`. Những gì đã tải xong vẫn được giữ lại. |
| `The database was created with the password of another .env file` | Đặt lại file `.env` cũ. Hoặc xóa thư mục `local-data`, việc này xóa hết hồ sơ đã lưu. |
| `initdb failed` hoặc `pg_ctl failed` trên Windows | Có thể do tên người dùng Windows của bạn có dấu. Tải lại dự án vào `C:\`, và mỗi lần trước khi bật, chạy `$env:UV_CACHE_DIR = "C:\uv"` trong PowerShell. |
| `doesn't have a source distribution or wheel for the current platform` trên Windows | Máy bạn dùng chip ARM. Mỗi lần trước khi bật, chạy `$env:UV_PYTHON_ARCH = "x86_64"` trong PowerShell. |

### App Android

| Bạn thấy | Cách xử lý |
|---|---|
| `The server cannot be reached` | Kiểm tra <http://localhost:5173> có mở được trên máy tính không, rồi chạy lại hai dòng `adb reverse`. |
| `This is a different server, or it has a new certificate` | Bạn vừa đổi giữa hai cách chạy, hoặc vừa làm lại từ đầu. Ở trang đăng nhập, chọn **Change**, **Save**, rồi so mã lại. |
| `adb devices` không hiện điện thoại, hoặc hiện `unauthorized` | Mở khóa điện thoại và bấm đồng ý. Trên Windows, một số máy cần cài thêm [driver USB](https://developer.android.com/studio/run/oem-usb). |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Gỡ bản MessageSafe cũ trên điện thoại, rồi cài lại. |

## Nguồn tham khảo

Tất cả các trang được mở ngày 02/01/2027. Các bước cho Windows và macOS được viết theo những trang này. Đến nay nhóm mới thử
hướng dẫn này trên Linux.

| Nguồn | Dùng cho |
|---|---|
| Docker: [Windows](https://docs.docker.com/desktop/setup/install/windows-install/), [macOS](https://docs.docker.com/desktop/setup/install/mac-install/), [Ubuntu](https://docs.docker.com/engine/install/ubuntu/), [sau khi cài trên Linux](https://docs.docker.com/engine/install/linux-postinstall/), [xử lý lỗi](https://docs.docker.com/desktop/troubleshoot-and-support/troubleshoot/topics/) | Phần 2: yêu cầu về máy và cách cài. Windows bản Home là đủ, vì MessageSafe chỉ dùng Linux container |
| Microsoft: [ảo hóa](https://support.microsoft.com/windows/enable-virtualization-on-windows-c5578302-6e43-4b4b-a449-8ced115f58e1), [các lệnh WSL](https://learn.microsoft.com/en-us/windows/wsl/basic-commands) | Phần 2 và 6: những gì Docker cần trên Windows, và Ubuntu chạy trong Windows |
| uv: [cài đặt](https://docs.astral.sh/uv/getting-started/installation/), [chạy script](https://docs.astral.sh/uv/guides/scripts/) | Phần 3: cách cài uv, và vì sao chỉ cần `uv run start.py` |
| [Certificates for localhost](https://letsencrypt.org/docs/certificates-for-localhost/), Let's Encrypt | Phần 4: không tổ chức nào cấp được chứng chỉ cho địa chỉ này, nên máy bạn phải tự tạo |
| [Bug 231035](https://bugs.webkit.org/show_bug.cgi?id=231035), WebKit | Phần 4: vì sao Safari không giữ đăng nhập trên <http://localhost:5173> |
| Android Developers: [adb](https://developer.android.com/tools/releases/platform-tools), [tùy chọn nhà phát triển](https://developer.android.com/studio/debug/dev-options), [driver USB](https://developer.android.com/studio/run/oem-usb) | Phần 5: kết nối điện thoại |
| [winget](https://github.com/microsoft/winget-pkgs/tree/master/manifests/g/Google/PlatformTools), [Homebrew](https://formulae.brew.sh/cask/android-platform-tools) | Phần 5: các lệnh cài `adb` |
| [Git for Windows](https://git-scm.com/downloads/win), [Node.js](https://nodejs.org/en/download), [Python 3.12 trên Homebrew](https://formulae.brew.sh/formula/python@3.12) | Phần 1 và 6: các chương trình khác cần cài |
