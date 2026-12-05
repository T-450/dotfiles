#!/usr/bin/env bash
# greeter/setup.sh: start greetd at boot. Its config comes from greeter/root/ via
# install.sh --system. A second run changes nothing.
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"
enable_system --boot greetd.service
