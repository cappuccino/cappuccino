#define ENABLE_KIWI_WEB_WORKER 0

#define ENGINE_DEBUG_COLOR(...) if (CPDOMAvailable) (function(a, b, c) { console.log(`%c[Autolayout]: ${a}`,`color:${b??AutolayoutColor(self)};size:${c??12}px;font-weight:bold;`); }).call(null, __VA_ARGS__)

#if (DEBUG)
#define ENGINE_DEBUG(...) ENGINE_DEBUG_COLOR(__VA_ARGS__)
#define ENGINE_INFO(str) ENGINE_DEBUG_COLOR(str, "cyan", 12)
#else
#define ENGINE_DEBUG(...)
#define ENGINE_INFO(str)
#endif

#define ENGINE_WARN(str) ENGINE_DEBUG_COLOR(str, "orange", 12)
#define ENGINE_ERROR(str) ENGINE_DEBUG_COLOR(str, "red", 12)

#if (DEBUG)
#define CPAssert(condition, ...) do { if (!(condition)) [CPException raise:CPInternalInconsistencyException format:__VA_ARGS__]; } while (0)
#else
#define CPAssert(condition, ...)
#endif
