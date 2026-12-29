#!/usr/bin/env bash
# Composes screenshots of a visible change into one annotated comparison sheet.
# It takes image files and coordinates, so any tool can take the shots. Needs
# ImageMagick. Written for bash 3.2, the version macOS ships.
set -eo pipefail
export LC_ALL=C

usage() {
  cat <<'EOF'
Usage: evidence-sheet.sh SHEET-OPTIONS --version LABEL IMAGE [VERSION-OPTIONS] ...

Writes OUT.png (the sheet) and OUT.md (Markdown for the PR body).

Sheet options, before the first --version:
  --out PATH            where to write, without extension, in an existing folder
  --title TEXT          what is true now, in one short sentence
  --subtitle TEXT       optional: the state or unit the reader needs
  --kind fix|change     fix: the first version is judged too, and must fail
                        change: the first version is a neutral starting point
  --rule TEXT           completes "Pass when ..."
  --expect NAME=VALUE   the reading that passes; repeatable

Per version, oldest first, at least two:
  --scale N             image px per coordinate px; default 1
  --crop BOX            show only this part
  --read NAME=VALUE     a value read from the app; repeatable. NAME is letters,
                        digits and underscores
  --caption TEXT        {NAME} quotes a reading
  --source TEXT         commit and where it ran; goes in the Markdown only

Marks, on the version they follow:
  --new BOX             frames it in green and darkens everything else
  --removed BOX         the same in red
  --tag-left            moves the last frame's tag to the left
  --note BOX TEXT       writes TEXT in the margin, connected to the box
  --gap BOX BOX TEXT    the space between two parts, labelled with its px;
                        readable as {gap}, then {gap2}, ...

BOX is x,y,width,height from the top left of the uncropped image, in image px
divided by --scale.

Exit codes: 0 done, 1 the readings do not prove the claim, 2 anything else.

Example:
  evidence-sheet.sh --out /tmp/phone --title "Orders need no phone number" \
    --kind fix --rule "the Order button is enabled" --expect enabled=true \
    --version Before before.png --scale 2 --crop 44,44,522,315 \
      --read enabled=false --note 445,235,79,26 "Required to order" \
    --version After after.png --scale 2 --crop 44,44,522,275 \
      --read enabled=true --note 448,195,76,26 "Optional"
EOF
}

fail() { echo "evidence-sheet: $*" >&2; exit 2; }
# Exit code 1 has a meaning of its own, so a failing command must not end in it.
trap 'exit 2' ERR

GREEN='#1a7f4b' RED='#b42318' PINK='#d6246e' INK='#101418' BG='#e6e9ef'
S=2 # sheet px per coordinate px, so text stays sharp on a retina screen

# ---- Arguments -----------------------------------------------------------------

out='' title='' subtitle='' kind='' rule=''
expects=()
v_label=() v_image=() v_scale=() v_crop=() v_caption=() v_source=() v_gaps=()
r_version=() r_name=() r_value=()
m_version=() m_type=() m_box=() m_text=() m_left=()
v=-1

# Checks a box and stores it in hundredths of a px, into $box: bash has whole
# numbers only, and rounding a box early would make a gap 1px off.
to_box() {
  local n='-?[0-9]+(\.[0-9]+)?(e[-+]?[0-9]+)?'
  [[ $1 =~ ^$n,$n,$n,$n$ ]] || fail "'$1' is not a box: x,y,width,height"
  local x y w h
  IFS=, read -r x y w h <<<"$1"
  # JavaScript writes tiny values as 5.6e-14, which takes no second exponent.
  printf -v x '%.4f' "$x"; printf -v y '%.4f' "$y"; printf -v w '%.4f' "$w"; printf -v h '%.4f' "$h"
  printf -v box '%.0f,%.0f,%.0f,%.0f' "${x}e2" "${y}e2" "${w}e2" "${h}e2"
  IFS=, read -r x y w h <<<"$box"
  ((w > 0 && h > 0)) || fail "box '$1' has no size"
}

