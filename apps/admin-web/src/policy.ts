export const sections = [
  "dashboard",
  "players",
  "words",
  "categories",
  "catalog",
  "economy",
  "achievements",
  "moderation",
  "announcements",
  "configuration",
  "audit",
  "administrators",
] as const;
export type Section = (typeof sections)[number];
export const readPermission: Record<Section, string> = {
  dashboard: "dashboard.read",
  players: "players.read",
  words: "content.read",
  categories: "content.read",
  catalog: "catalog.read",
  economy: "economy.read",
  achievements: "achievements.read",
  moderation: "moderation.read",
  announcements: "announcements.read",
  configuration: "configuration.read",
  audit: "audit.read",
  administrators: "administrators.manage",
};
export const writePermission: Partial<Record<Section, string>> = {
  words: "content.write",
  categories: "content.write",
  catalog: "catalog.write",
  achievements: "achievements.write",
  moderation: "moderation.write",
  announcements: "announcements.write",
  configuration: "configuration.write",
  administrators: "administrators.manage",
};
export const mayVisit = (permissions: string[], section: Section) =>
  permissions.includes(readPermission[section]);
