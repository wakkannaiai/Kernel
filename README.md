# Kernel Sandbox Runtime

Public multi-architecture (`linux/amd64` + `linux/arm64`) OCI sandbox image definitions and offline UI kits for Kernel.

## Image

```bash
docker pull ghcr.io/wakkannaiai/kernel:latest
```

## Included Toolchains

- Node.js 24 (`pnpm`, `typescript`)
- Python 3 (`uv`, `pytest`) + permissive-license Office/PDF/OCR stack (`ironcalc`, `openpyxl`, `python-calamine`, `xlrd`, `duckdb`, `pandas`, `numpy`, `python-docx`, `python-pptx`, `pdfplumber`, `pypdf`, `pypdfium2`, `reportlab`, `pytesseract`, `pillow`, `lxml`, `tesseract-ocr`)
- Go 1.24, Rust (stable, `rustfmt`, `clippy`)
- OpenJDK 21 (Temurin), Maven, Gradle
- .NET 10.0 SDK + .NET 8.0 / ASP.NET Core runtimes
- Flutter 3.50.4 (Web + Linux Desktop) with the 7 local Kernel UI kits pre-baked under `/opt/kernel-kits`

## Local Build

```bash
docker build -f docker/kernel-sandbox/Dockerfile -t ghcr.io/wakkannaiai/kernel:latest .
```

## License

MIT — see [LICENSE](LICENSE).
