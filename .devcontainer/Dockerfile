FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV FLUTTER_HOME=/opt/flutter
ENV GRADLE_HOME=/opt/gradle
ENV KOTLIN_HOME=/opt/kotlin
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64

RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-17-jdk-headless openjdk-21-jdk-headless \
    openssh-server sqlite3 libsqlite3-dev postgresql-client \
    curl wget git unzip zip xz-utils ca-certificates gnupg \
    libglu1-mesa libstdc++6 lib32z1 libncurses6 libbz2-1.0 \
    python3-pip python3-venv jq ripgrep tree tmux make cmake \
    ninja-build pkg-config clang lld gh rsync avahi-daemon \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/run/sshd

RUN mkdir -p /opt/android-sdk /opt/flutter /opt/gradle /opt/kotlin /opt/workstation-venv \
    && chown -R vscode:vscode /opt/android-sdk /opt/flutter /opt/gradle /opt/kotlin /opt/workstation-venv
