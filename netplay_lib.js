// Emscripten JS library: connects the engine's network layer (NetworkingWeb.inl) to window.RSDKNet (netplay.js).
// Linked with:  --js-library engine/netplay_lib.js
mergeInto(LibraryManager.library, {
  rsdk_net_reset: function () {
    if (typeof window !== 'undefined' && window.RSDKNet) window.RSDKNet.reset();
  },
  rsdk_net_send: function (ptr, len) {
    if (window.RSDKNet) window.RSDKNet.fromEngine(HEAPU8.slice(ptr, ptr + len));
  },
  rsdk_net_recv: function (ptr, maxLen) {
    if (!window.RSDKNet) return 0;
    var p = window.RSDKNet.toEngine();
    if (!p) return 0;
    var n = Math.min(p.length, maxLen);
    HEAPU8.set(p.subarray(0, n), ptr);
    return n;
  },
  rsdk_net_pending_code: function (ptr, maxLen) {
    if (!window.RSDKNet) return 0;
    var s = window.RSDKNet.takePendingCode();
    if (!s) return 0;
    s = s.slice(0, maxLen - 1);
    stringToUTF8(s, ptr, maxLen);
    return s.length;
  },
  rsdk_net_copy_text: function (textPtr) {
    if (window.RSDKNet) window.RSDKNet.copyText(UTF8ToString(textPtr));
  }
});
