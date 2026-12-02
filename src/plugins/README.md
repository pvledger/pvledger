# Local plugins

Each plugin has a `plugin.yaml` inside its own directory under `paths.plugins`. Restart PVLedger to discover new manifests. New plugins start disabled. Use **Administration → Plugins** to enable or disable a plugin immediately.

- **Loan calculator** adds a page under **Plugins** for calculating the minimum monthly payment, total interest and payment schedule of a fixed-rate loan. [Manifest](loan_calculator/plugin.yaml)
- **Weekly cash flow estimates** adds daily cash flow to the dashboard from today through Sunday in UTC. [Manifest](weekly_estimates/plugin.yaml)

To add an API v1 page with plain text, copy the sample manifest and give it a unique ID. API v2 manifests select a bundled contribution by its ID. [Sample manifest](sample/plugin.yaml)
