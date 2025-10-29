FROM cirrusci/flutter:stable

# Install Chrome for Flutter Web
RUN apt-get update && \
    apt-get install -y curl unzip xz-utils zip libglu1-mesa default-jdk chromium-browser && \
    rm -rf /var/lib/apt/lists/*

ENV CHROME_EXECUTABLE=/usr/bin/chromium-browser
