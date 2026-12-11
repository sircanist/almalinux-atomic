#!/usr/bin/env bash

set -xeuo pipefail

# Enable polkit rules for fingerprint sensors via fprintd
# (cosmic-greeter in the base image already pulls in fprintd-pam)
authselect enable-feature with-fingerprint
