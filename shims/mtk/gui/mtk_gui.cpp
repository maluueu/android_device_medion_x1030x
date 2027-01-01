#include <ui/GraphicBufferMapper.h>
#include <ui/Rect.h>
#include <binder/IBinder.h>
#include <utils/RefBase.h>
#include <utils/StrongPointer.h>

// Android 7 MediaTek GUI extensions still import this framework helper, but
// Android 8.1 removed it from libgui. HWC uses it only for optional dump
// tunnels; returning an empty interface lets normal composition proceed.
namespace android {
class IDumpTunnel : public RefBase {
public:
    static sp<IDumpTunnel> asInterface(const sp<IBinder>& binder);
};

sp<IDumpTunnel> IDumpTunnel::asInterface(const sp<IBinder>&) {
    return sp<IDumpTunnel>();
}
}

extern "C" {
    void _ZN7android19GraphicBufferMapper4lockEPK13native_handlejRKNS_4RectEPPv(buffer_handle_t, uint32_t, const android::Rect&, void**);

    void _ZN7android19GraphicBufferMapper4lockEPK13native_handleiRKNS_4RectEPPv(buffer_handle_t handle, int usage, const android::Rect& bounds, void** vaddr) {
        _ZN7android19GraphicBufferMapper4lockEPK13native_handlejRKNS_4RectEPPv(handle, static_cast<uint32_t>(usage), bounds, vaddr);
    }

    void _ZN7android5Fence4waitEi(int);

    void _ZN7android5Fence4waitEj(unsigned int timeout) {
        _ZN7android5Fence4waitEi(static_cast<int>(timeout));
    }
}
