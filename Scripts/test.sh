#!/bin/sh
# Runs the tests. Extra arguments go to `swift test`.
set -e
cd "$(dirname "$0")/.."
frameworks="$(xcode-select -p)/Library/Developer/Frameworks"
if [ -d "$frameworks/Testing.framework" ]; then
    # Without Xcode, Swift has to be told where its test framework is. The command line tools also
    # ship its Foundation add-on (_Testing_Foundation) without a module, so that has to stay off.
    exec swift test \
        -Xswiftc -F -Xswiftc "$frameworks" \
        -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays \
        -Xlinker -F -Xlinker "$frameworks" -Xlinker -rpath -Xlinker "$frameworks" "$@"
fi
exec swift test "$@"
