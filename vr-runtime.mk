#
# OpenXR runtime registration files, installed by the build instead of by hand.
# Opt-in (MONTEREY_VR_STACK=true, same switch as vr-tracking.mk) because they point at
# the Monado library and APK, which are not in this tree (see vr-build/BUILD.md, step 4).
#
# Why these live in /system: the Khronos loader on Android only finds a runtime in
# /system/etc/openxr/1/active_runtime.json, and the app linker namespace only lets an app
# load a library listed in /system/etc/public.libraries-<name>.txt (the library must be
# called libopenxr.<name>.so). To use another runtime, change these two files and the
# library name; nothing in Betta changes.
#
ifeq ($(MONTEREY_VR_STACK),true)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/bringup/monado/active_runtime.json:$(TARGET_COPY_OUT_SYSTEM)/etc/openxr/1/active_runtime.json \
    $(LOCAL_PATH)/rootdir/bringup/monado/public.libraries-monado.txt:$(TARGET_COPY_OUT_SYSTEM)/etc/public.libraries-monado.txt \
    $(LOCAL_PATH)/rootdir/bringup/monado/privapp-permissions-monado.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-monado.xml \
    $(LOCAL_PATH)/rootdir/bringup/betta/privapp-permissions-betta.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-betta.xml
endif
