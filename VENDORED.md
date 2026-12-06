# Vendored sources

FlClash includes the complete source trees below, with its local patches already applied, but not their upstream Git histories. A normal clone or source archive contains both dependencies; building does not fetch their repositories or apply patches.

| Source in FlClash | Upstream snapshot | License and notices |
| --- | --- | --- |
| [mihomo fork](core/Clash.Meta/) | [chen08209/Clash.Meta @ fea29264](https://github.com/chen08209/Clash.Meta/tree/fea29264f541cba170bb8b7dda84697aa1dbcc3b) | [LICENSE](core/Clash.Meta/LICENSE) |
| [Prism UI](plugins/prism_ui/) | [chen08209/prism_ui @ cae9a435](https://github.com/chen08209/prism_ui/tree/cae9a43572bddb9b20b9350ef7fde3f434a758c7) | [LICENSE](plugins/prism_ui/LICENSE) · [NOTICE](plugins/prism_ui/NOTICE) |

When updating a snapshot, start with the new upstream commit in a separate checkout. Apply the following patches there in the indicated order, then import the resulting tracked files, including licenses and notices, without the upstream `.git` directory. Update the commit link above and any patches that needed rebasing.

- **mihomo:** [Usage quota](core/patches/usage-quota.patch), then [local destination blocking](core/patches/local-destinations.patch).
- **Prism UI:** [Sidebar badge](plugins/patches/sidebar-badge.patch).
