FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64

RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-17-jdk-headless curl wget git unzip zip xz-utils ca-certificates \
    libglu1-mesa libstdc++6 lib32z1 libncurses6 libbz2-1.0 python3-pip \
    python3-venv jq ripgrep tree make cmake ninja-build pkg-config clang lld gh \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/android-sdk /opt/flutter \
    && chown -R vscode:vscode /opt/android-sdk /opt/flutter
