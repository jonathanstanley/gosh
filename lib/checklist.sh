# Pure-shell scrollable checklist UI (auto 2-column on wide terminals)
# Expects parallel arrays: ITEM_IDS, ITEM_LABELS, ITEM_CHECKED (-1 = section header, 0/1 = item)

is_selected() {
	local target="$1"
	local i
	for ((i = 0; i < ${#ITEM_IDS[@]}; i++)); do
		if [ "${ITEM_IDS[$i]}" = "$target" ]; then
			[ "${ITEM_CHECKED[$i]}" -eq 1 ]
			return $?
		fi
	done
	return 1
}

format_cell() {
	local idx="$1"
	local max_w="$2"
	local pad_right="$3"
	local cursor_idx="$4"
	local plain=""
	local styled=""

	if [ "${ITEM_CHECKED[$idx]}" -eq -1 ]; then
		plain="  ── ${ITEM_LABELS[$idx]} ──"
		if [ $max_w -gt 0 ] && [ ${#plain} -gt $max_w ]; then
			plain="${plain:0:$((max_w - 1))}…"
		fi
		styled="\033[1;36m${plain}\033[0m"
	else
		local label="${ITEM_LABELS[$idx]}"
		local prefix_len=7
		if [ $max_w -gt 0 ] && [ $((prefix_len + ${#label})) -gt $max_w ]; then
			label="${label:0:$((max_w - prefix_len - 1))}…"
		fi
		plain="   [ ] ${label}"
		local box="[ ]"
		if [ "${ITEM_CHECKED[$idx]}" -eq 1 ]; then
			box="\033[32m[x]\033[0m"
		fi
		if [ "$idx" -eq "$cursor_idx" ]; then
			styled=" \033[1;33m>\033[0m ${box} \033[1m${label}\033[0m"
		else
			styled="   ${box} ${label}"
		fi
	fi

	printf '%b' "$styled"
	if [ "$pad_right" -eq 1 ] && [ $max_w -gt ${#plain} ]; then
		printf '%*s' $((max_w - ${#plain})) ""
	fi
}

run_checklist() {
	local total=${#ITEM_LABELS[@]}
	local cursor=0
	local scroll_top=0
	local i

	# Start cursor on first selectable item
	while [ $cursor -lt $total ] && [ "${ITEM_CHECKED[$cursor]}" -eq -1 ]; do
		cursor=$((cursor + 1))
	done

	cleanup_tui() {
		printf '\033[?25h\033[?1049l' >/dev/tty
	}
	trap 'cleanup_tui; exit 130' INT TERM

	# Enter alternate screen buffer and hide cursor
	printf '\033[?1049h\033[?25l' >/dev/tty

	while true; do
		local term_lines=24
		local term_cols=80
		local dims
		dims=$(stty size </dev/tty 2>/dev/null)
		if [ -n "$dims" ]; then
			term_lines=${dims%% *}
			term_cols=${dims##* }
		fi

		local two_col=0
		local half=$total
		local num_rows=$total
		local col_width=0
		if [ "$term_cols" -ge 112 ]; then
			two_col=1
			col_width=$((term_cols / 2))
			# Split at the section header closest to the midpoint so no section is cut in half
			local mid=$((total / 2))
			local best_split=$(((total + 1) / 2))
			local best_dist=$total
			for ((i = 1; i < total; i++)); do
				if [ "${ITEM_CHECKED[$i]}" -eq -1 ]; then
					local dist=$((i - mid))
					if [ $dist -lt 0 ]; then
						dist=$((-dist))
					fi
					if [ $dist -lt $best_dist ]; then
						best_dist=$dist
						best_split=$i
					fi
				fi
			done
			half=$best_split
			num_rows=$half
			if [ $((total - half)) -gt $num_rows ]; then
				num_rows=$((total - half))
			fi
		fi

		local view_height=$((term_lines - 4))
		if [ $view_height -lt 5 ]; then
			view_height=5
		fi

		# Determine cursor's visual row
		local cursor_row=$cursor
		if [ $two_col -eq 1 ] && [ $cursor -ge $half ]; then
			cursor_row=$((cursor - half))
		fi

		# Keep cursor's visual row in view
		if [ $cursor_row -lt $scroll_top ]; then
			scroll_top=$cursor_row
			if [ $two_col -eq 0 ] && [ $scroll_top -gt 0 ] && [ "${ITEM_CHECKED[$((scroll_top - 1))]}" -eq -1 ]; then
				scroll_top=$((scroll_top - 1))
			fi
		elif [ $cursor_row -ge $((scroll_top + view_height)) ]; then
			scroll_top=$((cursor_row - view_height + 1))
		fi
		if [ $num_rows -le $view_height ]; then
			scroll_top=0
		fi

		# Count selected items
		local checked_count=0
		local selectable_count=0
		for ((i = 0; i < total; i++)); do
			if [ "${ITEM_CHECKED[$i]}" -ne -1 ]; then
				selectable_count=$((selectable_count + 1))
				if [ "${ITEM_CHECKED[$i]}" -eq 1 ]; then
					checked_count=$((checked_count + 1))
				fi
			fi
		done

		# Render screen
		{
			printf '\033[H\033[2J'
			local nav_hint="↑/↓: move"
			if [ $two_col -eq 1 ]; then
				nav_hint="↑/↓/←/→: move"
			fi
			printf '\033[1mGosh — macOS Setup\033[0m  (%d/%d selected)   \033[2m%s   Space: toggle   a: all   Enter: run   q: quit\033[0m\n' \
				"$checked_count" "$selectable_count" "$nav_hint"
			printf '\033[2m────────────────────────────────────────────────────────────────────────────────\033[0m\n'

			local end=$((scroll_top + view_height))
			if [ $end -gt $num_rows ]; then
				end=$num_rows
			fi

			local r
			for ((r = scroll_top; r < end; r++)); do
				if [ $two_col -eq 1 ]; then
					if [ $r -lt $half ]; then
						format_cell "$r" "$((col_width - 1))" 1 "$cursor"
						printf ' '
					else
						printf '%*s' "$col_width" ""
					fi
					local right_idx=$((r + half))
					if [ $right_idx -lt $total ]; then
						format_cell "$right_idx" "$((term_cols - col_width))" 0 "$cursor"
					fi
					printf '\n'
				else
					format_cell "$r" "$term_cols" 0 "$cursor"
					printf '\n'
				fi
			done

			local scroll_info=""
			if [ $scroll_top -gt 0 ] && [ $end -lt $num_rows ]; then
				scroll_info="↑ more above  ↓ more below"
			elif [ $scroll_top -gt 0 ]; then
				scroll_info="↑ more above"
			elif [ $end -lt $num_rows ]; then
				scroll_info="↓ more below"
			fi
			printf '\033[2m%s\033[0m' "$scroll_info"
		} >/dev/tty

		# Read single keypress
		local key=""
		IFS= read -rsn1 key </dev/tty

		if [ "$key" = $'\x1b' ]; then
			local seq=""
			IFS= read -rsn2 -t 1 seq </dev/tty
			case "$seq" in
				"[A") key="UP" ;;
				"[B") key="DOWN" ;;
				"[C") key="RIGHT" ;;
				"[D") key="LEFT" ;;
			esac
		fi

		case "$key" in
			"UP")
				local prev=$((cursor - 1))
				while [ $prev -ge 0 ] && [ "${ITEM_CHECKED[$prev]}" -eq -1 ]; do
					prev=$((prev - 1))
				done
				if [ $prev -ge 0 ]; then
					cursor=$prev
				fi
				;;
			"DOWN")
				local next=$((cursor + 1))
				while [ $next -lt $total ] && [ "${ITEM_CHECKED[$next]}" -eq -1 ]; do
					next=$((next + 1))
				done
				if [ $next -lt $total ]; then
					cursor=$next
				fi
				;;
			"RIGHT")
				if [ $two_col -eq 1 ] && [ $cursor -lt $half ]; then
					local target=$((cursor + half))
					if [ $target -ge $total ]; then
						target=$((total - 1))
					fi
					while [ $target -lt $total ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
						target=$((target + 1))
					done
					if [ $target -ge $total ]; then
						target=$((cursor + half - 1))
						while [ $target -ge $half ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
							target=$((target - 1))
						done
					fi
					if [ $target -ge $half ] && [ $target -lt $total ]; then
						cursor=$target
					fi
				fi
				;;
			"LEFT")
				if [ $two_col -eq 1 ] && [ $cursor -ge $half ]; then
					local target=$((cursor - half))
					if [ $target -ge $half ]; then
						target=$((half - 1))
					fi
					while [ $target -lt $half ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
						target=$((target + 1))
					done
					if [ $target -ge $half ]; then
						target=$((cursor - half - 1))
						while [ $target -ge 0 ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
							target=$((target - 1))
						done
					fi
					if [ $target -ge 0 ] && [ $target -lt $half ]; then
						cursor=$target
					fi
				fi
				;;
			" ")
				if [ "${ITEM_CHECKED[$cursor]}" -eq 1 ]; then
					ITEM_CHECKED[$cursor]=0
				else
					ITEM_CHECKED[$cursor]=1
				fi
				;;
			"a"|"A")
				local new_val=1
				if [ $checked_count -eq $selectable_count ]; then
					new_val=0
				fi
				for ((i = 0; i < total; i++)); do
					if [ "${ITEM_CHECKED[$i]}" -ne -1 ]; then
						ITEM_CHECKED[$i]=$new_val
					fi
				done
				;;
			"")
				break
				;;
			"q"|"Q")
				cleanup_tui
				trap - INT TERM
				echo "Aborted."
				exit 0
				;;
		esac
	done

	cleanup_tui
	trap - INT TERM
}
