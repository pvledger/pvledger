# PVLedger

Manage your finances privately

PVLedger is a self-hosted personal finance tool.

Copyright (c) 2026 Vadim Prishlyak. PVLedger is available under AGPL-3.0-only or a separate commercial license. Under the AGPL, operators of a modified network service must offer its corresponding source to users who interact with it remotely. For a proprietary modification, contact Vadim Prishlyak to obtain commercial terms. [License](LICENSE) · [Commercial licensing](mailto:pvadimr@pvadimr.com)

## Documentation

The Sphinx manuals cover installation, everyday use, backups, and project progress in [English](docs/doc/en/index.rst) and [Russian](docs/doc/ru/index.rst). See the [documentation build and publishing guide](docs/doc/en/publishing.rst) to preview both editions or deploy them to a static site. The application's **About** page links to the [PVLedger project website](https://pvledger.ru).

## System requirements

## Build and run

### Building and starting using docker compose



### Bulding from source



### Running


### Runninf on Windows


## Configuration and access

To do

## Extensions and specifications

A manifest-based plugin can contribute a namespaced page and a menu link. Copy the [sample](src/plugins/sample/plugin.yaml) to a directory under `paths.plugins`, give it a distinct ID, and restart. Enable it in Administration → Plugins. The manifest API v1 accepts `id`, `name`, `api_version`, `menu_label`, and `text`; the page renders the supplied text as plain text. Enable and disable take effect immediately.

See the [application specification](docs/spec/pvledger_application_spec.md) and [database specification](docs/spec/pvledger_database_spec.md).