# The value version $1 read for $2, into $value; false when it has none.
reading() {
  local i
  for i in "${!r_name[@]}"; do
    if [[ ${r_version[i]} == "$1" && ${r_name[i]} == "$2" ]]; then value=${r_value[i]}; return 0; fi
  done
  return 1
}

check_name() { [[ $2 =~ ^[A-Za-z0-9_]+= ]] || fail "$1 takes NAME=VALUE, with letters, digits and underscores in NAME"; }

add_reading() {
  ! reading "$v" "$1" || fail "${v_label[v]} has two readings named $1"
  r_version+=("$v") r_name+=("$1") r_value+=("$2")
}
add_mark() { m_version+=("$v") m_type+=("$1") m_box+=("$2") m_text+=("$3") m_left+=(''); }

max() { (($1 > $2)) && echo "$1" || echo "$2"; }
min() { (($1 < $2)) && echo "$1" || echo "$2"; }

# The space between two boxes: vertical when one is below the other, else
# horizontal. Sets $box, $axis, and $px in whole px.
between() {
  local ax ay aw ah bx by bw bh x y w h size
  IFS=, read -r ax ay aw ah <<<"$1"
  IFS=, read -r bx by bw bh <<<"$2"
  # Parts that touch can overlap by a fraction of a px, so 1px still counts as below.
  if ((by >= ay + ah - 100 || ay >= by + bh - 100)); then
    if ((ay > by)); then between "$2" "$1"; return; fi
    x=$(max "$ax" "$bx") y=$((ay + ah)) h=$((by - ay - ah)) size=$((by - ay - ah)) axis=y
    w=$(max 2400 $(($(min "$(min $((ax + aw)) $((bx + bw)))" $((x + 24000))) - x)))
  else
    if ((ax > bx)); then between "$2" "$1"; return; fi
    x=$((ax + aw)) y=$(max "$ay" "$by") w=$((bx - ax - aw)) size=$((bx - ax - aw)) axis=x
    h=$(max 800 $(($(min $((ay + ah)) $((by + bh))) - y)))
  fi
  box="$x,$y,$w,$h"
  printf -v px '%.0f' "${size}e-2"
  [[ $px != -0 ]] || px=0
}

