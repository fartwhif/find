# Find

Private metasearch instance (SearXNG) with a JSON API and an MCP bridge for AI assistants.

Same deployment pattern as the other projects: single service container with a WireGuard tunnel to the VPS, nginx reverse proxy, Let's Encrypt. See [PLAN.md](PLAN.md) for the full layout and network details.

## Layout

| Path | Purpose |
|------|---------|
| `Dockerfile` | `searxng/searxng:latest` + wireguard-tools/iproute2/bash |
| `entrypoint.sh` | `wg-quick up wg0`, then exec the official SearXNG entrypoint |
| `wireguard/wg0.conf.template` | WG config; explicit routing table 51820 |
| `searxng/config/` | settings.yml, merged over built-in defaults |
| `searxng/data/` | Favicon cache etc. (gitignored) |

## License

MIT — see [LICENSE](LICENSE).