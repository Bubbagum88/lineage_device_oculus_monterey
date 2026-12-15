#!/system/bin/sh
# Run on ROOTED STOCK (slot a): su -c 'sh /data/local/tmp/lineage-make-data.sh'
# Makes LineageOS's /data: an 8 GB ext4 image at /data/lineage/data.img.
# /data/lineage is made by hand (not by init), so FBE gives it no key and
# LineageOS can read it. Touches nothing else. Re-running refuses to
# overwrite an existing image.
set -e
D=/data/lineage
IMG=$D/data.img
SIZE_MB=8192
[ "$(id -u)" = 0 ] || { echo "needs root (su)"; exit 1; }
[ -e $IMG ] && { echo "$IMG already exists, not touching it"; ls -l $IMG; exit 0; }
FREE_KB=$(df -k /data | tail -1 | awk '{print $4}')
FREE_MB=$((FREE_KB / 1024))
echo "free on /data: ${FREE_MB} MB"
[ "$FREE_MB" -gt $((SIZE_MB + 4096)) ] || { echo "not enough free space (need ${SIZE_MB} MB + 4 GB spare)"; exit 1; }
mkdir -p $D
chmod 0700 $D
fallocate -l ${SIZE_MB}M $IMG 2>/dev/null || truncate -s ${SIZE_MB}M $IMG
mke2fs -q -t ext4 -b 4096 -L lineage_data $IMG
chmod 0600 $IMG
ls -l $D
df -h /data | tail -1
echo "done: $IMG"
