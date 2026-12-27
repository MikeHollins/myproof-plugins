# Runs before Claude reads a file or runs a command, with that call as JSON on
# standard input. It stops the call when it would print the MyProof key from an
# env file into the chat. It reads env files on this computer, sends nothing
# and writes nothing. Everything else goes through, such as starting the app
# with the file, or showing the policy line.
#
# It is a guard against an easy mistake, not a wall: a command can be written
# so that this script does not recognise it.
#
# POSIX awk, because every shell that Claude Code uses for hooks has it. It
# exits with 3 to stop a call. hooks.json turns that into Claude Code's 2, so an
# error in awk itself, which can also be a 2, never blocks anyone's work.

{ input = input $0 "\n" }

END {
  tool = field("tool_name")
  cwd = field("cwd"); gsub(/\\/, "/", cwd)
  if (cwd == "") cwd = "."
  if (tool == "Read") check_read(field("file_path"))
  else if (tool == "Grep") check_search()
  else {
    # A command given to another shell as text joins this list.
    waiting[jobs = 1] = field("command"); places[1] = cwd
    for (job = 1; job <= jobs && job <= 20; job++) check_command(waiting[job], places[job])
  }
  exit 0
}

function stop(file) {
  print "MyProof stopped this, because it would show the MyProof key in " file " in the chat. Do not try another way to read that file." > "/dev/stderr"
  print "Which rule the app uses: grep '^MYPROOF_POLICY_ID=' .env.local, then look up that policy with the MyProof tools." > "/dev/stderr"
  print "Only the names of the settings: cut -d= -f1 .env.local" > "/dev/stderr"
  print "To start a Node app with the file: node --env-file=.env.local <file>. To search the project: add --exclude='.env*'." > "/dev/stderr"
  exit 3
}

# The decoded string value of a key in the input, or "".
function field(name,    rest, out, c, skip, pieces, k, n) {
  if (!match(input, "\"" name "\"[ \t\r\n]*:[ \t\r\n]*\"")) return ""
  # Between two backslashes the text is plain, so it is copied in one go.
  n = split(substr(input, RSTART + RLENGTH), pieces, "\\"); out = ""; skip = 0
  for (k = 1; k <= n; k++) {
    rest = pieces[k]
    if (k > 1 && !skip) {
      c = substr(rest, 1, 1); rest = substr(rest, 2)
      # An empty piece is the second backslash of a pair.
      if (c == "") { out = out "\\"; skip = 1; continue }
      if (c == "n") c = "\n"
      else if (c == "t") c = "\t"
      else if (c == "r") c = ""
      else if (c == "u") { c = unicode(substr(rest, 1, 4)); rest = substr(rest, 5) }
      out = out c
    }
    skip = 0
    if (index(rest, "\"")) return out substr(rest, 1, index(rest, "\"") - 1)
    out = out rest
  }
  return out
}

# Only plain characters matter here; any other becomes a placeholder.
function unicode(hex,    i, value) {
  value = 0; hex = tolower(hex)
  for (i = 1; i <= 4; i++) value = value * 16 + index("0123456789abcdef", substr(hex, i, 1)) - 1
  return (value >= 32 && value < 127) ? sprintf("%c", value) : "_"
}

