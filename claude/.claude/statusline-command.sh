#!/usr/bin/env bash
# Claude Code statusLine command - based on robbyrussell oh-my-zsh theme

input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
model=$(echo "$input" | jq -r '.model.display_name // empty')
model_id=$(echo "$input" | jq -r '.model.id // empty')
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
ctx_tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
ctx_size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')
compact_at=$(jq -r --arg m "$model_id" '.modelSettings[$m].autoCompactWindow // empty' ~/.claude/settings.json 2>/dev/null)

human_tokens() {
  if [ "$1" -ge 1000000 ]; then echo "$(( $1 / 1000000 ))M"; else echo "$(( $1 / 1000 ))k"; fi
}

color_by() { # value, yellow threshold, red threshold (higher is worse)
  if [ "$1" -ge "$3" ]; then printf '\033[31m'; elif [ "$1" -ge "$2" ]; then printf '\033[33m'; else printf '\033[32m'; fi
}

# Current directory basename (like %c in robbyrussell)
dir_name=$(basename "$cwd")

# Git branch info (skip optional locks)
git_branch=""
if git -C "$cwd" rev-parse --is-inside-work-tree --no-optional-locks > /dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    # Check dirty state
    if ! git -C "$cwd" --no-optional-locks diff --quiet 2>/dev/null || ! git -C "$cwd" --no-optional-locks diff --cached --quiet 2>/dev/null; then
      git_branch=" \033[34mgit:(\033[31m${branch}\033[34m) \033[33m✗\033[0m"
    else
      git_branch=" \033[34mgit:(\033[31m${branch}\033[34m)\033[0m"
    fi
  fi
fi

# Context tokens against the autocompact limit (falls back to the model window)
ctx_info=""
limit=${compact_at:-$ctx_size}
if [ -n "$ctx_tokens" ] && [ -n "$limit" ] && [ "$limit" -gt 0 ]; then
  cpct=$(( ctx_tokens * 100 / limit ))
  ctx_info=" \033[90m[ctx: $(color_by "$cpct" 60 85)$(human_tokens "$ctx_tokens")/$(human_tokens "$limit") ${cpct}%\033[90m]\033[0m"
fi

# Model info
model_info=""
if [ -n "$model" ]; then
  model_info=" \033[90m${model}\033[0m"
fi

# Prompt cache: TTL from the latest cache write, warm/cold from last API call age, hit rate over the session
cache_info=""
if [ -n "$transcript" ] && [ -f "$transcript" ]; then
  read -r last_ts ttl_s hit_pct < <(jq -rs '
    [ .[] | select(.type == "assistant" and (.isSidechain | not) and .message.usage != null) ]
    | unique_by(.message.id) | sort_by(.timestamp) as $msgs
    | if ($msgs | length) == 0 then empty else
      ([ $msgs[] | select((.message.usage.cache_creation_input_tokens // 0) > 0) ] | last) as $w
      | (if (($w.message.usage.cache_creation.ephemeral_1h_input_tokens // 0) > 0) then 3600 else 300 end) as $ttl
      | ([ $msgs[].message.usage | (.cache_read_input_tokens // 0) ] | add) as $read
      | ([ $msgs[].message.usage | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0) ] | add) as $total
      | "\($msgs[-1].timestamp | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601) \($ttl) \(if $total > 0 then ($read * 100 / $total | floor) else 0 end)"
      end' "$transcript" 2>/dev/null)
  if [ -n "$last_ts" ]; then
    now=$(date +%s)
    left=$(( ttl_s - (now - last_ts) ))
    ttl_label=$([ "$ttl_s" -eq 3600 ] && echo 1h || echo 5m)
    if [ "$left" -gt 0 ]; then
      state="\033[32mwarm $(( (left + 59) / 60 ))m left\033[90m"
    else
      state="\033[34mcold\033[90m"
    fi
    cache_info=" \033[90m[cache ${ttl_label}: ${state} | hit $(color_by $(( 100 - hit_pct )) 11 31)${hit_pct}%\033[90m]\033[0m"
  fi
fi

printf "\033[1;32m➜\033[0m  \033[36m%s\033[0m%b%b%b%b\n" "$dir_name" "$git_branch" "$ctx_info" "$cache_info" "$model_info"
