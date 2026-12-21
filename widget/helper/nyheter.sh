#!/system/bin/sh
# Runs only as Feeder. Never read or execute commands from the trigger file.
set -eu
dir=/data/misc/nyheter
db=/data/user/0/com.nononsenseapps.feeder/databases/rssDatabase
export PATH=/system/bin
publish() {
    [ -r "$db" ] || return 0
    sqlite3 -batch -readonly "$db" "PRAGMA query_only=ON;
      SELECT json_object('id',i.id,'source',coalesce(nullif(f.custom_title,''),f.title),
       'date',i.pub_date,'image',case when json_valid(i.image_url) then json_extract(i.image_url,'$.url') else null end)
       FROM feed_items i JOIN feeds f ON f.id=i.feed_id
       WHERE i.block_time IS NULL ORDER BY i.primary_sort_time DESC LIMIT 200;" > "$dir/headlines" && echo END >> "$dir/headlines"
}
publish || :
if [ "$#" = 0 ]; then
    exec inotifyd /system/bin/nyheter-publish "$dir/request:w"
fi
