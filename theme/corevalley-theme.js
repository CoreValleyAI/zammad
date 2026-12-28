// Zammad's "automatic" appearance follows the computer. Here automatic means dark, on every screen including the login page.
// Picking Light in the profile still works, because Zammad checks that first.
{
  const dark = '(prefers-color-scheme: dark)', real = window.matchMedia.bind(window), noop = () => {};
  window.matchMedia = (q) => q === dark
    ? { matches: true, media: q, onchange: null, addEventListener: noop, removeEventListener: noop, addListener: noop, removeListener: noop }
    : real(q);
}
