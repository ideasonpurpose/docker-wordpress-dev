#!/bin/bash

# This script is a part of the ideasonpurpose/docker-wordpress-dev project
# https://github.com/ideasonpurpose/docker-wordpress-dev
#
# Version: 2.1.0

#
# Sync the built theme to each STAGE_n_* staging target and activate it.
# Staging only. Target settings work like pull.sh's SSH_* variables.
#

RESET="\033[0m"
RED="\033[31m"
GREEN="\033[32m"
FAIL="${RED}×${RESET} "
DONE="${GREEN}√${RESET} "

# shellcheck source=bin/ssh-target.sh
source /usr/local/bin/ssh-target.sh

THEME_DIR="/usr/src/site/wp-content/themes/${THEME}"

# rsync --delete runs against themes/$THEME, so it must be a real theme folder name
if [[ -z $THEME || $THEME == */* || $THEME == .* || ! -d $THEME_DIR ]]; then
  echo -e "${FAIL}THEME is not set or ${THEME_DIR} is not a directory"
  exit 1
fi

# Single-quote a value for the remote shell
sq() {
  local q="'\\''"
  printf "'%s'" "${1//\'/$q}"
}

STATUS=0
TARGETS=0
for n in $(compgen -v | sed -nE 's/^STAGE_([0-9]+)_.*/\1/p' | sort -nu); do
  login="STAGE_${n}_SSH_LOGIN"
  host="STAGE_${n}_SSH_HOST"
  [[ -z ${!login} && -z ${!host} ]] && continue
  TARGETS=$((TARGETS + 1))

  iop_ssh_target "STAGE_${n}_"
  if [[ -z $_USER || -z $_HOST ]]; then
    echo -e "${FAIL}STAGE_${n}: unable to set user and host"
    STATUS=1
    continue
  fi

  SSH=(ssh -p "${_PORT:-22}")
  KEY="/ssh_keys/stage_${n}"
  if [[ -f /run/secrets/STAGE_${n}_SSH_KEY && -s /run/secrets/STAGE_${n}_SSH_KEY ]]; then
    cp "/run/secrets/STAGE_${n}_SSH_KEY" "$KEY"
    chmod 0600 "$KEY"
    if ! ssh-keygen -lf "$KEY" >/dev/null; then
      echo -e "${FAIL}STAGE_${n}: invalid key"
      STATUS=1
      continue
    fi
    SSH+=(-i "$KEY" -o IdentitiesOnly=yes)
  fi

  # Excludes mirror the theme zip (iop-build-zip-archive in build-tools-wordpress)
  if rsync -azh --delete -e "${SSH[*]}" \
    --exclude=/src --exclude=/test --exclude=/tests --exclude=/CHANGELOG.md \
    --exclude=/composer.lock --exclude=/docker-compose.yml --exclude=/package-lock.json \
    --exclude=/phpunit.xml --exclude='/coverage*' --exclude=node_modules --exclude=.git --exclude='*.sql' \
    "${THEME_DIR}/" "${_USER}@${_HOST}:${_WP_CONTENT}/themes/${THEME}/" &&
    "${SSH[@]}" "${_USER}@${_HOST}" "cd $(sq "$(dirname "${_WP_CONTENT%/}")") && wp theme activate $(sq "$THEME")" >/dev/null; then
    echo -e "${DONE}${_USER}@${_HOST}: ${THEME} synced and activated"
  else
    echo -e "${FAIL}${_USER}@${_HOST}: failed"
    STATUS=1
  fi
done

if ((TARGETS == 0)); then
  echo -e "${FAIL}No STAGE_n_SSH_LOGIN configured in .env"
  exit 1
fi

exit $STATUS
