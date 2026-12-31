# Kernel Agent polyglot sandbox runtime image (Node 24 + Python 3 + Go + Rust + Flutter Web)
# Build from repo root:
#   docker build -f docker/kernel-sandbox/Dockerfile -t ghcr.io/wakkannaiai/kernel:latest .
# Config: set sandbox.image = "ghcr.io/wakkannaiai/kernel:latest" in agent.config.json

FROM node:24-bookworm-slim

ARG GO_VERSION=1.24.0
ARG FLUTTER_VERSION=3.50.4

ENV DEBIAN_FRONTEND=noninteractive \
    CI=true \
    FLUTTER_SUPPRESS_ANALYTICS=true \
    GOPATH=/opt/go \
    RUSTUP_HOME=/opt/rustup \
    CARGO_HOME=/opt/cargo \
    FLUTTER_HOME=/opt/flutter \
    PUB_CACHE=/opt/pub-cache \
    KERNEL_KITS_DIR=/opt/kernel-kits \
    PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:/usr/local/go/bin:/opt/go/bin:/opt/cargo/bin:${PATH}"

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    build-essential \
    ca-certificates \
    clang \
    cmake \
    curl \
    git \
    gnupg \
    jq \
    libglu1-mesa \
    libssl-dev \
    pkg-config \
    python3 \
    python3-coverage \
    python3-pip \
    python3-venv \
    ripgrep \
    sqlite3 \
    unzip \
    xz-utils \
    zip \
    && rm -rf /var/lib/apt/lists/*

# Avoid "dubious ownership" errors on bind-mounted /workspace and /opt/flutter.
RUN git config --global --add safe.directory '*'

# Node 24 global tooling (installed directly for offline use without corepack shims) and Python tooling.
RUN npm install -g pnpm typescript \
    && npm cache clean --force \
    && pip3 install --no-cache-dir --break-system-packages uv pytest

# Go toolchain (architecture-aware for linux/arm64 and linux/amd64).
RUN ARCH="$(dpkg --print-architecture)" \
    && curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${ARCH}.tar.gz" -o /tmp/go.tar.gz \
    && rm -rf /usr/local/go \
    && tar -C /usr/local -xzf /tmp/go.tar.gz \
    && rm -f /tmp/go.tar.gz \
    && mkdir -p "${GOPATH}"

# Rust stable toolchain in shared /opt directories.
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
      | sh -s -- -y --no-modify-path --profile minimal --default-toolchain stable \
    && rustup component add rustfmt clippy

# Additional build args and native deps for Flutter Linux Desktop and .NET CLR.
ARG MAVEN_VERSION=3.9.16
ARG GRADLE_VERSION=8.12.1

ENV JAVA_HOME=/opt/java/openjdk \
    MAVEN_HOME=/opt/maven \
    GRADLE_HOME=/opt/gradle \
    DOTNET_ROOT=/opt/dotnet \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1 \
    DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1 \
    PATH="/opt/dotnet:/opt/dotnet/tools:/opt/java/openjdk/bin:/opt/maven/bin:/opt/gradle/bin:${PATH}"

RUN apt-get update && apt-get install -y --no-install-recommends \
    libgtk-3-dev \
    libicu72 \
    liblzma-dev \
    ninja-build \
    && rm -rf /var/lib/apt/lists/*

# JVM: Eclipse Temurin OpenJDK 21 LTS (arch-aware for linux/arm64 and linux/amd64).
RUN ARCH="$(dpkg --print-architecture)" \
    && case "$ARCH" in arm64) ADOPTIUM_ARCH=aarch64 ;; amd64) ADOPTIUM_ARCH=x64 ;; *) echo "Unsupported arch: $ARCH" >&2; exit 1 ;; esac \
    && mkdir -p "${JAVA_HOME}" \
    && curl -fsSL "https://api.adoptium.net/v3/binary/latest/21/ga/linux/${ADOPTIUM_ARCH}/jdk/hotspot/normal/eclipse" -o /tmp/jdk.tar.gz \
    && tar -C "${JAVA_HOME}" --strip-components=1 -xzf /tmp/jdk.tar.gz \
    && rm -f /tmp/jdk.tar.gz

# Apache Maven and Gradle build tools.
RUN mkdir -p "${MAVEN_HOME}" "${GRADLE_HOME}" \
    && (curl -fsSL "https://dlcdn.apache.org/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz" -o /tmp/maven.tar.gz \
        || curl -fsSL "https://archive.apache.org/dist/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz" -o /tmp/maven.tar.gz) \
    && tar -C "${MAVEN_HOME}" --strip-components=1 -xzf /tmp/maven.tar.gz \
    && rm -f /tmp/maven.tar.gz \
    && curl -fsSL "https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip" -o /tmp/gradle.zip \
    && unzip -q /tmp/gradle.zip -d /tmp/gradle-extract \
    && mv "/tmp/gradle-extract/gradle-${GRADLE_VERSION}"/* "${GRADLE_HOME}/" \
    && rm -rf /tmp/gradle.zip /tmp/gradle-extract

# CLR: .NET 10.0 LTS SDK + .NET 8.0 LTS dotnet & aspnetcore runtimes side-by-side.
RUN ARCH="$(dpkg --print-architecture)" \
    && case "$ARCH" in arm64) DOTNET_ARCH=arm64 ;; amd64) DOTNET_ARCH=x64 ;; *) echo "Unsupported arch: $ARCH" >&2; exit 1 ;; esac \
    && curl -fsSL "https://builds.dotnet.microsoft.com/dotnet/scripts/v1/dotnet-install.sh" -o /tmp/dotnet-install.sh \
    && chmod +x /tmp/dotnet-install.sh \
    && /tmp/dotnet-install.sh --channel 10.0 --architecture "${DOTNET_ARCH}" --install-dir "${DOTNET_ROOT}" \
    && /tmp/dotnet-install.sh --channel 8.0 --runtime dotnet --architecture "${DOTNET_ARCH}" --install-dir "${DOTNET_ROOT}" \
    && /tmp/dotnet-install.sh --channel 8.0 --runtime aspnetcore --architecture "${DOTNET_ARCH}" --install-dir "${DOTNET_ROOT}" \
    && rm -f /tmp/dotnet-install.sh \
    && dotnet --info >/dev/null

# Flutter SDK via shallow clone so native linux-arm64/linux-amd64 Dart SDK artifacts are fetched.
# Force HTTP/1.1 + curl retries so large Google Storage downloads avoid HTTP/2 stream resets (curl exit 18).
RUN printf '%s\n' 'http1.1' 'retry = 5' 'retry-delay = 3' 'retry-all-errors' > /root/.curlrc \
    && git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git "${FLUTTER_HOME}" \
    && for attempt in 1 2 3; do \
         flutter --suppress-analytics config \
           --no-analytics \
           --enable-web \
           --enable-linux-desktop \
           --no-enable-android \
           --no-enable-ios \
           --no-enable-macos-desktop \
           --no-enable-windows-desktop \
           && break \
           || { echo "Retrying flutter bootstrap ($attempt/3)..."; sleep 5; [ "$attempt" -lt 3 ]; }; \
       done

RUN for attempt in 1 2 3; do \
      flutter --suppress-analytics precache --web --linux \
        && break \
        || { echo "Retrying flutter precache ($attempt/3)..."; sleep 5; [ "$attempt" -lt 3 ]; }; \
    done

# Pre-bake the 7 Kernel UI kits and warm pub cache, flutter_tester, shader compiler, Web, and Linux desktop caches.
COPY kits /opt/kernel-kits

RUN flutter --suppress-analytics create --platforms=web,linux /tmp/flutter_warmup \
    && rm -f /tmp/flutter_warmup/test/widget_test.dart \
    && printf '%s\n' \
      'name: flutter_warmup' \
      'description: "Pre-warm offline pub cache, shader compiler, Flutter Web, and Linux desktop artifacts."' \
      'version: 0.1.0' \
      "publish_to: 'none'" \
      '' \
      'environment:' \
      '  sdk: ^3.10.0' \
      '' \
      'dependencies:' \
      '  flutter:' \
      '    sdk: flutter' \
      '  fluent_ui: ^4.18.2' \
      '  lucide_icons_flutter: ^4.0.5' \
      '  flutter_svg: ^2.6.0' \
      '  fl_chart: ^1.3.2' \
      '  http: ^1.6.0' \
      '  web: ^1.1.0' \
      '  flutter_shaders: ^0.1.5' \
      '  flutter_shader_kit:' \
      '    path: /opt/kernel-kits/flutter-shader-kit' \
      '  flutter_svg_kit:' \
      '    path: /opt/kernel-kits/flutter-svg-kit' \
      '  flutter_texture_kit:' \
      '    path: /opt/kernel-kits/flutter-texture-kit' \
      '  flutter_fluent_studio_kit:' \
      '    path: /opt/kernel-kits/flutter-fluent-studio-kit' \
      '  flutter_studio_shader_skin:' \
      '    path: /opt/kernel-kits/flutter-studio-shader-skin' \
      '  flutter_game_ui_kit:' \
      '    path: /opt/kernel-kits/flutter-game-ui-kit' \
      '  flutter_galgame_kit:' \
      '    path: /opt/kernel-kits/flutter-galgame-kit' \
      '' \
      'dev_dependencies:' \
      '  flutter_test:' \
      '    sdk: flutter' \
      '  flutter_lints: ^6.0.0' \
      '' \
      'flutter:' \
      '  uses-material-design: false' \
      > /tmp/flutter_warmup/pubspec.yaml \
    && printf "import 'package:fluent_ui/fluent_ui.dart';\nvoid main() => runApp(const FluentApp(home: Center(child: Text('ok'))));\n" > /tmp/flutter_warmup/lib/main.dart \
    && printf "import 'package:fluent_ui/fluent_ui.dart';\nimport 'package:flutter_test/flutter_test.dart';\nvoid main() { testWidgets('warmup', (tester) async { await tester.pumpWidget(const FluentApp(home: Center(child: Text('ok')))); expect(find.text('ok'), findsOneWidget); }); }\n" > /tmp/flutter_warmup/test/smoke_test.dart \
    && cd /tmp/flutter_warmup \
    && flutter --suppress-analytics pub get \
    && flutter --suppress-analytics test \
    && flutter --suppress-analytics build web --release \
    && flutter --suppress-analytics build linux --release \
    && rm -rf /tmp/flutter_warmup

# Preserve toolchain env and PATH in login shells (`bash -lc`) where Debian /etc/profile resets PATH.
RUN printf '%s\n' \
    'export GOPATH=/opt/go' \
    'export RUSTUP_HOME=/opt/rustup' \
    'export CARGO_HOME=/opt/cargo' \
    'export JAVA_HOME=/opt/java/openjdk' \
    'export MAVEN_HOME=/opt/maven' \
    'export GRADLE_HOME=/opt/gradle' \
    'export DOTNET_ROOT=/opt/dotnet' \
    'export DOTNET_CLI_TELEMETRY_OPTOUT=1' \
    'export DOTNET_NOLOGO=1' \
    'export DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1' \
    'export FLUTTER_HOME=/opt/flutter' \
    'export PUB_CACHE=/opt/pub-cache' \
    'export KERNEL_KITS_DIR=/opt/kernel-kits' \
    'export FLUTTER_SUPPRESS_ANALYTICS=true' \
    'export PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:/opt/dotnet:/opt/dotnet/tools:/opt/java/openjdk/bin:/opt/maven/bin:/opt/gradle/bin:/usr/local/go/bin:/opt/go/bin:/opt/cargo/bin:${PATH}"' \
    > /etc/profile.d/kernel-sandbox.sh \
    && chmod 0644 /etc/profile.d/kernel-sandbox.sh

# Global-standard permissive-license Office/PDF/OCR stack (MIT / Apache-2.0 / BSD / SIL OFL; zero GPL/LGPL/AGPL/MPL).
RUN apt-get update && apt-get install -y --no-install-recommends \
    fonts-dejavu-core \
    fonts-liberation \
    tesseract-ocr \
    tesseract-ocr-eng \
    tesseract-ocr-osd \
    && rm -rf /var/lib/apt/lists/*

RUN pip3 install --no-cache-dir --break-system-packages \
    ironcalc \
    openpyxl \
    python-calamine \
    xlrd \
    duckdb \
    pandas \
    numpy \
    python-docx \
    python-pptx \
    pdfplumber \
    pypdf \
    pypdfium2 \
    reportlab \
    pytesseract \
    pillow \
    lxml

# Verify toolchains upfront so offline containers (networkMode="none") start ready.
RUN node -v && npm -v && pnpm -v && tsc -v \
    && python3 --version && uv --version && pytest --version \
    && go version \
    && rustc --version && cargo --version \
    && java -version && mvn -v && gradle -v \
    && dotnet --list-sdks && dotnet --list-runtimes \
    && flutter --suppress-analytics --version \
    && tesseract --version \
    && python3 -c "import ironcalc, openpyxl, python_calamine, xlrd, duckdb, pandas, numpy, docx, pptx, pdfplumber, pypdf, pypdfium2, reportlab, pytesseract, PIL, lxml; print('office-stack-ok')"

WORKDIR /workspace
CMD ["sleep", "infinity"]
