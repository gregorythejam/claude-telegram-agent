#!/bin/bash
# Запуск Telegram-агента (служба tg-agent: systemctl --user status tg-agent).
# Продолжает прошлый разговор бота; после команды /new начинает новый.
#   TELEGRAM_AGENT_WORK — рабочая папка сессии: папка проектов человека (там же он работает
#                         в VS Code, поэтому CLAUDE.md, память и история у них общие);
#   TELEGRAM_AGENT_DIR  — папка бота: правила.md, дела/, архив-переписки/.
WORK="${TELEGRAM_AGENT_WORK:-$HOME/telegram-agent}"
BOT_DIR="${TELEGRAM_AGENT_DIR:-$WORK}"
export TELEGRAM_ARCHIVE_DIR="${TELEGRAM_ARCHIVE_DIR:-$BOT_DIR/архив-переписки}"
cd "$WORK" || exit 1
PROJ="$HOME/.claude/projects/$(printf '%s' "$WORK" | sed 's/[^A-Za-z0-9]/-/g')"
# Разговор бота — самый свежий журнал с сообщениями из Telegram. В той же папке могут быть
# и обычные сессии человека (VS Code, терминал): их бот подхватывать не должен.
RESUME=""
if [ ! -f "$TELEGRAM_STATE_DIR/new-session.flag" ]; then
  for f in $(ls -t "$PROJ"/*.jsonl 2>/dev/null); do
    if grep -qF '"content":"<channel source=\"plugin:telegram' "$f"; then
      RESUME="--resume $(basename "$f" .jsonl)"
      break
    fi
  done
fi
# Telegram-правила получает только эта сессия. Claude запоминает их в начале разговора,
# поэтому правка файла действует со следующего /new.
RULES=()
[ -f "$BOT_DIR/правила.md" ] && RULES=(--append-system-prompt-file "$BOT_DIR/правила.md")
exec "$HOME/.local/bin/claude" $RESUME "${RULES[@]}" --settings "$HOME/.claude/tg-agent.settings.json" \
  --channels plugin:telegram@claude-plugins-official --permission-mode "${TG_PERMISSION_MODE:-auto}"
