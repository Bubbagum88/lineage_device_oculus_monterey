#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# A/B
# The boot control HAL (boot@1.0 + bootctrl.msm8998) comes from the stock
# blobs; boot@1.1/1.2 do not exist in Android 10.
PRODUCT_PACKAGES += \
    update_engine \
    update_engine_sideload \
    update_verifier

AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_system=true \
    POSTINSTALL_PATH_system=system/bin/otapreopt_script \
    FILESYSTEM_TYPE_system=ext4 \
    POSTINSTALL_OPTIONAL_system=true

PRODUCT_PACKAGES += \
    checkpoint_gc \
    otapreopt_script

# AOSP HALs and libraries
# Stock ships these as plain AOSP builds. LineageOS builds the same modules at
# the same paths, so they come from source instead of the blob list.
PRODUCT_PACKAGES += \
    android.hardware.atrace@1.0-service \
    android.hardware.audio@2.0-service \
    android.hardware.audio@5.0-impl \
    android.hardware.audio.effect@5.0-impl \
    android.hardware.boot@1.0-impl \
    android.hardware.boot@1.0-service \
    android.hardware.drm@1.0-impl \
    android.hardware.drm@1.0-service \
    android.hardware.drm@1.2-service.clearkey \
    android.hardware.gatekeeper@1.0-impl \
    android.hardware.gatekeeper@1.0-service \
    android.hardware.graphics.allocator@2.0-impl \
    android.hardware.graphics.allocator@2.0-service \
    android.hardware.keymaster@3.0-impl \
    android.hardware.keymaster@3.0-service \
    android.hardware.memtrack@1.0-impl \
    android.hardware.memtrack@1.0-service \
    android.hardware.renderscript@1.0-impl \
    android.hardware.soundtrigger@2.2-impl \
    android.hardware.wifi@1.0-service \
    audio.primary.default \
    audio.r_submix.default \
    audio.usb.default \
    local_time.default

# AOSP libraries that stock blobs link (ELF NEEDED in the stock image):
# libcld80211 (cnss-daemon), libdrm (libsdmcore, libdrmutils),
# libhwc2on1adapter and libhwc2onfbadapter (composer@2.1-service.monterey),
# libjson (pd-mapper), libkeymaster4support (libdevicecertserviceimpl),
# libstagefright_softomx (libstagefright_softomx_plugin),
# libtinycompress (audio.primary.msm8998).
PRODUCT_PACKAGES += \
    libcld80211 \
    libdrm \
    libhwc2on1adapter \
    libhwc2onfbadapter \
    libjson \
    libkeymaster4support \
    libstagefright_softomx \
    libtinycompress

# More libraries stock blobs need that the first build left out (found on the
# device: CANNOT LINK and "failed to get mapper" in the boot logs).
# mapper@2.0-impl-2.1: composer@2.1-service.monterey ("failed to create
# composer resources", then SurfaceFlinger aborts); usb@1.x and thermal@2.0:
# Meta's USB and thermal HALs; libaudioroute: audio.primary.msm8998;
# libtinyxml: Meta's sensors/audio blobs.
PRODUCT_PACKAGES += \
    android.hardware.graphics.mapper@2.0-impl-2.1 \
    android.hardware.thermal@2.0 \
    android.hardware.usb@1.0 \
    android.hardware.usb@1.1 \
    android.hardware.usb@1.2 \
    libaudioroute \
    libtinyxml

# Wi-Fi (see BoardConfig.mk)
PRODUCT_PACKAGES += \
    hostapd \
    libwifi-hal-qcom \
    libwpa_client \
    wpa_cli \
    wpa_supplicant \
    wpa_supplicant.conf

# API levels
PRODUCT_SHIPPING_API_LEVEL := 25

# Health
# Meta's android.hardware.health@2.0-service.monterey aborts on LineageOS
# ("Assertion failed: deviceTelemetryClient_.get() == nullptr": it needs
# Meta's telemetry service, which we leave out on purpose), so it is not in
# the blob list. healthd (IHealth/backup) provides health instead.

# Overlays
PRODUCT_ENFORCE_RRO_TARGETS := *

# No lock screen (UNTESTED as a build overlay; set live on the headset with
# `locksettings set-disabled true`, see docs/bringup/CHANGES-tracking.md, test 39)
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay

# Product characteristics
PRODUCT_CHARACTERISTICS := nosdcard

# Betta root service (Lineage 17.1 has no su)
PRODUCT_PACKAGES += \
    betta_rootd

# Rootdir
PRODUCT_PACKAGES += \
    fstab.monterey \
    lineage-ramdata.sh \
    init.monterey.rc \
    init.monterey.usb.rc \
    init.recovery.monterey.rc \
    init.recovery.oculus.rc \
    ueventd.monterey.rc

# Tracking bring-up init files and scripts (opt-in: MONTEREY_VR_STACK=true, see vr-tracking.mk)
$(call inherit-product, $(LOCAL_PATH)/vr-tracking.mk)

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH)

# Inherit the proprietary files
$(call inherit-product, vendor/oculus/monterey/monterey-vendor.mk)

# Stereo boot animation (2880x800 frames, measured scaling: x 1:1, y = 1600/height;
# art 50 px inward per eye). See docs/bringup/CHANGES-tracking.md, test 34.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/prebuilts/bootanimation/bootanimation.zip:$(TARGET_COPY_OUT_SYSTEM)/media/bootanimation.zip

# OpenXR runtime registration files (opt-in: MONTEREY_VR_STACK=true, see vr-runtime.mk)
$(call inherit-product, $(LOCAL_PATH)/vr-runtime.mk)
