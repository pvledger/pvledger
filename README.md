# PVLedger

Manage your finances privately

PVLedger is a self-hosted personal finance tool.

Copyright (c) 2026 Vadim Prishlyak. PVLedger is available under AGPL-3.0-only or a separate commercial license. Under the AGPL, operators of a modified network service must offer its corresponding source to users who interact with it remotely. For a proprietary modification, contact Vadim Prishlyak to obtain commercial terms. [License](LICENSE) · [Commercial licensing](mailto:pvadimr@pvadimr.com)

## Documentation

The Sphinx manuals cover installation, everyday use, import and export, reports, backups, and upgrades. [English manual](docs/doc/en/index.rst) · [Russian manual](docs/doc/ru/index.rst)

The application's **About** page links to the project website. The publishing guide explains how to build and deploy both editions of the manual. [PVLedger website](https://pvledger.ru) · [Documentation publishing guide](docs/doc/en/publishing.rst)

## System requirements

- **Browser** for setup and everyday use.
- **Docker deployment** requires Docker with the Compose plugin and an available host port 8080 for the default configuration.
- **Linux x86-64 source build** requires a C++17 compiler, CMake 3.18 or later, Git, pkg-config, and development packages for SQLite 3.35 or later, OpenSSL, and JsonCpp. The default static build also needs binutils, static C/C++ runtimes, `libsqlite3.a`, and `libcrypto.a`. Install Python 3.8 or later to run the integration tests, or set `-DBUILD_TESTING=OFF` to build without the tests.
- **Windows installer** supports Windows 10 and 11 on x64.

## Build and run

### Run with Docker Compose

From the repository root, pull `pvadimr/pvledger:latest` from Docker Hub and start PVLedger in the background.

```sh
docker compose up --no-build -d
```

To build and run the image from your local checkout, use the `pvledger:local` tag.

```sh
PVLEDGER_IMAGE=pvledger:local docker compose up --build -d
```

Both commands use the same `pvledger-data` named volume for the configuration and database, so you can switch images and keep your data. Compose publishes port 8080 on host loopback (`127.0.0.1`). Open the setup page in your browser on first use. [Local setup](http://127.0.0.1:8080/setup)

Use `docker compose logs -f pvledger` to follow the logs and `docker compose down` to stop the stack while keeping the volume.

### Build from source

From the repository root, configure and build the Linux release, then run the tests.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DPVLEDGER_STATIC=ON
cmake --build build --parallel
(cd build && ctest --output-on-failure)
```

Use `-DPVLEDGER_STATIC=OFF` for a dynamically linked development build. The build guide covers dependency installation, native `.deb`, `.rpm`, and Arch packages, and Windows build commands. [Build and installation guide](docs/doc/en/build.rst)

The build produces `build/pvledger.cdx.json`, a CycloneDX 1.6 SBOM with the direct library dependencies resolved by CMake. The `pvledger-sbom` target generates the file on its own. Native packages and the Docker image carry it under `share/pvledger` alongside the application assets.

### Run on Linux

From the repository root, start the executable with the example configuration.

```sh
./build/pvledger -c src/config/config.yaml
```

This configuration stores the database at `src/config/data/pvledger.sqlite`. On the setup page, choose **Set up a fresh instance** to create the first administrator or **Restore from a backup** to reuse an existing ledger. For a packaged installation, start the service before opening setup. [Local setup](http://127.0.0.1:8080/setup) · [Native packages and services](docs/doc/en/build.rst#native-packages) · [First-run guide](docs/doc/en/guide.rst#first-run)

### Run on Windows

Run the x64 installer, then launch **PVLedger** from the Start menu. In the notification area, select **Open PVLedger** to start the server and open your browser. On first use, create an instance or restore a backup. The tray menu also lets you edit the configuration and stop the server. The helper stores the configuration and database under `%LOCALAPPDATA%\PVLedger`. [Windows installation](docs/doc/en/build.rst#windows-installation)

## Configuration and access

Use `pvledger -c /path/to/config.yaml` to select a configuration file. To create an instance with the default settings, pass a new YAML filename in an existing writable directory. PVLedger writes the file when setup completes and stores the database at `data/pvledger.sqlite` relative to that directory. All relative paths in the YAML resolve from the directory containing the file. [Example configuration](src/config/config.yaml)

| YAML key | Purpose |
| --- | --- |
| `app.host`, `app.port` | IPv4 bind address and TCP port. Defaults to `127.0.0.1:8080`. |
| `app.secure_cookie` | Set to `true` when serving PVLedger through an HTTPS reverse proxy. |
| `database.engine`, `database.sqlite.path` | Use `sqlite` and specify where to store the ledger. |
| `paths.languages`, `paths.plugins`, `paths.themes` | Directories for translations, plugins, and themes. |

On a standard installation, setup listens on loopback. For a server on another machine, connect through an SSH tunnel. Restart PVLedger after setup to apply a configured non-loopback address. [Remote setup instructions](docs/doc/en/guide.rst#first-run)

Administrators can access all records and manage users and instance settings. Read/Write users can edit finances linked to their own accounts and shared reference data, with edits to countries and currencies reserved for administrators. Viewers can read their own finances and shared reference data. [Users and preferences](docs/doc/en/guide.rst#users-and-preferences)

## Extensions and specifications

Use **Administration → Plugins** to enable the **Loan calculator** page or add **Weekly cash flow estimates** to the dashboard. You can also install a manifest-based plain-text page under `paths.plugins`. [Bundled plugins and manifest guide](src/plugins/README.md)

The JSON API is available under `/api/v1`. [API contract](docs/api/README.md) · [OpenAPI definition](docs/api/openapi.yaml)

[Application specification](docs/spec/pvledger_application_spec.md) · [Database specification](docs/spec/pvledger_database_spec.md)
