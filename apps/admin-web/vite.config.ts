import { defineConfig, loadEnv } from "vite";
import vue from "@vitejs/plugin-vue";
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, ".", "VITE_"),
    key = env.VITE_SUPABASE_PUBLISHABLE_KEY;
  if (key) {
    let safe = key.startsWith("sb_publishable_");
    try {
      safe ||= JSON.parse(atob(key.split(".")[1])).role === "anon";
    } catch {
      /* Not a legacy anon JWT. */
    }
    if (!safe)
      throw new Error(
        "Only a public Supabase publishable/anon key is permitted.",
      );
  }
  return {
    plugins: [vue()],
    server: { host: "127.0.0.1" },
    build: { sourcemap: false },
  };
});
