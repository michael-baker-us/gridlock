/* Godot creates its Web Audio context before the game's first input. */
(() => {
  const contexts = new Set();
  const constructors = new Map();

  for (const name of ["AudioContext", "webkitAudioContext"]) {
    const NativeContext = window[name];
    if (typeof NativeContext !== "function") continue;
    if (!constructors.has(NativeContext)) {
      constructors.set(NativeContext, new Proxy(NativeContext, {
        construct(target, args, newTarget) {
          const context = Reflect.construct(target, args, newTarget);
          contexts.add(context);
          return context;
        }
      }));
    }
    window[name] = constructors.get(NativeContext);
  }

  function resumeAudio(event) {
    if (!event.isTrusted) return;
    for (const context of contexts) {
      if (context.state === "closed") {
        contexts.delete(context);
      } else if (context.state !== "running") {
        // Safari permits resume during touchend, including after a swipe.
        // Retry on later gestures if a tab switch interrupted audio.
        context.resume().catch(() => {});
      }
    }
  }

  for (const event of ["touchend", "pointerup", "mousedown", "keydown", "click"]) {
    window.addEventListener(event, resumeAudio, {capture: true, passive: true});
  }
})();
