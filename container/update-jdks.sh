#!/usr/bin/env bash
# Installs the latest Temurin build of each Java major, points java/<major> at it and removes
# older builds of that major.
#
# Usage: update-jdks.sh [major ...]    # no arguments: 8 11 17 21 25
DEFAULT_MAJORS=(8 11 17 21 25)
MAJORS=("${@:-${DEFAULT_MAJORS[@]}}")
JAVA_DIR="$HOME/.sdkman/candidates/java"

source "$HOME/.sdkman/bin/sdkman-init.sh"

available=$(curl -fsS "${SDKMAN_CANDIDATES_API}/candidates/java/${SDKMAN_PLATFORM}/versions/all" | tr ',' '\n')
failed=0

for major in "${MAJORS[@]}"; do
    latest=$(grep -E "^${major}\.[0-9.+]+-tem$" <<< "$available" | sort -V | tail -n 1)
    if [[ -z "$latest" ]]; then
        echo "No Temurin $major in the sdkman list, skipping" >&2
        failed=1
        continue
    fi

    # answering n keeps sdkman from moving `current` to every major in turn
    [[ -x "$JAVA_DIR/$latest/bin/java" ]] || sdk install java "$latest" <<< n
    if [[ ! -x "$JAVA_DIR/$latest/bin/java" ]]; then
        echo "Install of $latest failed, keeping the existing $major" >&2
        failed=1
        continue
    fi

    ln -sfn "$latest" "$JAVA_DIR/$major"

    for old in "$JAVA_DIR/$major".*-tem; do
        name=$(basename "$old")
        [[ -d "$old" && "$name" != "$latest" ]] || continue
        if [[ "$(basename "$(readlink "$JAVA_DIR/current")")" == "$name" ]]; then
            sdk default java "$latest"
        fi
        sdk uninstall java "$name"
    done
done

exit "$failed"
