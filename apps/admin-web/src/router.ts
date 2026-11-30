import { createRouter, createWebHashHistory } from "vue-router";
import { useAuth } from "./stores/auth";
import { mayVisit, sections, type Section } from "./policy";
import Login from "./views/Login.vue";
import Resource from "./views/Resource.vue";
import Dashboard from "./views/Dashboard.vue";
export const router = createRouter({
  history: createWebHashHistory(),
  routes: [
    { path: "/login", component: Login },
    { path: "/denied", component: Login },
    ...sections.map((section) => ({
      path: `/${section}`,
      component: section === "dashboard" ? Dashboard : Resource,
      props: { resource: section },
      meta: { section },
    })),
    { path: "/:pathMatch(.*)*", redirect: "/dashboard" },
  ],
});
router.beforeEach(async (to) => {
  const auth = useAuth();
  await auth.initialize();
  if (to.path === "/login" || to.path === "/denied") return true;
  if (!auth.uid) return "/login";
  if (!(await auth.verify())) return auth.requiresMfa ? "/login" : "/denied";
  return mayVisit(auth.permissions, to.meta.section as Section)
    ? true
    : "/denied";
});
