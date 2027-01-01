LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := libmtkshim_ui
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := both
LOCAL_SRC_FILES := shims/mtk/ui/mtk_ui.cpp shims/mtk/ui/mtk_gbc1.cpp
LOCAL_SHARED_LIBRARIES := libbinder libui
include $(BUILD_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := libmtkshim_gui
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := both
LOCAL_SRC_FILES := shims/mtk/gui/mtk_gui.cpp
LOCAL_SHARED_LIBRARIES := libbinder libgui libui
include $(BUILD_SHARED_LIBRARY)
