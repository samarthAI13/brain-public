#!/usr/bin/env bash
# Install brain commands into Claude Code as /brain:<name> via symlink.
# Safe to re-run; replaces any existing symlink.

set -euo pipefail

BRAIN_DIR="${BRAIN_DIR:-$HOME/brain}"
CLAUDE_CMDS="${HOME}/.claude/commands"

if [[ ! -d "${BRAIN_DIR}/commands" ]]; then
  echo "ERROR: ${BRAIN_DIR}/commands not found. Is BRAIN_DIR set correctly?" >&2
  exit 1
fi

mkdir -p "${CLAUDE_CMDS}"

# If a 'brain' entry exists and is not a symlink, refuse to clobber.
if [[ -e "${CLAUDE_CMDS}/brain" && ! -L "${CLAUDE_CMDS}/brain" ]]; then
  echo "ERROR: ${CLAUDE_CMDS}/brain exists and is not a symlink. Move it aside and re-run." >&2
  exit 1
fi

ln -sfn "${BRAIN_DIR}/commands" "${CLAUDE_CMDS}/brain"

echo "Installed: ${CLAUDE_CMDS}/brain -> ${BRAIN_DIR}/commands"
echo ""
echo "Commands now available as:"
ls -1 "${BRAIN_DIR}/commands" | sed 's/\.md$//' | sed 's/^/  \/brain:/'

# --- Install aic wrapper ---
LOCAL_BIN="${HOME}/.local/bin"
mkdir -p "${LOCAL_BIN}"

AIC_SRC="${BRAIN_DIR}/bin/aic"
AIC_DEST="${LOCAL_BIN}/aic"

if [[ ! -f "${AIC_SRC}" ]]; then
  echo ""
  echo "WARNING: ${AIC_SRC} not found — skipping aic install." >&2
else
  if [[ -e "${AIC_DEST}" && ! -L "${AIC_DEST}" ]]; then
    echo ""
    echo "WARNING: ${AIC_DEST} exists and is not a symlink — skipping aic install." >&2
  else
    ln -sfn "${AIC_SRC}" "${AIC_DEST}"
    echo ""
    echo "Installed: ${AIC_DEST} -> ${AIC_SRC}"
    echo "  Use 'aic' instead of 'claude' to get automatic task context injection."
    echo "  To bypass: aic --no-inject [args]"
  fi
fi

# --- Install brain-sessions utility ---
SESSIONS_SRC="${BRAIN_DIR}/bin/brain-sessions"
SESSIONS_DEST="${LOCAL_BIN}/brain-sessions"

if [[ ! -f "${SESSIONS_SRC}" ]]; then
  echo ""
  echo "WARNING: ${SESSIONS_SRC} not found — skipping brain-sessions install." >&2
else
  if [[ -e "${SESSIONS_DEST}" && ! -L "${SESSIONS_DEST}" ]]; then
    echo ""
    echo "WARNING: ${SESSIONS_DEST} exists and is not a symlink — skipping brain-sessions install." >&2
  else
    ln -sfn "${SESSIONS_SRC}" "${SESSIONS_DEST}"
    echo ""
    echo "Installed: ${SESSIONS_DEST} -> ${SESSIONS_SRC}"
    echo "  brain-sessions              — interactive session picker (fzf if available)"
    echo "  brain-sessions list         — list all sessions with name/age/size"
    echo "  brain-sessions delete <q>   — delete by name substring or index"
    echo "  brain-sessions delete --all — nuke all sessions"
  fi
fi

# PATH reminder (covers both aic and brain-sessions)
if ! echo "${PATH}" | grep -q "${LOCAL_BIN}"; then
  echo ""
  echo "NOTE: Add ${LOCAL_BIN} to your PATH:"
  echo "  echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.zshrc  # or ~/.bashrc"
fi
