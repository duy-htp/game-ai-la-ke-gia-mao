import type { Directive } from "vue";
export function nextFocusIndex(
  index: number,
  count: number,
  backward: boolean,
): number {
  if (count < 1) return -1;
  if (index < 0) return backward ? count - 1 : 0;
  return (index + (backward ? -1 : 1) + count) % count;
}
const handlers = new WeakMap<
  HTMLElement,
  { key: (event: KeyboardEvent) => void; previous: HTMLElement | null }
>();
export const vModalFocus: Directive<HTMLElement> = {
  mounted(el) {
    const previous =
      document.activeElement instanceof HTMLElement
        ? document.activeElement
        : null;
    el.tabIndex = -1;
    const choices = () =>
      Array.from(
        el.querySelectorAll<HTMLElement>(
          'button:not(:disabled), input:not(:disabled), select:not(:disabled), textarea:not(:disabled), [href], [tabindex="0"]',
        ),
      ).filter((node) => node.getClientRects().length > 0);
    const key = (event: KeyboardEvent) => {
      if (event.key !== "Tab") return;
      event.preventDefault();
      const nodes = choices();
      const index = nextFocusIndex(
        nodes.indexOf(document.activeElement as HTMLElement),
        nodes.length,
        event.shiftKey,
      );
      (index < 0 ? el : nodes[index]).focus();
    };
    el.addEventListener("keydown", key);
    handlers.set(el, { key, previous });
    (choices()[0] ?? el).focus();
  },
  unmounted(el) {
    const entry = handlers.get(el);
    if (entry) {
      el.removeEventListener("keydown", entry.key);
      if (entry.previous?.isConnected) entry.previous.focus();
    }
    handlers.delete(el);
  },
};
