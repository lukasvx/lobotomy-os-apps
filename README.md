# lobotomy-os-apps

Package catalog and static-pie `x86_64-unknown-linux-musl` app binaries for `lobotomy-os`.

- **Catalog URL:** `https://lukasvx.github.io/lobotomy-os-apps/index.tsv`
- **Format:** Tab-separated columns `identifier`, `name`, `developer`, `version`, `kind` (`gui` | `cli`), `sha256`, `url`.

## Publishing an App

```bash
./publish.sh <developer> <name> <version> <kind> <binary_path>
```
