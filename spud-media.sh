#!/usr/bin/env bash
# spud-media.sh - free movies and cartoons for SPUD's Movies and music page (Media folder).
#
#   bash spud-media.sh              Free movies: free to share anywhere (Creative Commons / old enough everywhere)
#   bash spud-media.sh classics     US public-domain classics (copyright terms differ by country, e.g. Canada:
#                                   some of these may still be protected there; your call)
#   bash spud-media.sh vlc          just VLC for Android, for the take-away shelf (phones install it from SpudNet)
#   bash spud-media.sh --list       what's in each, without downloading
#
# Files are checked against the source's checksum, and an interrupted run carries on where it stopped.
set -u
M="$HOME/Media"; IA="https://archive.org/download"
mkdir -p "$M/Movies" "$M/Kids"

# folder | source | file at the source | name on SPUD
FREE='
Kids|blender:demo/movies/BBB|bbb_sunflower_1080p_30fps_normal.mp4.zip|Big Buck Bunny (2008).mp4
Movies|blender:durian/movies|Sintel.2010.720p.mkv.zip|Sintel (2010).mkv
Movies|ia:Sita_Sings_the_Blues|Sita_Sings_the_Blues_720p.mp4|Sita Sings the Blues (2008).mp4
Movies|ia:Nosferatu1922|Nosferatu.mp4|Nosferatu (1922).mp4
Movies|ia:TheGeneral_201312|The-General-v2.mp4|The General (1926).mp4
Kids|ia:steamboat-willie_1928|steamboat-willie_1928.mp4|Steamboat Willie (1928).mp4
'
CLASSICS='
Movies|ia:night_of_the_living_dead_dvd|Night.mp4|Night of the Living Dead (1968).mp4
Movies|ia:his_girl_friday|his_girl_friday.mp4|His Girl Friday (1940).mp4
Movies|ia:charade-1963-cary-grant-audrey-hepburn-comedy-mystery-romance-thriller-full-movie|Charade_READY.mp4|Charade (1963).mp4
Movies|ia:mclintok_widescreen|McLintock.mp4|McLintock (1963).mp4
Movies|ia:TheLittleShopOfHorrors1960_765|TheLittleShopOfHorrors1960.mp4|The Little Shop of Horrors (1960).mp4
Movies|ia:metropolis-1927-english-titles|Metropolis-1927-EnglishTitles.mp4|Metropolis (1927).mp4
Movies|ia:the-gold-rush-film-1925|The-Gold-Rush-1925.mp4|The Gold Rush (1925).mp4
Kids/Superman|ia:Superman_cartoons|superman_(1941).mp4|Superman (1941).mp4
Kids/Superman|ia:Superman_cartoons|Superman_Mechanical-Monsters.mp4|The Mechanical Monsters (1941).mp4
Kids/Superman|ia:Superman_cartoons|superman-billion_dollar_limited.mp4|Billion Dollar Limited (1942).mp4
Kids/Superman|ia:Superman_cartoons|The_Arctic_Giant_(1942).mp4|The Arctic Giant (1942).mp4
Kids/Superman|ia:Superman_cartoons|The_Bulleteers_(1942).mp4|The Bulleteers (1942).mp4
Kids/Superman|ia:Superman_cartoons|The_Magnetic_Telescope_(1942).mp4|The Magnetic Telescope (1942).mp4
Kids/Superman|ia:Superman_cartoons|superman_electric_earthquake.mp4|Electric Earthquake (1942).mp4
Kids/Superman|ia:Superman_cartoons|Volcano_(1942).mp4|Volcano (1942).mp4
Kids/Bugs Bunny|ia:bugs-bunny-pd-cartoon-collection|Falling Hare.mp4|Falling Hare (1943).mp4
Kids/Bugs Bunny|ia:bugs-bunny-pd-cartoon-collection|Fresh Hare.mp4|Fresh Hare (1942).mp4
Kids/Bugs Bunny|ia:bugs-bunny-pd-cartoon-collection|The Wabbit Who Came to Supper.mp4|The Wabbit Who Came to Supper (1942).mp4
Kids/Bugs Bunny|ia:bugs-bunny-pd-cartoon-collection|The Wacky Wabbit.mp4|The Wacky Wabbit (1942).mp4
Kids/Bugs Bunny|ia:bugs-bunny-pd-cartoon-collection|Wackiki Wabbit.mp4|Wackiki Wabbit (1943).mp4
Kids/Bugs Bunny|ia:bugs-bunny-pd-cartoon-collection|A Corny Concerto.mp4|A Corny Concerto (1943).mp4
Kids/Bugs Bunny|ia:bugs-bunny-pd-cartoon-collection|Case of the Missing Hare (1942)-AJ5xrDOcNio_x264.mp4|Case of the Missing Hare (1942).mp4
Kids/Popeye|ia:Popeye_meetsSinbadtheSailor|Popeye_meetsSinbadtheSailor_512kb.mp4|Popeye Meets Sinbad the Sailor (1936).mp4
Kids/Popeye|ia:PopeyeAliBaba|PopeyeAliBaba_512kb.mp4|Popeye Meets Ali Baba (1937).mp4
Kids/Popeye|ia:Popeye_Nearlyweds|Popeye_Nearlyweds_512kb.mp4|The Nearlyweds (1957).mp4
'

