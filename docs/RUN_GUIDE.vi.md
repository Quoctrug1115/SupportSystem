# Chạy MessageSafe trên máy của bạn

*English version: [RUN_GUIDE.md](RUN_GUIDE.md)*

Hướng dẫn này dùng cho Windows, macOS và Linux. Phần 1 và phần 2 không cần biết lập trình.

**Có phải chạy backend không?** Có, vì web và app Android đều lấy mọi thứ từ backend. Nhưng bạn không phải bật
riêng: một lệnh duy nhất bật cả database, backend và web.

| Bạn muốn | Đọc |
|---|---|
| Dùng web | Phần 1 |
| Dùng app Android | Phần 1 và phần 2 |
| Sửa code | Phần 3 |

## 1. Web

### Bước 1. Cài Docker và Git (chỉ làm một lần)

**Windows** 10 (bản 22H2) hoặc 11 (bản 23H2 trở lên), dùng được cả bản Home, RAM từ 8 GB

1. Bấm chuột phải vào PowerShell, chọn **Run as administrator**, chạy lệnh `wsl --install --no-distribution`, rồi
   khởi động lại máy.
2. Cài [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/). Nếu được hỏi chọn
   backend, chọn **WSL 2**.
3. Cài [Git](https://git-scm.com/downloads/win), giữ nguyên các lựa chọn mặc định.

**macOS**, một trong ba phiên bản mới nhất

1. Mở **About This Mac** để xem máy dùng chip gì. Cài
   [Docker Desktop](https://docs.docker.com/desktop/setup/install/mac-install/) bản **Apple silicon** (chip M1 trở
   lên) hoặc bản **Intel chip**.
2. Mở Terminal, chạy `git --version`. Nếu máy chưa có Git, macOS sẽ hỏi để cài.

**Ubuntu hoặc Linux Mint**. Nếu lệnh `docker compose version` đã chạy được thì chỉ cần cài Git.

```bash
sudo apt install git docker.io docker-compose-v2 docker-buildx
sudo usermod -aG docker $USER
```

Sau đó khởi động lại máy.

Trên Windows và macOS, mỗi lần dùng MessageSafe phải mở **Docker Desktop** trước và chờ nó khởi động xong. Lần đầu,
bấm đồng ý với điều khoản của Docker. Phần đăng nhập có thể bỏ qua.

### Bước 2. Tải dự án về (chỉ làm một lần)

Mở PowerShell trên Windows, hoặc Terminal trên macOS và Linux:

```bash
git clone https://github.com/Quoctrug1115/SupportSystem.git
cd SupportSystem
```

Mọi lệnh bên dưới đều chạy trong thư mục này.

### Bước 3. Tạo mật khẩu (chỉ làm một lần)

```bash
docker compose -f setup.yml run --rm setup
```

Lệnh này tạo file `.env` chứa mật khẩu ngẫu nhiên cho riêng máy bạn. Dòng cuối cùng hiện mật khẩu của các tài khoản
demo. Không gửi file này cho ai và không commit nó.

### Bước 4. Bật hệ thống

```bash
docker compose up -d --build --wait
```

Lần đầu phải tải khoảng 400 MB nên mất vài phút. Khi thấy chữ `Healthy` ba lần và gõ lệnh tiếp được là đã xong.

### Bước 5. Mở web

Mở <http://localhost:5173> bằng Chrome, Edge hoặc Firefox. Đăng nhập bằng `viewer`, `analyst` hoặc `admin`. Cả ba
tài khoản dùng chung mật khẩu ở bước 3. Muốn xem lại mật khẩu:

| Windows | macOS, Linux |
|---|---|
| `Select-String DEMO_PASSWORD .env` | `grep DEMO_PASSWORD .env` |

### Những lần sau

| Bạn muốn | Chạy lệnh |
|---|---|
| Tắt, giữ lại các hồ sơ đã lưu | `docker compose stop` |
| Bật lại | lệnh ở bước 4, lần này chỉ mất vài giây |
| Lấy bản mới nhất | `git pull`, rồi lệnh ở bước 4 |
| Xóa hết hồ sơ đã lưu và làm lại từ đầu | `docker compose down -v`, rồi lệnh ở bước 4 |

## 2. App Android

Không có bản cho iPhone. Phải bật hệ thống trước (phần 1), vì app dùng chung backend với web. Bạn cũng cần file
`app-release.apk`. File này không có trên GitHub, hãy xin người code chính.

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
   ```

5. Mở MessageSafe trên điện thoại, đăng nhập bằng cùng tài khoản.

Mỗi lần cắm lại cáp, chạy lại dòng `adb reverse`. Máy ảo Android cũng làm như vậy, chỉ bỏ qua bước 2 và 3.

## 3. Sửa code

Với cách này, backend và web tự cập nhật ngay khi bạn lưu file. Ngoài Docker, cần cài thêm:

| | macOS | Ubuntu 24.04, Linux Mint 22 |
|---|---|---|
| make | `xcode-select --install` | `sudo apt install make` |
| Python 3.12 | `brew install python@3.12` | `sudo apt install python3.12-venv` |
| Node 24 | [nodejs.org](https://nodejs.org/en/download), chọn phiên bản 24 | [nodejs.org](https://nodejs.org/en/download), chọn phiên bản 24 |

**Windows:** chạy `wsl --install -d Ubuntu-24.04`. Trong Docker Desktop, mở Settings > Resources > WSL Integration và
bật Ubuntu-24.04. Sau đó làm việc trong Ubuntu, giống hệt trên Linux, và tải lại dự án ở trong đó.

Nếu trước đó đã dùng phần 1, hãy tắt nó trước, vì hai cách dùng chung các cổng:

- macOS, Linux: `docker compose stop`. Các hồ sơ đã lưu vẫn còn.
- Windows: `docker compose down -v` trong thư mục của phần 1. Lệnh này xóa các hồ sơ đã lưu ở đó.

Rồi chạy trong thư mục dự án:

```bash
make setup     # chỉ chạy một lần
make dev       # bật tất cả, dừng bằng Ctrl+C
```

`make help` liệt kê các lệnh khác, ví dụ lệnh chạy test. [README](../README.md) (tiếng Anh) giải thích về dự án.

## Khi gặp lỗi

| Bạn thấy | Cách xử lý |
|---|---|
| `Cannot connect to the Docker daemon` hoặc `error during connect` | Docker chưa chạy. Mở Docker Desktop, chờ nó chạy xong rồi thử lại. |
| Docker Desktop báo lỗi về WSL hoặc virtualization | Chạy `wsl --update`. Nếu chưa được, bật ảo hóa (virtualization) trong BIOS ([hướng dẫn của Docker](https://docs.docker.com/desktop/troubleshoot-and-support/troubleshoot/topics/)). |
| `Repository not found` | Tài khoản GitHub của bạn chưa có quyền vào dự án. Nhờ chủ dự án thêm bạn vào. |
| `no configuration file provided` | Bạn đang ở sai thư mục. Chuyển vào thư mục `SupportSystem`. |
| `Create the file .env first` | Làm bước 3. |
| `address already in use`, `port is already allocated` hoặc `ports are not available` | Chương trình khác đang dùng cổng 5173, 8000 hoặc 5434. Tắt nó đi. Thường là `make dev` ở một cửa sổ khác. |
| `container messagesafe-api-1 exited (1)` | Chạy `docker compose logs api` để xem lý do. |
| `password authentication failed` | Database được tạo bằng mật khẩu của một file `.env` khác. Chạy `docker compose down -v`, lệnh này xóa hết hồ sơ đã lưu, rồi bật lại. |
| Tải lại trang thì phải đăng nhập lại | Safari không giữ đăng nhập trên `localhost`. Dùng Chrome, Edge hoặc Firefox. |
| App báo `The server cannot be reached` | Kiểm tra <http://localhost:5173> có mở được trên máy tính không, rồi chạy lại `adb reverse tcp:8000 tcp:8000`. |
| `adb devices` không hiện điện thoại, hoặc hiện `unauthorized` | Mở khóa điện thoại và bấm đồng ý. Trên Windows, một số máy cần cài thêm [driver USB](https://developer.android.com/studio/run/oem-usb). |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Gỡ bản MessageSafe cũ trên điện thoại, rồi cài lại. |
