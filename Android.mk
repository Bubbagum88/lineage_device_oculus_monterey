#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),monterey)
include $(call all-subdir-makefiles,$(LOCAL_PATH))

# The Wi-Fi driver reads its config from the firmware folder. Stock links it
# to the copy in /vendor/etc/wifi (a symlink extract-files can't copy).
WCNSS_INI_SYMLINK := $(TARGET_OUT_VENDOR)/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini
$(WCNSS_INI_SYMLINK):
	@mkdir -p $(dir $@)
	$(hide) ln -sf /vendor/etc/wifi/WCNSS_qcom_cfg.ini $@

ALL_DEFAULT_INSTALLED_MODULES += $(WCNSS_INI_SYMLINK)

# Links and mount points stock has in /vendor that extract-files can't copy.
# Without firmware_mnt the modem partition (GPU zap shader, modem firmware)
# never mounts; the rfs links are the modem's and ADSP's remote file system;
# the firmware links point SyncBoss, the battery and Wi-Fi at /persist.
# The Adreno links: stock has lib{,64}/lib{EGL,GLESv2}_adreno.so as links to
# egl/. Separate copies load the driver twice in one process, and the GL
# driver then answers with its stub ("Adreno 4XX, ES 3.0"), so no UI draws.
MONTEREY_FIRMWARE_MNT := $(TARGET_OUT_VENDOR)/firmware_mnt
$(MONTEREY_FIRMWARE_MNT):
	@mkdir -p $@

MONTEREY_VENDOR_LINKS := \
    lib/libEGL_adreno.so:egl/libEGL_adreno.so \
    lib/libGLESv2_adreno.so:egl/libGLESv2_adreno.so \
    lib64/libEGL_adreno.so:egl/libEGL_adreno.so \
    lib64/libGLESv2_adreno.so:egl/libGLESv2_adreno.so \
    firmware/PROX_PS_CAL_VERSION:/persist/PROX_PS_CAL_VERSION \
    firmware/PROX_PS_CANC:/persist/PROX_PS_CANC \
    firmware/PROX_PS_THDH:/persist/PROX_PS_THDH \
    firmware/PROX_PS_THDL:/persist/PROX_PS_THDL \
    firmware/cycle_stats.bin:/persist/battery/cycle_stats.bin \
    firmware/msadp:/dev/block/bootdevice/by-name/msadp \
    firmware/wlan/qca_cld/wlan_mac.bin:/persist/wlan_mac.bin \
    rfs/msm/adsp/hlos:/persist/hlos_rfs/shared \
    rfs/msm/adsp/ramdumps:/data/vendor/tombstones/rfs/lpass \
    rfs/msm/adsp/readonly/firmware:/vendor/firmware_mnt \
    rfs/msm/adsp/readonly/vendor/firmware:/vendor/firmware \
    rfs/msm/adsp/readwrite:/persist/rfs/msm/adsp \
    rfs/msm/adsp/shared:/persist/rfs/shared \
    rfs/msm/mpss/hlos:/persist/hlos_rfs/shared \
    rfs/msm/mpss/ramdumps:/data/vendor/tombstones/rfs/modem \
    rfs/msm/mpss/readonly/firmware:/vendor/firmware_mnt \
    rfs/msm/mpss/readonly/vendor/firmware:/vendor/firmware \
    rfs/msm/mpss/readwrite:/persist/rfs/msm/mpss \
    rfs/msm/mpss/shared:/persist/rfs/shared

MONTEREY_VENDOR_LINK_FILES := $(foreach l,$(MONTEREY_VENDOR_LINKS),$(TARGET_OUT_VENDOR)/$(word 1,$(subst :, ,$(l))))
$(MONTEREY_VENDOR_LINK_FILES):
	@mkdir -p $(dir $@)
	$(hide) ln -sf $(word 2,$(subst :, ,$(filter $(patsubst $(TARGET_OUT_VENDOR)/%,%,$@):%,$(MONTEREY_VENDOR_LINKS)))) $@

ALL_DEFAULT_INSTALLED_MODULES += $(MONTEREY_FIRMWARE_MNT) $(MONTEREY_VENDOR_LINK_FILES)
endif
