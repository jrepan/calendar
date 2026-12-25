# Use the tools installed inside this folder. Load with:  source env.sh  (bash or zsh)
APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
export PUB_CACHE="$APP_DIR/pub-cache"
export ANDROID_HOME="$APP_DIR/android-sdk"
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk
export PATH="$APP_DIR/flutter/bin:$PATH"
