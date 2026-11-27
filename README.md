# Rice & Pasta

Flutter app for exploring rice and pasta recipes and managing a personal
collection.

## Assignment features

- Sanctum register, login, current-user, and logout flows.
- Named routes and centralized API constants.
- Rice and pasta recipe search and detail pages powered by TheMealDB.
- Authenticated CRUD for user-owned meal-time categories and rice dishes.
- Profile/about page with a locally selected profile photo.

## Add food to your collection

1. Sign in, then open the **Koleksi** tab.
2. In **Kategori makan**, add a category such as Sarapan or Makan Malam.
3. Open **Makanan**, choose **Tambah makanan**, and fill in the dish details.
4. The dish is saved to Laravel and appears in the list for the signed-in user.

Public recipes can also be saved from their detail page after a meal-time
category has been created.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## API setup

For Flutter Web on the same computer as the Laravel API, use the default
`http://127.0.0.1:8000/api`. Do not pass a `192.168.x.x` address to the web
app. The app ignores `API_BASE_URL` on web; use `WEB_API_BASE_URL` only when
you intentionally need a different web API. Run the additive database
migrations once, then start the backend and Flutter app in separate terminals:

```shell
cd "C:\Rice Pasta\rice-pasta-backend"
php artisan migrate
php artisan serve --host=127.0.0.1 --port=8000
```

```shell
cd "C:\Rice Pasta\rice_pasta_mobile"
flutter run -d chrome
```

The VS Code launch configuration also starts Chrome without overriding the
local API address. Android Emulator uses `http://10.0.2.2:8000/api`.

For a physical phone, start Laravel so it accepts connections from the network:

```shell
php artisan serve --host=0.0.0.0 --port=8000
```

Find the computer's current IPv4 address with `ipconfig`, then replace
`<IP-KOMPUTER>` in this command before running it:

```shell
flutter run --dart-define=API_BASE_URL=http://<IP-KOMPUTER>:8000/api
```

The phone and computer must be on the same network. Replace `<IP-KOMPUTER>`
with the computer's actual address; do not use that command for Chrome on the
same computer.

## Validation

```shell
flutter analyze
flutter test
```

In the backend folder, run `php artisan test` to verify auth routes and
user-scoped collection CRUD.
# rise_pasta_menu
