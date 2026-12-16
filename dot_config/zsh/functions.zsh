#!/usr/bin/env zsh
# -----------------------------------------
# yazi
# -----------------------------------------
if command -v yazi >/dev/null 2>&1; then
	function y() {
		local tmp cwd
		tmp="$(mktemp -t "yazi-cwd.XXXXXX")" || return 1

		# Ensure cleanup even if yazi errors or the shell is interrupted
		trap 'rm -f -- "$tmp"' EXIT INT TERM

		yazi "$@" --cwd-file="$tmp"

		if cwd="$(command cat -- "$tmp")" && [[ -n "$cwd" ]] && [[ "$cwd" != "$PWD" ]]; then
			builtin cd -- "$cwd"
		fi

		rm -f -- "$tmp"
		trap - EXIT INT TERM
	}
fi

# -----------------------------------------
# ghq + fzf
# -----------------------------------------
if command -v ghq >/dev/null 2>&1 && command -v fzf >/dev/null 2>&1; then
	function g() {
		local root preview_cmd src
		root="$(ghq root)" || return 1
		if command -v bat >/dev/null 2>&1; then
			preview_cmd="bat --color=always --style=header,grid --line-range :80 ${root}/{}/README.*"
		else
			preview_cmd="command ls -la ${root}/{}"
		fi

		src="$(ghq list | fzf --preview "${preview_cmd}")"
		if [[ -n "${src}" ]]; then
			builtin cd -- "${root}/${src}"
		fi
	}
fi

# -----------------------------------------
# Project template
# -----------------------------------------
function mkproj() {
	emulate -L zsh

	if [[ $# -eq 1 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
		print "Usage: mkproj <name|path>"
		return 0
	fi

	if [[ $# -ne 1 || -z "$1" ]]; then
		print -u2 "Usage: mkproj <name|path>"
		return 1
	fi

	local raw="$1"
	while [[ "$raw" == */ && "$raw" != "/" ]]; do
		raw="${raw%/}"
	done

	if [[ -z "$raw" || "$raw" == "/" || "$raw" == "." || "$raw" == ".." || "$raw" == "~" ]]; then
		print -u2 "mkproj: invalid target: $1"
		return 1
	fi

	local dest
	if [[ "$raw" == "~/"* ]]; then
		dest="${HOME}/${raw#\~/}"
	elif [[ "$raw" == */* ]]; then
		dest="$raw"
	else
		if [[ "$raw" == -* ]]; then
			print -u2 "mkproj: target name cannot start with '-' (use ./$raw for explicit path)"
			return 1
		fi
		dest="${HOME}/projects/${raw}"
	fi

	local raw_leaf="${raw:t}"
	if [[ -z "$raw_leaf" || "$raw_leaf" == "." || "$raw_leaf" == ".." ]]; then
		print -u2 "mkproj: invalid project name in target: $1"
		return 1
	fi

	dest="${dest:a}"
	local project_name="${dest:t}"
	if [[ "$dest" == "/" || -z "$project_name" || "$project_name" == "." || "$project_name" == ".." ]]; then
		print -u2 "mkproj: invalid project name in target: $1"
		return 1
	fi

	local template_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/project-templates/base"
	if [[ ! -d "$template_dir" ]]; then
		print -u2 "mkproj: template directory not found: $template_dir"
		return 1
	fi

	if [[ -e "$dest" || -L "$dest" ]]; then
		print -u2 "mkproj: destination already exists: $dest"
		return 1
	fi

	if ! command mkdir -p -- "${dest:h}" || ! command mkdir -- "$dest"; then
		return 1
	fi

	local file content
	if ! command cp -R -- "${template_dir}/." "$dest"; then
		command rm -rf -- "$dest"
		return 1
	fi

	for file in "${dest}/README.md" "${dest}/docs/spec.md"; do
		if [[ -f "$file" ]]; then
			if ! content="$(<"$file")" || ! printf '%s\n' "${content//\{\{PROJECT_NAME\}\}/${project_name}}" >| "$file"; then
				command rm -rf -- "$dest"
				return 1
			fi
		fi
	done

	builtin cd -- "$dest"
}