[ $# -gt 0 ] || { usage; exit 2; }

while [ $# -gt 0 ]; do
  option=$1
  case $option in
    -h | --help) usage; exit 0 ;;
    --tag-left) need=0 ;;
    --version | --note) need=2 ;;
    --gap) need=3 ;;
    --out | --title | --subtitle | --kind | --rule | --expect | --scale | --crop | --read | --caption | --source | --new | --removed) need=1 ;;
    *) fail "unknown option '$option' (see --help)" ;;
  esac
  [ $# -gt $need ] || fail "$option needs $need value(s)"
  case $option in
    --out | --title | --subtitle | --kind | --rule | --expect | --version) ;;
    *) ((v >= 0)) || fail "$option belongs after a --version" ;;
  esac
  case $option in
    --out) out=$2 ;;
    --title) title=$2 ;;
    --subtitle) subtitle=$2 ;;
    --kind) kind=$2 ;;
    --rule) rule=$2 ;;
    --expect) check_name --expect "$2"; expects+=("$2") ;;
    --version)
      v=$((v + 1))
      [ -n "$2" ] || fail "--version needs a label"
      [ -f "$3" ] || fail "no image at '$3'"
      v_label+=("$2") v_image+=("$3") v_scale+=(1000) v_crop+=('') v_caption+=('') v_source+=('') v_gaps+=(0)
      ;;
    --scale)
      [[ $2 =~ ^[0-9]+(\.[0-9]+)?$ ]] || fail "--scale takes a number"
      # In thousandths, because bash has whole numbers only.
      printf -v thousandths '%.0f' "${2}e3"
      v_scale[v]=$thousandths
      ((v_scale[v] > 0)) || fail "--scale must be above 0"
      ;;
    --crop) to_box "$2"; v_crop[v]=$box ;;
    --read) check_name --read "$2"; add_reading "${2%%=*}" "${2#*=}" ;;
    --caption) v_caption[v]=$2 ;;
    --source) v_source[v]=$2 ;;
    --new) to_box "$2"; add_mark new "$box" New ;;
    --removed) to_box "$2"; add_mark removed "$box" Removed ;;
    --note) [ -n "$3" ] || fail "--note needs its text"; to_box "$2"; add_mark note "$box" "$3" ;;
    --tag-left)
      last=$((${#m_type[@]} - 1))
      [[ $last -ge 0 && ${m_version[last]} == "$v" && ${m_type[last]} =~ ^(new|removed)$ ]] || fail "--tag-left follows --new or --removed"
      m_left[last]=1
      ;;
    --gap)
      to_box "$2"; from=$box
      to_box "$3"; between "$from" "$box"
      v_gaps[v]=$((v_gaps[v] + 1))
      name=gap
      ((v_gaps[v] == 1)) || name=gap${v_gaps[v]}
      add_reading "$name" "$px"
      if ((px > 0)); then
        add_mark "gap$axis" "$box" "${px}px $4"
      else
        echo "evidence-sheet: ${v_label[v]}: $name is ${px}px, so there is no space to mark; quote {$name} in the caption" >&2
      fi
      ;;
  esac
  shift $((need + 1))
done

for name in out title rule; do [ -n "${!name}" ] || fail "--$name is missing"; done
[[ $out != */* || -d ${out%/*} ]] || fail "no folder at '${out%/*}'"
[[ ${out##*/} =~ ^[A-Za-z0-9._-]+$ ]] || fail "--out needs a file name of letters, digits, dots, dashes and underscores"
[[ $kind == fix || $kind == change ]] || fail "--kind must be fix or change"
((${#expects[@]} > 0)) || fail "--expect is missing"
((v >= 1)) || fail "give a --version for before and one for after"

IM=$(command -v magick || command -v convert) || fail "ImageMagick not found; install it with the system's package manager"

# ImageMagick may know no fonts by name, so it gets files.
REGULAR='' BOLD=''
for pair in \
  "/System/Library/Fonts/Supplemental/Arial.ttf|/System/Library/Fonts/Supplemental/Arial Bold.ttf" \
  "$(fc-match -f '%{file}' sans 2>/dev/null)|$(fc-match -f '%{file}' sans:bold 2>/dev/null)" \
  "C:/Windows/Fonts/arial.ttf|C:/Windows/Fonts/arialbd.ttf"; do
  if [[ -f ${pair%|*} && -f ${pair#*|} ]]; then
    REGULAR=${pair%|*} BOLD=${pair#*|}
    break
  fi
done
[ -n "$REGULAR" ] || fail "no sans-serif font found; install one, such as DejaVu Sans, and fontconfig"

# ---- Readings and verdicts -------------------------------------------------------

verdicts=()
for i in "${!v_label[@]}"; do
  text='' rest=${v_caption[i]}
  while [[ $rest =~ \{([A-Za-z0-9_]+)\} ]]; do
    name=${BASH_REMATCH[1]}
    reading "$i" "$name" || fail "${v_label[i]} quotes {$name}, which it did not read"
    text+=${rest%%"{$name}"*}$value
    rest=${rest#*"{$name}"}
  done
  v_caption[i]=$text$rest

  verdict=start
  if [[ $i -gt 0 || $kind == fix ]]; then
    verdict=pass
    for expect in "${expects[@]}"; do
      reading "$i" "${expect%%=*}" || fail "${v_label[i]} has no --read for ${expect%%=*}"
      [[ $value == "${expect#*=}" ]] || verdict=fail
    done
  fi
  verdicts+=("$verdict")
done

# ---- Drawing -------------------------------------------------------------------

tmp=$(mktemp -d "${TMPDIR:-/tmp}/evidence-sheet.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# ImageMagick expands % and \ in text, and reads a file for a leading @.
literal() {
  words=${1//\\/\\\\}
  words=${words//%/%%}
  [[ $words != @* ]] || words="\\$words"
}

# Draws version $1 as two images of the same width: its header and its shot.
draw_version() {
  local i=$1 m x y w h iw ih cx cy cw ch n
  read -r iw ih <<<"$("$IM" "${v_image[i]}[0]" -format '%w %h' info:)"
  [ -n "$ih" ] || fail "cannot read ${v_image[i]}"

  local scale=${v_scale[i]}
  local fw=$((iw * 1000 / scale)) fh=$((ih * 1000 / scale))
  IFS=, read -r cx cy cw ch <<<"${v_crop[i]:-0,0,${fw}00,${fh}00}"
  # Whole px here, outwards, so nothing is cut off.
  cw=$(((cx + cw + 99) / 100)) ch=$(((cy + ch + 99) / 100)) cx=$((cx / 100)) cy=$((cy / 100))
  cw=$((cw - cx)) ch=$((ch - cy))
  # One px of slack, because measured boxes and image sizes round differently.
  ((cx >= -1 && cy >= -1 && cx + cw <= fw + 1 && cy + ch <= fh + 1)) ||
    fail "${v_label[i]}: crop $cx,$cy,$cw,$ch reaches outside the ${fw}x$fh image; is --scale right?"
  cx=$(max "$cx" 0) cy=$(max "$cy" 0) cw=$(min "$cw" $((fw - cx))) ch=$(min "$ch" $((fh - cy)))
  local W=$((cw * S)) H=$((ch * S))

  # Text widths, measured in one go: the version label, then each mark's words.
  local mine=() widths=() measure=()
  literal "${v_label[i]}"
  measure+=(-font "$BOLD" -pointsize 28 "label:$words")
  # Notes run top to bottom and horizontal gaps right to left, so that no line
  # crosses another mark's words.
  while IFS=' ' read -r _ m; do
    [ -n "$m" ] || continue
    mine+=("$m")
    literal "${m_text[m]}"
    n=26
    [[ ${m_type[m]} != note ]] || n=28
    measure+=(-pointsize "$n" "label:$words")
  done <<<"$(for m in "${!m_type[@]}"; do
    [[ ${m_version[m]} == "$i" ]] || continue
    IFS=, read -r x y w h <<<"${m_box[m]}"
    [[ ${m_type[m]} == gapx ]] && echo "$((-x)) $m" || echo "$((2 * y + h)) $m"
  done | sort -n)"
  while read -r n; do widths+=("$n"); done <<<"$("$IM" "${measure[@]}" -format '%w\n' info:)"

  local holes=() lines=() right=$W bottom=$H below=$((H + 16)) last=-1000 color k=0
  for m in "${mine[@]}"; do
    k=$((k + 1))
    local width=${widths[k]}
    IFS=, read -r x y w h <<<"${m_box[m]}"
    x=$(((x - cx * 100) * S / 100)) y=$(((y - cy * 100) * S / 100)) w=$((w * S / 100)) h=$((h * S / 100))
    ((x < W && x + w > 0 && y < H && y + h > 0)) || fail "${v_label[i]}: a ${m_type[m]%[xy]} mark lies outside the crop"
    literal "${m_text[m]}"

    case ${m_type[m]} in
      new | removed)
        color=$GREEN
        [[ ${m_type[m]} == new ]] || color=$RED
        # Some room around the part, kept inside the shot.
        local x2=$(min $((x + w + 12)) $((W - 3))) y2=$(min $((y + h + 12)) $((H - 3)))
        x=$(max $((x - 12)) 2) y=$(max $((y - 12)) 2)
        holes+=('(' mpr:shot -crop "$((x2 - x))x$((y2 - y))+$x+$y" +repage ')' -geometry "+$x+$y" -composite)
        lines+=(-fill none -stroke "$color" -strokewidth 4 -draw "rectangle $x,$y $x2,$y2" -stroke none)
        local tag=$((x2 + 2 - width - 28))
        [[ -z ${m_left[m]} && $tag -gt 0 ]] || tag=$((x - 2))
        ((y < 40)) || y=$((y - 40))
        lines+=('(' -background "$color" -fill white -font "$BOLD" -pointsize 26 "label:$words" -bordercolor "$color" -border 14x6 ')' -geometry "+$tag+$y" -composite)
        right=$(max "$right" $((tag + width + 28)))
        ;;
      gapx | gapy)
        lines+=(-fill "${PINK}4d" -stroke "$PINK" -strokewidth 2 -draw "rectangle $x,$y $((x + w)),$((y + h))" -stroke none)
        if [[ ${m_type[m]} == gapx ]]; then
          # Beside a horizontal gap is the second part, so the label goes under the shot.
          local middle=$((x + w / 2)) path="line $((x + w / 2)),$((y + h)) $((x + w / 2)),$((below + 4))"
          lines+=(-fill none -stroke '#ffffffcc' -strokewidth 10 -draw "$path" -stroke "$PINK" -strokewidth 4 -draw "$path" -stroke none)
          x=$((middle - 2)) y=$below
          below=$((below + 52))
          bottom=$(max "$bottom" "$below")
        else
          y=$(max 0 $((y + h / 2 - 21))) x=$((x + w + 12))
        fi
        lines+=('(' -background "$PINK" -fill white -font "$BOLD" -pointsize 26 "label:$words" -bordercolor "$PINK" -border 14x6 ')' -geometry "+$x+$y" -composite)
        right=$(max "$right" $((x + width + 28)))
        ;;
      note)
        # In a margin on the right, pushed down where two would overlap.
        x=$(min $((x + w + 12)) $((W - 8))) y=$((y + h / 2))
        last=$(max "$y" $((last + 52)))
        local path="polyline $x,$y $((W + 16)),$y $((W + 52)),$last"
        lines+=(-fill none -stroke '#ffffffcc' -strokewidth 10 -draw "$path" -stroke "$PINK" -strokewidth 4 -draw "$path"
          -stroke none -fill "$PINK" -draw "circle $x,$y $((x + 8)),$y"
          '(' -background "$BG" -fill "$INK" -font "$BOLD" -pointsize 28 "label:$words" ')' -geometry "+$((W + 68))+$((last - 17))" -composite)
        right=$(max "$right" $((W + 68 + width)))
        bottom=$(max "$bottom" $((last + 28)))
        ;;
    esac
  done
  ((${#holes[@]} == 0)) || holes=(-fill black -colorize 42 "${holes[@]}")

  # Wide enough for a header with a short caption.
  right=$(max "$right" 560)
  echo "$right" >"$tmp/$i.width"

  "$IM" "${v_image[i]}[0]" -colorspace sRGB -crop "$((cw * scale / 1000))x$((ch * scale / 1000))+$((cx * scale / 1000))+$((cy * scale / 1000))" +repage \
    -resize "${W}x$H!" -background white -alpha remove -alpha off -write mpr:shot \
    "${holes[@]}" -fill none -stroke '#c5cad3' -strokewidth 2 -draw "rectangle 0,0 $((W - 1)),$((H - 1))" -stroke none \
    -background "$BG" -extent "${right}x$bottom" "${lines[@]}" "$tmp/$i.shot.png" &
  local shot=$!

  local fill=$GREEN ink=white pill=$((widths[0] + 48))
  case ${verdicts[i]} in
    fail) fill=$RED ;;
    start) fill=white ink='#30363d' ;;
  esac
  literal "${v_label[i]}"
  local header=('(' -size "${pill}x52" "xc:$BG" -fill "$fill" -draw "roundrectangle 0,0 $((pill - 1)),51 26,26"
    '(' -background none -fill "$ink" -font "$BOLD" -pointsize 28 +size "label:$words" ')' -gravity center -composite ')')
  if [ -n "${v_caption[i]}" ]; then
    literal "${v_caption[i]}"
    header+=('(' -background "$BG" -fill "$INK" -font "$REGULAR" -pointsize 30 -size "$((right - pill - 20))x" -gravity west "caption:$words"
      -gravity northwest -splice 20x8 ')')
  else
    header+=('(' -size "$((right - pill))x1" "xc:$BG" ')')
  fi
  "$IM" "${header[@]}" -background "$BG" -gravity north +append -gravity south -splice 0x20 "$tmp/$i.header.png"
  wait $shot
}

pids=()
for i in "${!v_label[@]}"; do draw_version "$i" & pids+=($!); done
# Waits for all of them, so none still writes to the folder removed on exit.
broken=''
for pid in "${pids[@]}"; do wait "$pid" || broken=1; done
[ -z "$broken" ] || exit 2

# GitHub shows an image about 900px wide, so a wider row makes UI text unreadable.
total=-56 widest=0
for i in "${!v_label[@]}"; do
  width=$(<"$tmp/$i.width")
  total=$((total + width + 56)) widest=$(max "$widest" "$width")
done

literal "$title"
inner=$total
((total <= 3000)) || inner=$widest
inner=$(max "$inner" 800)
sheet=(-background "$BG" -gravity west -fill "$INK" -font "$BOLD" -pointsize 48 -size "${inner}x" "caption:$words")
if [ -n "$subtitle" ]; then
  literal "$subtitle"
  sheet+=(-fill '#4b5563' -font "$REGULAR" -pointsize 30 "caption:$words")
fi
sheet+=(+size -gravity northwest '(' -size 1x32 "xc:$BG" ')' +size)
if ((total <= 3000)); then
  for part in header shot; do
    sheet+=('(')
    for i in "${!v_label[@]}"; do
      ((i == 0)) || sheet+=('(' -size 56x1 "xc:$BG" ')')
      sheet+=("$tmp/$i.$part.png")
    done
    sheet+=(+append ')')
  done
else
  for i in "${!v_label[@]}"; do
    ((i == 0)) || sheet+=('(' -size 1x56 "xc:$BG" ')')
    sheet+=("$tmp/$i.header.png" "$tmp/$i.shot.png")
  done
fi
"$IM" "${sheet[@]}" -append -bordercolor "$BG" -border 56 -alpha off -depth 8 -strip "$out.png"

# ---- Markdown and result -----------------------------------------------------------

cell() { text=${1//|/\\|}; text=${text//$'\n'/ }; }

labels='|' rules='|' said='|' sources='|'
for i in "${!v_label[@]}"; do
  words=${v_caption[i]}
  for m in "${!m_type[@]}"; do
    [[ ${m_version[m]} == "$i" && ${m_type[m]} == note ]] && words="${words:+$words; }${m_text[m]}"
  done
  case ${verdicts[i]} in pass) words="✓ $words" ;; fail) words="✗ $words" ;; esac
  cell "${v_label[i]}"; labels+=" $text |"
  rules+=' --- |'
  cell "$words"; said+=" $text |"
  cell "${v_source[i]}"; sources+=" $text |"
  echo "${v_label[i]}: ${verdicts[i]}"
done
{
  alt=${title//[\[\]]/}
  printf '![%s](./%s.png)\n\nPass when %s.\n\n%s\n%s\n%s\n' "$alt" "$(basename "$out")" "$rule" "$labels" "$rules" "$said"
  [[ $sources =~ ^[\|\ ]*$ ]] || echo "$sources"
} >"$out.md" || fail "cannot write $out.md"
echo "$out.png"

status=0
if [[ $kind == fix && ${verdicts[0]} == pass ]]; then
  echo "evidence-sheet: ${v_label[0]} passes, so it does not show the bug; change the size or fixture" >&2
  status=1
fi
if [[ ${verdicts[v]} == fail ]]; then
  echo "evidence-sheet: ${v_label[v]} fails the rule" >&2
  status=1
fi
exit $status
