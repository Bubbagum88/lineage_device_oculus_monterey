#
# Bring-up scripts and init files for Meta's tracking service on LineageOS.
# Opt-in: only when the Meta blobs are in the tree (extract them from your own
# headset first, see vr-build/BUILD.md) and the build is started with
#   MONTEREY_VR_STACK=true
# Without the blobs these init files would start services whose binaries do not exist.
#
ifeq ($(MONTEREY_VR_STACK),true)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/bringup/trackingservice.rc:$(TARGET_COPY_OUT_SYSTEM)/etc/init/trackingservice.rc \
    $(LOCAL_PATH)/rootdir/bringup/trackwatch.rc:$(TARGET_COPY_OUT_SYSTEM)/etc/init/trackwatch.rc \
    $(LOCAL_PATH)/rootdir/bringup/track_wait.sh:$(TARGET_COPY_OUT_SYSTEM)/bin/track_wait.sh \
    $(LOCAL_PATH)/rootdir/bringup/track_watch.sh:$(TARGET_COPY_OUT_SYSTEM)/bin/track_watch.sh
endif
