#define ENABLE_KIWI_WEB_WORKER 0

#define ENGINE_DEBUG_COLOR(str, color, size) if (CPDOMAvailable) console.log(`%c[Autolayout]: ${str}`,`color:${(typeof color === 'undefined') ? 'white' : color};font-size:${typeof size === 'undefined' ? 12 : size}px;font-weight:bold`)

#if (DEBUG)
#define ENGINE_DEBUG(str, color, size) ENGINE_DEBUG_COLOR(str, color, size)
#define ENGINE_INFO(str) ENGINE_DEBUG_COLOR(str, 'cyan', 12)
#else
#define ENGINE_DEBUG(str, color, size)
#define ENGINE_INFO(str)
#endif

#define ENGINE_WARN(str) ENGINE_DEBUG_COLOR(str, 'orange', 12)
#define ENGINE_ERROR(str) ENGINE_DEBUG_COLOR(str, 'red', 12)

#if (DEBUG)
#define CPAssert(condition, ...) do { if (!(condition)) [CPException raise:CPInternalInconsistencyException format:__VA_ARGS__]; } while (0)
#else
#define CPAssert(condition, ...)
#endif
