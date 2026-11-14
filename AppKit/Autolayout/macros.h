#define ENABLE_KIWI_WEB_WORKER 0

#define ENGINE_DEBUG_COLOR(str, color, size) if (CPDOMAvailable) console.log(`%c[Autolayout]: ${str}`,`color:${color};font-size:${size}px;font-weight:bold`)

#if (DEBUG)
#define ENGINE_DEBUG(str, color) ENGINE_DEBUG_COLOR(str, color, 12)
#define ENGINE_INFO(str) ENGINE_DEBUG_COLOR(str, 'cyan', 12)
#else
#define ENGINE_DEBUG(str, color)
#define ENGINE_INFO(str)
#endif

#define ENGINE_WARN(str) ENGINE_DEBUG_COLOR(str, 'orange', 12)
#define ENGINE_ERROR(str) ENGINE_DEBUG_COLOR(str, 'red', 12)