function absolute(file, folder) {
  gsub(/\\/, "/", file)
  if (file ~ /^\// || file ~ /^[A-Za-z]:\//) return file
  if (file ~ /^~\//) return ENVIRON["HOME"] substr(file, 2)
  sub(/^(\.\/)+/, "", file)
  return folder "/" file
}

function quoted(text) { gsub(/'/, "'\\''", text); return "'" text "'" }

# The line with the key in this file, or "". It opens regular files only: awk
# would wait for a pipe, and gawk reads a name under /inet as a connection.
function key_line(file,    line, found) {
  if (file in seen) return seen[file]
  seen[file] = found = ""
  if (file ~ /^\/+inet[46]?\// || file ~ /(example|sample|template|dist)$/) return ""
  if (system("test -f " quoted(file)) != 0) return ""
  while ((getline line < file) > 0)
    if (line ~ /^[ \t]*(export[ \t]+)?MYPROOF_API_KEY[ \t]*=[ \t]*["']?[^ \t"'\r]/) { found = line; break }
  close(file)
  seen[file] = found
  return found
}

# Env files with a key in this folder and two levels below it.
function find_key_files(folder,    command, line, place) {
  if (folder in listed) return
  listed[folder] = 1
  place = quoted(folder)
  command = "ls -d " place "/.env* " place "/*/.env* " place "/*/*/.env* 2>/dev/null"
  while ((command | getline line) > 0)
    if (key_line(line) != "") key_files[++key_count] = line
  close(command)
}

# Whether git leaves this file out. Searches that honour .gitignore do the same.
# The project's own git settings must not start anything: with --no-index git
# does not read the index, so it never fetches a missing file.
function git_ignores(file,    folder) {
  if (file in ignored) return ignored[file]
  folder = file; sub(/\/[^\/]*$/, "", folder)
  return ignored[file] = system("cd " quoted(folder) " 2>/dev/null && while [ ! -e .git ]; do case \"$PWD\" in /|//) exit 1;; esac; cd .. || exit 1; done && GIT_NO_LAZY_FETCH=1 git -c core.fsmonitor=false check-ignore --no-index -q " quoted(file) " >/dev/null 2>&1") == 0
}

# Which file with a key a word names, or "".
function names_key_file(word, folder,    text, file, i) {
  text = word
  # The variable of a "for" that went over env files.
  for (i in loops) if (loops[i] != "" && word ~ ("[$][{]?" i "([^A-Za-z0-9_]|$)")) return loops[i]
  # A path can have spaces and quotes in it.
  if (word ~ /\.env/ && word !~ /\n/ && key_line(absolute(word, folder)) != "") return absolute(word, folder)
  while (match(text, /[^ \t"'`=<>(),;:]*\.env[^ \t"'`<>(),;:]*/)) {
    file = substr(text, RSTART, RLENGTH)
    text = substr(text, RSTART + RLENGTH)
    if (file ~ /[*?$]|\[|\{/) {
      find_key_files(folder)
      if (key_count > 0) return key_files[1]
    } else {
      file = absolute(file, folder)
      if (key_line(file) != "") return file
    }
  }
  return ""
}

# Whether a search would print the line with the key. kind is "F" for plain
# text, "G" for grep's basic patterns and "E" for the others.
function search_shows(pattern, line, kind, ignore_case, inverted, only_match,    shown) {
  if (ignore_case) { pattern = tolower(pattern); line = tolower(line) }
  if (pattern == "") shown = 1
  else if (kind == "F") shown = index(line, pattern) > 0
  # Signs that awk cannot read. A guess is better than an error.
  else if (pattern ~ /\(\?|\\[xQEpPkuUNX0-9]/) shown = pattern ~ /[Kk][Ee][Yy]|[Mm][Yy][Pp][Rr][Oo][Oo][Ff]/
  else {
    if (kind == "G") pattern = extended(pattern)
    gsub(/\\[bB<>]/, "", pattern); gsub(/\\d/, "[0-9]", pattern)
    gsub(/\\w/, "[A-Za-z0-9_]", pattern); gsub(/\\s/, "[ \t]", pattern)
    # At the start of a part, a repeat sign is plain to grep and an error to awk.
    while (match(pattern, /(^|[|(])[*+?]/)) pattern = substr(pattern, 1, RSTART + RLENGTH - 2) "\\" substr(pattern, RSTART + RLENGTH - 1)
    shown = match(line, pattern) > 0
    # Only the matched part is printed, such as the name of the setting.
    if (shown && only_match && !inverted) return RSTART + RLENGTH - 1 > index(line, "=")
  }
  return inverted ? !shown : shown
}

# In a basic pattern these signs are plain, and the backslash gives them a meaning.
function extended(pattern,    i, c, out) {
  out = ""
  for (i = 1; i <= length(pattern); i++) {
    c = substr(pattern, i, 1)
    if (c == "\\") { i++; c = substr(pattern, i, 1); out = out (c ~ /[(){}+?|]/ ? c : "\\" c) }
    else out = out (c ~ /[(){}+?|]/ ? "\\" c : c)
  }
  return out
}

function check_read(file) {
  if (file !~ /\.env/) return
  file = absolute(file, cwd)
  if (key_line(file) != "") stop(file)
}

function check_search(    place, filter, file, around, f) {
  if (field("output_mode") != "content") return
  place = field("path"); filter = field("glob")
  around = input ~ /"(-A|-B|-C|context)"[ \t]*:[ \t]*[1-9]/
  if (place !~ /\.env/ && filter !~ /\.env/) {
    # A search of the whole folder also reads env files that git does not ignore.
    if (filter !~ /^(\*\*\/)?\*?(\.local)?$/ || field("type") != "") return
    file = place == "" ? cwd : absolute(place, cwd); sub(/\/+$/, "", file)
    find_key_files(file)
    for (f = 1; f <= key_count; f++)
      if ((around || search_shows(field("pattern"), key_line(key_files[f]), "E", input ~ /"-i"[ \t]*:[ \t]*true/)) && !git_ignores(key_files[f])) stop(key_files[f])
    return
  }
  if (filter ~ /^!/) return
  file = names_key_file(place ~ /\.env/ ? place : filter "*", cwd)
  if (file == "") return
  if (around || search_shows(field("pattern"), key_line(file), "E", input ~ /"-i"[ \t]*:[ \t]*true/)) stop(file)
}

function add(text) { word = word text; started = 1 }
function end_word() { if (started) words[count, ++size[count]] = word; word = ""; started = 0 }
function end_command(separator) {
  end_word()
  if (size[count] > 0) { after[count] = separator; size[++count] = 0 }
}

# Splits a command line into simple commands, with quotes and $( ) respected,
# then judges each. The text of a here-document is kept apart.
function check_command(command, start,    i, n, c, two, quote, depth, held, marker, rest, lines, line, k, text) {
  if (command !~ /\.env|MYPROOF_API_KEY|grep|rg /) return
  # Easy mistakes are short. Going through this much text would hold up the call.
  if (length(command) > 60000) return
  if (tool == "PowerShell") gsub(/\\/, "/", command)
  split("", words); split("", size); split("", after); split("", here); split("", plain)
  n = length(command); count = 1; size[1] = 0; word = ""; started = 0; quote = ""; depth = 0; marker = ""
  for (i = 1; i <= n; i++) {
    c = substr(command, i, 1); two = substr(command, i, 2)
    if (quote != "" && c !~ /["'\\$`]/) {
      # Quoted text up to the next sign that matters, in one go.
      rest = substr(command, i)
      if (quote == "'") {
        k = index(rest, "'")
        # The shell leaves a dollar sign alone here.
        if (index(k ? substr(rest, 1, k) : rest, "$")) plain[count, size[count] + 1] = 1
      }
      else k = match(rest, /["\\$`]/)
      k = k > 0 ? k - 1 : length(rest)
      add(substr(rest, 1, k)); i += k - 1; continue
    }
    if (quote == "'") {
      if (c == "'") quote = ""
      else { add(c); if (c == "$") plain[count, size[count] + 1] = 1 }
      continue
    }
    if (c == "\\" && (quote == "" || two ~ /["\\$`]$/)) { if (two != "\\\n") add(substr(two, 2)); i++; continue }
    if (two == "$(" || (c == "`" && !(depth > 0 && held[depth] ~ /`/))) {
      end_command("("); held[++depth] = quote (c == "`" ? "`" : ""); quote = ""
      if (c != "`") i++
      continue
    }
    if (quote == "\"") { if (c == "\"") quote = ""; else add(c); continue }
    if ((c == ")" || c == "`") && depth > 0) { end_command(")"); quote = held[depth--]; sub(/`/, "", quote); continue }
    if (c == "'" || c == "\"") { quote = c; started = 1; continue }
    if (two == "<<" && substr(command, i + 2, 1) != "<") {
      match(substr(command, i), /^<<-?[ \t]*["'\\]?[A-Za-z0-9_]*["']?/)
      marker = substr(command, i, RLENGTH); i += RLENGTH - 1
      gsub(/[^A-Za-z0-9_]/, "", marker)
      continue
    }
    if (c == "\n" && marker != "") {
      end_word(); here[count] = ""
      lines = split(substr(command, i + 1), line, "\n")
      for (k = 1; k <= lines; k++) {
        i += length(line[k]) + (k < lines)
        text = line[k]; gsub(/^[ \t]+|[ \t\r]+$/, "", text)
        if (text == marker) break
        here[count] = here[count] line[k] "\n"
      }
      marker = ""; end_command(";"); continue
    }
    if (c == "&" && (substr(command, i - 1, 1) == ">" || substr(command, i + 1, 1) == ">")) { add(c); continue }
    if (two == "||" || two == "&&") { end_command(two); i++; continue }
    if (c ~ /[;|&()\n]/) { end_command(c); continue }
    if (c ~ /[ \t\r]/) end_word(); else add(c)
  }
  end_command("")
  for (i = 1; i < count; i++) start = judge(i, start)
}

# The place of the command's own name among its words.
function verb_at(i,    k) {
  for (k = 1; k < size[i]; k++)
    if (words[i, k] !~ /^(sudo|command|builtin|exec|time|nohup|nice|timeout|if|then|elif|else|while|until|do|!|\{|env)$|^[A-Za-z_][A-Za-z0-9_]*=|^[0-9]+(\.[0-9]+)?[smhd]?$/) break
  return k
}
function verb_of(i,    verb) {
  verb = tolower(words[i, verb_at(i)]); sub(/^.*\//, "", verb)
  return verb
}

function is_reader(verb) {
  return verb ~ /^(cat|bat|batcat|tac|nl|less|more|head|tail|strings|od|xxd|hexdump|base64|sort|uniq|cut|sed|awk|gawk|mawk|diff|jq|paste|fold|column|rev|tee|get-content|gc|type|select-string|sls)$/
}

function has(i, pattern,    k) {
  for (k = verb_at(i) + 1; k <= size[i]; k++) if (words[i, k] ~ pattern) return 1
  return 0
}

# Whether this command shows only the names of the settings, not their values.
function names_only(i, verb,    k, text) {
  if (verb == "cut") return has(i, "^(-d)?=$|^-d=$|^--delimiter==$") && has(i, "^(-f)?1$|^--fields=1$")
  text = ""
  for (k = verb_at(i) + 1; k <= size[i]; k++) text = text " " words[i, k]
  if (verb == "sed") return text ~ /s([\/|,#])=\.\*[\/|,#]=?[^=\/|,#&\\]*[\/|,#]/
  if (verb ~ /awk$/) return text ~ /-F *=/ && text ~ /\$1/ && text !~ /\$[02-9N(]/ && text ~ /print/
  return 0
}

# Whether what this command prints stays out of the chat.
function goes_elsewhere(i,    k, word_, target, next_verb) {
  for (k = verb_at(i); k <= size[i]; k++) {
    word_ = words[i, k]
    if (word_ !~ /^[1&]?>/) continue
    target = word_; sub(/^[1&]?>+[|&]?/, "", target)
    if (target == "") target = words[i, k + 1]
    if (target !~ /^&?[0-9]$|^\/dev\/(stdout|stderr|tty|fd)/) return 1
  }
  if (after[i] == "|" && i + 1 < count) {
    next_verb = verb_of(i + 1)
    if (next_verb ~ /^(wc|shasum|sha256sum|md5sum|md5)$/ || names_only(i + 1, next_verb)) return 1
    if (next_verb ~ /grep$/ && has(i + 1, "^-[A-Za-z]*[qc][A-Za-z]*$|^--(quiet|count)$")) return 1
  }
  return 0
}

# This command prints every line of the file. A search after the pipe can leave
# out the line with the key.
function show(i, file, folder) {
  if (after[i] != "|" || i + 1 >= count || verb_of(i + 1) !~ /^([ef]?grep|rg)$/) stop(file)
  if (goes_elsewhere(i + 1)) return
  piped = file
  judge_search(i + 1, verb_at(i + 1), verb_of(i + 1), folder)
}

# Whether a list of files leaves out what this word names: find ! -name '.env*'.
function leaves_out(i, k) {
  if (verb_of(i) ~ /grep$/) return has(i, "^(-[A-Za-z]*v[A-Za-z]*|--invert-match)$")
  return words[i, k - 1] ~ /^-i?(name|path|wholename)$/ && (words[i, k - 2] ~ /^(!|-not)$/ || words[i, k + 1] == "-prune")
}

# Judges one simple command and returns the folder that the next one runs in.
function judge(i, folder,    verb, k, file, code) {
  k = verb_at(i); verb = verb_of(i)
  if (verb ~ /^(cd|pushd|set-location)$/) return size[i] > k ? absolute(words[i, k + 1], folder) : folder
  if (goes_elsewhere(i)) return folder

  if (verb ~ /^(echo|printf|write-output|write-host)$/) {
    for (k++; k <= size[i]; k++)
      if (words[i, k] ~ /[$]([{]MYPROOF_API_KEY[}]|MYPROOF_API_KEY|env:MYPROOF_API_KEY)/ && !((i, k) in plain)) stop(".env.local")
    return folder
  }
  # Loading the file is how some apps start. Listing the settings after that shows the key.
  if (verb ~ /^(source|\.)$/) {
    for (k++; k <= size[i]; k++) if ((file = names_key_file(words[i, k], folder)) != "") loaded = file
    return folder
  }
  if (loaded != "" && verb ~ /^(printenv|env|set)$/ && size[i] == k) { show(i, loaded, folder); return folder }
  if (loaded != "" && ((verb == "printenv" && has(i, "^MYPROOF_API_KEY$")) || (verb ~ /^(export|declare|typeset)$/ && has(i, "^-[a-z]*[px]$") && !has(i, "="))))
    stop(loaded)
  if (verb == "for") {
    for (k += 2; k <= size[i]; k++)
      if ((file = names_key_file(words[i, k], folder)) != "") code = file
    # The name of the variable. The next "for" can use it for other files.
    k = words[i, verb_at(i) + 1]
    if (k ~ /^[A-Za-z_][A-Za-z0-9_]*$/) loops[k] = code
    return folder
  }
  if (verb ~ /^(ba|z|da|k)?sh$/ && has(i, "^-[a-z]*c$")) {
    while (words[i, k] !~ /^-[a-z]*c$/) k++
    waiting[++jobs] = words[i, k + 1]; places[jobs] = folder
    return folder
  }
  if (verb ~ /^(ba|z|da|k)?sh$/ && here[i] != "") {
    waiting[++jobs] = here[i]; places[jobs] = folder
    return folder
  }
  if (verb == "eval") {
    for (k++; k <= size[i]; k++) code = code " " words[i, k]
    waiting[++jobs] = code; places[jobs] = folder
    return folder
  }
  if (verb ~ /^([ef]?grep|rg|ag)$/) { judge_search(i, k, verb, folder); return folder }

  if (is_reader(verb) || verb ~ /^<|^(done|xargs|find)$/) {
    if (names_only(i, verb) || (verb == "sed" && has(i, "^(-[A-Za-z]*i|--in-place)"))) return folder
    if (verb == "sed" && has(i, "^-[A-Za-z]*n$") && !sed_shows(i, k, folder)) return folder
    if (verb == "tee") return folder
    if (verb ~ /^(xargs|find)$/) {
      # The files come from a search, so any env file with a key counts.
      if (!has(i, "^(cat|bat|less|more|head|tail|strings|base64|sed|awk|tac|nl)$")) return folder
      if (has(i, "^sed$") && has(i, "^(-[A-Za-z]*i|--in-place)")) return folder
      for (code = (verb == "xargs" && i > 1 ? i - 1 : i); code <= i; code++)
        for (k = 1; k <= size[code]; k++)
          if (words[code, k] ~ /\.env/ && !leaves_out(code, k)) { find_key_files(folder); if (key_count > 0) stop(key_files[1]) }
      return folder
    }
    for (; k <= size[i]; k++)
      if (words[i, k] !~ /^-/ && (file = names_key_file(words[i, k], folder)) != "") {
        if (verb == "cat" && !has(i, "^-")) show(i, file, folder)
        else stop(file)
      }
    return folder
  }

  if (verb ~ /^(node|bun|deno|tsx|python[0-9.]*|ruby|perl|php|osascript)$/) {
    code = here[i]
    if (has(i, "^(-[a-zA-Z]*[cepr]|--eval|--print|eval)$"))
      for (k++; k <= size[i]; k++) if (words[i, k] !~ /^-/) code = code " " words[i, k]
    if (code == "") return folder
    if ((file = names_key_file(code, folder)) != "") stop(file)
    if (code ~ /(log|print|write|puts|echo)[^;\n]*MYPROOF_API_KEY/ && code !~ /!!|Boolean|length|len\(|typeof| in |startsWith|\?/) stop(".env.local")
    # All settings at once, after the file was loaded.
    file = loaded
    for (k = verb_at(i) + 1; k <= size[i] && file == ""; k++) if (words[i, k] ~ /^--env-file/) file = names_key_file(words[i, k] " " words[i, k + 1], folder)
    if (file != "" && code !~ /keys\(/ && code ~ /(process\.env|os\.environ)[ ]*([),;}]|$)/ && (code ~ /log|dir|table|print|write|stringify/ || has(i, "^(-[a-z]*p[a-z]*|--print)$"))) stop(file)
    gsub(/[^A-Za-z_]/, "", code)
    if (verb ~ /^(node|bun)$/ && has(i, "^(-[a-z]*p[a-z]*|--print)$") && code == "processenvMYPROOF_API_KEY" && !has(i, "!")) stop(".env.local")
  }
  return folder
}

# sed -n '/pattern/p' file
function sed_shows(i, k, folder,    program, file) {
  file = ""
  for (k++; k <= size[i]; k++) {
    if (words[i, k] ~ /^\/.*\/p$/) program = substr(words[i, k], 2, length(words[i, k]) - 3)
    else if (words[i, k] !~ /^-/ && file == "") file = names_key_file(words[i, k], folder)
  }
  return program == "" || file == "" || search_shows(program, key_line(file), "G")
}

function judge_search(i, k, verb, folder,    w, kind, pattern, given, recursive, hidden, all, quiet, around, icase, inverted, only, inside, outside, places, place, file, m, f, from) {
  from = piped; piped = ""
  kind = verb == "grep" ? "G" : verb == "fgrep" ? "F" : "E"
  given = 0; places = 0
  for (k++; k <= size[i]; k++) {
    w = words[i, k]
    if (w ~ /^[0-9&]*>/) { if (w ~ />$/) k++; continue }
    if (w ~ /^--/) {
      if (w ~ /^--regexp=/) { pattern = substr(w, 10); given = 1 }
      else if (w ~ /^--(quiet|silent|count|files-with-matches|files-without-match|files)$/) quiet = 1
      else if (w ~ /^--(after-context|before-context|context)/) around = 1
      else if (w == "--recursive") recursive = 1
      else if (w == "--ignore-case") icase = 1
      else if (w == "--invert-match") inverted = 1
      else if (w == "--only-matching") only = 1
      else if (w == "--fixed-strings") kind = "F"
      else if (w ~ /^--(extended|perl)-regexp$/) kind = "E"
      else if (w == "--hidden") hidden = 1
      else if (w ~ /^--no-ignore/) all = 1
      else if (w ~ /^--(glob|type)(=|$)/) {
        if (w ~ /=/) sub(/^[^=]*=/, "", w); else w = words[i, ++k]
        if (w ~ /^!/) { if (w ~ /\.env|\*$/) outside = 1 }
        else if (w ~ /\.env|^\*$/) inside = 1
        else outside = outside ? outside : 2
      }
      else if (w ~ /^--exclude=.*\.(env|\*)/) outside = 1
      else if (w ~ /^--include=/) { if (w ~ /\.env/) inside = 1; else outside = outside ? outside : 2 }
      if (w ~ /^--(include|exclude|exclude-dir|max-count|color)$/) k++
      continue
    }
    if (w ~ /^-[A-Za-z0-9]/) {
      if (w ~ /^-[a-zA-Z]*[qclL]/ && w !~ /^-[a-zA-Z]*e./) quiet = 1
      if (w ~ /^-[a-zA-Z]*([ABC]|[0-9])/) around = 1
      if (w ~ /[rR]/ && verb ~ /grep/) recursive = 1
      if (verb == "rg" && w ~ /^-u/) { if (all || w ~ /uu/) hidden = 1; all = 1 }
      if (verb == "rg" && w ~ /^-[gt]$/) {
        w = words[i, ++k]
        if (w ~ /^!/) { if (w ~ /\.env|\*$/) outside = 1 }
        else if (w ~ /\.env|^\*$/) inside = 1
        else outside = outside ? outside : 2
        continue
      }
      if (w ~ /i/) icase = 1
      if (w ~ /v/) inverted = 1
      if (w ~ /o/) only = 1
      if (w ~ /F/) kind = "F"
      if (w ~ /[EP]/ && verb == "grep") kind = "E"
      if (w ~ /[ABCmgtf]$/) k++
      else if (w ~ /e$/) { pattern = words[i, ++k]; given = 1 }
      continue
    }
    if (!given) { pattern = w; given = 1 } else place[++places] = w
  }
  if (quiet == 1) return
  if (from != "" && places == 0) {
    file = key_line(from); w = file; sub(/^[ \t]*(export[ \t]+)?/, "", w)
    if (around || search_shows(pattern, file, kind, icase, inverted, only) || search_shows(pattern, w, kind, icase, inverted, only)) show(i, from, folder)
    return
  }
  for (m = 1; m <= places; m++)
    if ((file = names_key_file(place[m], folder)) != "" && (around || search_shows(pattern, key_line(file), kind, icase, inverted, only))) show(i, file, folder)
  if (outside == 1 || (outside == 2 && !inside) || !(recursive || hidden)) return
  if (places == 0) place[places = 1] = "."
  for (m = 1; m <= places; m++) {
    file = absolute(place[m], folder); sub(/\/+$/, "", file)
    for (f = 1; f <= key_count; f++) delete key_files[f]
    key_count = 0; delete listed[file]
    find_key_files(file)
    for (f = 1; f <= key_count; f++)
      if (search_shows(pattern, key_line(key_files[f]), kind, icase, inverted, only) && !(verb == "rg" && !all && git_ignores(key_files[f]))) stop(key_files[f])
  }
}
