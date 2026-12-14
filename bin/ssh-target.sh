#!/bin/bash

# This script is a part of the ideasonpurpose/docker-wordpress-dev project
# https://github.com/ideasonpurpose/docker-wordpress-dev
#
# Version: 2.0.5

#
# Sourced by pull.sh and stage.sh. Sets _USER, _HOST, _PORT and _WP_CONTENT from
# ${1}SSH_LOGIN, then applies ${1}SSH_USER, ${1}SSH_HOST, ${1}SSH_PORT and
# ${1}SSH_WP_CONTENT_DIR overrides. $1 is a variable prefix, eg. "" or "STAGE_1_".
# Returns 1 if ${1}SSH_LOGIN could not be parsed.
#
iop_ssh_target() {
  local login="${1}SSH_LOGIN" user="${1}SSH_USER" host="${1}SSH_HOST"
  local port="${1}SSH_PORT" content="${1}SSH_WP_CONTENT_DIR"
  local parsed=0

  _USER="" _HOST="" _PORT=""
  if [[ ${!login} =~ ([^ @]+)@([^ ]+)( +-p +([0-9]+))?$ ]]; then
    _USER=${BASH_REMATCH[1]}
    _HOST=${BASH_REMATCH[2]}
    _PORT=${BASH_REMATCH[4]:-22}
  else
    parsed=1
  fi

  _USER=${!user:-$_USER}
  _HOST=${!host:-$_HOST}
  _PORT=${!port:-$_PORT}
  _WP_CONTENT=${!content:-sites/${_USER}/wp-content}

  return $parsed
}
