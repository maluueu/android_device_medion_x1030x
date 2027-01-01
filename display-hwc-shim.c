#define LOG_TAG "x1030x-hwc-shim"

#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <hardware/hardware.h>
#include <hardware/gralloc.h>
#include <hardware/hwcomposer.h>
#include <linux/fb.h>
#include <log/log.h>
#include <cutils/native_handle.h>
#include <sync/sync.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>

struct x1030x_vsync_config {
    uint32_t session_id;
    uint32_t vsync_count;
    uint64_t vsync_timestamp;
    int32_t fps;
};

#define X1030X_DISP_IOCTL_WAIT_FOR_VSYNC _IOW('O', 213, struct x1030x_vsync_config)

static hw_module_t *g_lenovo_module;
static int (*g_get_configs)(hwc_composer_device_1_t *, int, uint32_t *, size_t *);
static int (*g_get_attributes)(hwc_composer_device_1_t *, int, uint32_t,
                               const uint32_t *, int32_t *);
static int (*g_get_active_config)(hwc_composer_device_1_t *, int);
static int (*g_set_active_config)(hwc_composer_device_1_t *, int, int);
static const gralloc_module_t *g_gralloc;
static int g_fb_fd = -1;
static uint8_t *g_fb;
static struct fb_fix_screeninfo g_fb_fix;
static struct fb_var_screeninfo g_fb_var;
static unsigned g_fb_page;
static int g_target_logged;
static int g_disp_fd = -1;
static int g_vsync_logged;

static int shim_prepare(hwc_composer_device_1_t *dev, size_t num_displays,
                        hwc_display_contents_1_t **displays) {
    (void)dev;
    if (displays == NULL) return 0;
    for (size_t d = 0; d < num_displays; ++d) {
        hwc_display_contents_1_t *list = displays[d];
        if (list == NULL) continue;
        for (size_t i = 0; i < list->numHwLayers; ++i) {
            hwc_layer_1_t *layer = &list->hwLayers[i];
            if (layer->compositionType != HWC_FRAMEBUFFER_TARGET &&
                layer->compositionType != HWC_SIDEBAND) {
                layer->compositionType = HWC_FRAMEBUFFER;
                layer->hints = 0;
            }
        }
    }
    return 0;
}

static int shim_get_configs(hwc_composer_device_1_t *dev, int display,
                            uint32_t *configs, size_t *count) {
    if (display != HWC_DISPLAY_PRIMARY || count == NULL) {
        return g_get_configs ? g_get_configs(dev, display, configs, count) : -EINVAL;
    }
    if (*count != 0 && configs != NULL) configs[0] = 0;
    *count = 1;
    return 0;
}

static int shim_get_attributes(hwc_composer_device_1_t *dev, int display,
                               uint32_t config, const uint32_t *attrs,
                               int32_t *values) {
    if (display != HWC_DISPLAY_PRIMARY || config != 0 || attrs == NULL || values == NULL) {
        return g_get_attributes ? g_get_attributes(dev, display, config, attrs, values) : -EINVAL;
    }
    for (size_t i = 0; attrs[i] != HWC_DISPLAY_NO_ATTRIBUTE; ++i) {
        switch (attrs[i]) {
            case HWC_DISPLAY_VSYNC_PERIOD: values[i] = 16666667; break;
            case HWC_DISPLAY_WIDTH: values[i] = 1200; break;
            case HWC_DISPLAY_HEIGHT: values[i] = 1920; break;
            case HWC_DISPLAY_DPI_X: values[i] = 240000; break;
            case HWC_DISPLAY_DPI_Y: values[i] = 240000; break;
            case HWC_DISPLAY_COLOR_TRANSFORM: values[i] = 0; break;
            default: return -EINVAL;
        }
    }
    return 0;
}

static int shim_get_active_config(hwc_composer_device_1_t *dev, int display) {
    if (display == HWC_DISPLAY_PRIMARY) return 0;
    return g_get_active_config ? g_get_active_config(dev, display) : HWC_ERROR;
}

static int shim_set_active_config(hwc_composer_device_1_t *dev, int display, int config) {
    if (display == HWC_DISPLAY_PRIMARY && config == 0) return 0;
    return g_set_active_config ? g_set_active_config(dev, display, config) : -EINVAL;
}