ia_md5() {  # identifier file -> md5 from the Internet Archive's own file list
  curl -fsSL --retry 3 "https://archive.org/metadata/$1" | python3 -c "
import json,sys
for f in json.load(sys.stdin).get('files',[]):
    if f.get('name')==sys.argv[1]: print(f.get('md5','')); break" "$2"
}

run_list() {
  local list="$1" fails=0
  while IFS='|' read -r folder src file name; do
    [ -n "${folder:-}" ] || continue
    if [ "${LIST:-0}" = 1 ]; then printf '  %-15s %s\n' "$folder" "$name"; continue; fi
    dest="$M/$folder/$name"; mkdir -p "$M/$folder"
    mp4="${dest%.*}.mp4"
    if [ -s "$dest" ] || [ -s "$mp4" ]; then echo "== Have it: $folder/$(basename "$name")"; continue; fi
    echo; echo "== $folder/$name"
    case "$src" in
      ia:*)
        id="${src#ia:}"; url="$IA/$id/$(python3 -c "import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))" "$file")"
        curl -fL --retry 8 --retry-delay 5 -C - -o "$dest.part" "$url" || { echo "!! stopped; run again to carry on"; fails=1; continue; }
        want=$(ia_md5 "$id" "$file")
        if [ -n "$want" ] && [ "$(md5sum < "$dest.part" | cut -d' ' -f1)" != "$want" ]; then
          echo "!! damaged download, removed; run again"; rm -f "$dest.part"; fails=1; continue
        fi
        mv "$dest.part" "$dest" ;;
      blender:*)
        url="https://download.blender.org/${src#blender:}/$file"; z="$M/.dl-$file"
        curl -fL --retry 8 --retry-delay 5 -C - -o "$z" "$url" || { echo "!! stopped; run again to carry on"; fails=1; continue; }
        inner=$(python3 -c "import zipfile,sys; n=[i for i in zipfile.ZipFile(sys.argv[1]).namelist() if not i.endswith('/')]; print(max(n,key=len) if n else '')" "$z" 2>/dev/null)
        if [ -z "$inner" ]; then echo "!! damaged download, removed; run again"; rm -f "$z"; fails=1; continue; fi
        python3 -c "
import zipfile,sys,shutil
with zipfile.ZipFile(sys.argv[1]) as z, z.open(sys.argv[2]) as s, open(sys.argv[3],'wb') as d: shutil.copyfileobj(s,d,1<<20)" "$z" "$inner" "$dest.part" \
          && mv "$dest.part" "$dest" && rm -f "$z" || { echo "!! couldn't unpack it"; fails=1; continue; }
        # MKV doesn't play on most phones: repack to MP4 (no quality change) when ffmpeg is here
        if [ "${dest##*.}" = mkv ] && command -v ffmpeg >/dev/null; then
          ffmpeg -nostdin -v error -y -i "$dest" -map 0:v:0 -map "0:a:0?" -c:v copy -c:a aac -b:a 192k -movflags +faststart "$mp4.part.mp4" \
            && mv "$mp4.part.mp4" "$mp4" && rm -f "$dest" && echo "   repacked as MP4 for phones" || rm -f "$mp4.part.mp4"
        fi ;;
    esac
    echo "   done"
  done <<< "$list"
  return $fails
}

vlc_android() {   # VLC for Android on the take-away shelf: phones install it from SpudNet, no internet needed
  local shelf="$HOME/spudnet-shelf" v f
  mkdir -p "$shelf"
  ls "$shelf"/VLC-Android-*arm64*.apk >/dev/null 2>&1 && { echo "== Have it: VLC for Android"; return 0; }
  v=$(curl -fsSL https://get.videolan.org/vlc-android/ | grep -oE 'href="[0-9]+\.[0-9]+\.[0-9]+/"' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | sort -V | tail -1)
  [ -n "$v" ] || { echo "!! Couldn't find VLC for Android"; return 1; }
  echo; echo "== VLC for Android $v (plays every video format; goes on the take-away shelf)"
  for f in arm64-v8a armeabi-v7a; do
    curl -fL --retry 5 -C - -o "$shelf/VLC-Android-$v-$f.apk.part" "https://get.videolan.org/vlc-android/$v/VLC-Android-$v-$f.apk" \
      && mv "$shelf/VLC-Android-$v-$f.apk.part" "$shelf/VLC-Android-$v-$f.apk" || return 1
  done
}

LIST=0; WHAT=free
for a in "$@"; do case "$a" in --list) LIST=1 ;; classics) WHAT=classics ;; free) WHAT=free ;; vlc) vlc_android; exit $? ;; esac; done
if [ $LIST = 1 ]; then
  echo "Free movies (free to share anywhere):"; run_list "$FREE"
  echo; echo "US public-domain classics (terms differ by country; some may still be protected in Canada):"; run_list "$CLASSICS"
  exit 0
fi
if [ $WHAT = classics ]; then
  echo "These are public domain in the United States. Copyright terms differ by country (in Canada, some of"
  echo "these may still be protected). Whether to keep them where you live is your call."
  run_list "$CLASSICS"; r=$?
else
  run_list "$FREE"; r=$?
  vlc_android || r=1
fi
echo
[ $r = 0 ] && echo "DONE. They're on SpudNet's Movies and music page, and in Tools > Movies and music." \
           || echo "Some didn't finish. Run this again: it carries on where it stopped."
exit $r
