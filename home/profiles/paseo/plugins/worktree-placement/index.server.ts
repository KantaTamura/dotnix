import { basename, dirname, join } from "node:path";
import type { PluginServerContext } from "@getpaseo/plugin/server";

export default function contribute(server: PluginServerContext) {
  return server.addHook("worktree.create.before", async ({ request }) => {
    // The CLI can pass a linked checkout directly as the source.
    const parent = dirname(request.sourceCheckout);
    const root = basename(parent) === "worktree.local"
      ? parent
      : join(request.sourceCheckout, "worktree.local");

    return { ...request, path: join(root, request.slug) };
  });
}