static int shim_set(hwc_composer_device_1_t *dev, size_t num_displays,
                    hwc_display_contents_1_t **displays) {
    (void)dev;
    if (num_displays == 0 || displays == NULL || displays[HWC_DISPLAY_PRIMARY] == NULL)
        return 0;
    hwc_display_contents_1_t *list = displays[HWC_DISPLAY_PRIMARY];
    if (list->numHwLayers == 0) return 0;
    hwc_layer_1_t *target = &list->hwLayers[list->numHwLayers - 1];
    if (target->compositionType != HWC_FRAMEBUFFER_TARGET || target->handle == NULL)
        return -EINVAL;
    if (target->acquireFenceFd >= 0) {
        int rc = sync_wait(target->acquireFenceFd, -1);
        close(target->acquireFenceFd);
        target->acquireFenceFd = -1;
        if (rc != 0) return -errno;
    }
    if (g_gralloc == NULL) {
        const hw_module_t *module = NULL;
        int rc = hw_get_module(GRALLOC_HARDWARE_MODULE_ID, &module);
        if (rc != 0 || module == NULL) return rc != 0 ? rc : -ENODEV;
        g_gralloc = (const gralloc_module_t *)module;
    }
    if (g_fb_fd < 0) {
        g_fb_fd = open("/dev/graphics/fb0", O_RDWR | O_CLOEXEC);
        if (g_fb_fd < 0) return -errno;
        if (ioctl(g_fb_fd, FBIOGET_FSCREENINFO, &g_fb_fix) != 0 ||
            ioctl(g_fb_fd, FBIOGET_VSCREENINFO, &g_fb_var) != 0) return -errno;
        g_fb = mmap(NULL, g_fb_fix.smem_len, PROT_READ | PROT_WRITE, MAP_SHARED, g_fb_fd, 0);
        if (g_fb == MAP_FAILED) { g_fb = NULL; return -errno; }
    }
    void *source = NULL;
    int rc = g_gralloc->lock(g_gralloc, target->handle, GRALLOC_USAGE_SW_READ_OFTEN,
                             0, 0, 1200, 1920, &source);
    if (rc != 0 || source == NULL) return rc != 0 ? rc : -EFAULT;
    const size_t row_bytes = 1200u * 4u;
    size_t source_stride = 1200;
    const native_handle_t *native = target->handle;
    if (!g_target_logged) {
        ALOGI("FB target handle fds=%d ints=%d", native->numFds, native->numInts);
        for (int i = 0; i < native->numInts; ++i) {
            int value = native->data[native->numFds + i];
            ALOGI("FB target handle int[%d]=%d", i, value);
            if (value >= 1200 && value <= 1500) source_stride = (size_t)value;
        }
        g_target_logged = 1;
        ALOGI("FB target source stride=%zu; MTKFB stride=%u", source_stride,
              g_fb_fix.line_length);
    }
    if (g_fb_var.xres < 1200 || g_fb_var.yres < 1920 ||
        g_fb_fix.line_length < row_bytes || source_stride < 1200) {
        g_gralloc->unlock(g_gralloc, target->handle);
        return -EINVAL;
    }
    uint32_t next_y = g_fb_var.yoffset;
    if (g_fb_var.yres_virtual >= g_fb_var.yres * 2) {
        unsigned pages = g_fb_var.yres_virtual / g_fb_var.yres;
        g_fb_page = (g_fb_page + 1) % pages;
        next_y = g_fb_page * g_fb_var.yres;
    }
    for (size_t y = 0; y < 1920; ++y) {
        size_t dst_y = y + next_y;
        memcpy(g_fb + dst_y * g_fb_fix.line_length,
               (const uint8_t *)source + y * source_stride * 4u, row_bytes);
    }
    g_gralloc->unlock(g_gralloc, target->handle);
    if (g_disp_fd < 0) g_disp_fd = open("/dev/mtk_disp_mgr", O_RDWR | O_CLOEXEC);
    if (g_disp_fd >= 0) {
        struct x1030x_vsync_config vsync = {0, 0, 0, 0};
        int wait_rc = ioctl(g_disp_fd, X1030X_DISP_IOCTL_WAIT_FOR_VSYNC, &vsync);
        if (!g_vsync_logged) {
            if (wait_rc == 0) ALOGI("MTK VSYNC wait is active");
            else ALOGW("MTK VSYNC wait failed: %s", strerror(errno));
            g_vsync_logged = 1;
        }
    } else if (!g_vsync_logged) {
        ALOGW("cannot open MTK display manager for VSYNC: %s", strerror(errno));
        g_vsync_logged = 1;
    }
    g_fb_var.yoffset = next_y;
    if (ioctl(g_fb_fd, FBIOPAN_DISPLAY, &g_fb_var) != 0) return -errno;
    list->retireFenceFd = -1;
    target->releaseFenceFd = -1;
    return 0;
}

static int shim_open(const struct hw_module_t *module, const char *name,
                     struct hw_device_t **device) {
    (void)module;
    if (name == NULL || strcmp(name, HWC_HARDWARE_COMPOSER) != 0 || device == NULL) return -EINVAL;
    if (g_lenovo_module == NULL) {
#if defined(__LP64__)
        const char *path = "/vendor/lib64/hw/hwcomposer.lenovo.so";
#else
        const char *path = "/vendor/lib/hw/hwcomposer.lenovo.so";
#endif
        void *handle = dlopen(path, RTLD_NOW | RTLD_LOCAL);
        if (handle == NULL) {
            ALOGE("cannot load Lenovo HWC: %s", dlerror());
            return -ENODEV;
        }
        g_lenovo_module = (hw_module_t *)dlsym(handle, HAL_MODULE_INFO_SYM_AS_STR);
        if (g_lenovo_module == NULL) {
            ALOGE("Lenovo HWC has no HMI symbol: %s", dlerror());
            return -ENODEV;
        }
    }
    int rc = g_lenovo_module->methods->open(g_lenovo_module, name, device);
    if (rc != 0) return rc;
    hwc_composer_device_1_t *g_device = (hwc_composer_device_1_t *)*device;
    g_get_configs = g_device->getDisplayConfigs;
    g_get_attributes = g_device->getDisplayAttributes;
    g_get_active_config = g_device->getActiveConfig;
    g_set_active_config = g_device->setActiveConfig;
    g_device->prepare = shim_prepare;
    g_device->getDisplayConfigs = shim_get_configs;
    g_device->getDisplayAttributes = shim_get_attributes;
    g_device->getActiveConfig = shim_get_active_config;
    g_device->setActiveConfig = shim_set_active_config;
    g_device->set = shim_set;
    ALOGI("Lenovo HWC opened; overriding primary mode to 1200x1920@60");
    return 0;
}

static struct hw_module_methods_t g_methods = { .open = shim_open };

hwc_module_t HAL_MODULE_INFO_SYM = {
    .common = {
        .tag = HARDWARE_MODULE_TAG,
        .module_api_version = HWC_MODULE_API_VERSION_0_1,
        .hal_api_version = HARDWARE_HAL_API_VERSION,
        .id = HWC_HARDWARE_MODULE_ID,
        .name = "X1030X display mode shim",
        .author = "MEDION X10302 bring-up",
        .methods = &g_methods,
    },
};
